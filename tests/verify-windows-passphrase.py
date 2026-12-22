"""Exercise the installed Windows CLI in a native pseudoconsole."""

import base64
from contextlib import closing
import hashlib
import hmac
from http.client import HTTPConnection
import os
from pathlib import Path
from queue import Empty, Queue
import re
import sqlite3
import sys
from threading import Thread
import time
from unittest.mock import patch
from urllib.parse import urlsplit
from zipfile import ZipFile
import zipimport

from PIL import Image
from pywintypes import error as DPAPIError
import win32clipboard
import win32crypt
import zxingcpp

SECRET = b"Synthetic-TOTP-fixture"
ACCOUNT = "account@example.invalid"
ISSUER = "CLI Authenticator Test"
PROMPT = b"Vault PIN (4 digits): "
OLD_PROMPT = b"Vault passphrase: "
OLD_PASSPHRASE = "Windows legacy verification phrase"
SETUP = b"Setup key or otpauth://totp link: "
CREATE = b"Create a vault PIN (4 digits, 0-9): "
CONFIRM = b"Confirm the vault PIN (4 digits): "
TERMINAL_ESCAPE = re.compile(rb"\x1b(?:\[[0-?]*[ -/]*[@-~]|\][^\x07]*\x07)")


def console(args, prompts=(), status=0, interaction=None):
    from winpty import PtyProcess

    description = " ".join(args) or "account picker"
    process = PtyProcess.spawn(
        [os.environ["COMSPEC"], "/d", "/c", "otp", *args], dimensions=(ROWS, COLUMNS)
    )
    output = bytearray()
    deadline = time.monotonic() + 25
    process.fileobj.settimeout(0.25)
    pending = iter(prompts)
    next_prompt = next(pending, None)
    start = 0

    def read():
        while time.monotonic() < deadline:
            try:
                data = process.fileobj.recv(4096)
            except TimeoutError:
                if not process.isalive():
                    return b""
                continue
            if not data:
                return b""
            if b"\x1b[5n" in data and process.isalive():
                process.write("\x1b[0n")
            if b"\x1b[6n" in data and process.isalive():
                process.write("\x1b[1;1R")
            output.extend(data)
            return data
        raise AssertionError(f"Console timeout during {description}")

    try:
        while read():
            visible = TERMINAL_ESCAPE.sub(b"", output)
            if next_prompt:
                expected, answer = next_prompt
                position = visible.find(expected, start)
                if position >= 0:
                    process.write(answer + "\r")
                    start = position + len(expected)
                    next_prompt = next(pending, None)
                    if not next_prompt and interaction:
                        interaction(read, process.write)
        while process.isalive() and time.monotonic() < deadline:
            time.sleep(0.05)
        visible = TERMINAL_ESCAPE.sub(b"", output)
        assert next_prompt is None and not process.isalive(), f"Console timeout during {description}"
        diagnostic = [line for line in visible.splitlines() if line.startswith(b"otp: ")]
        assert process.exitstatus == status, (description, process.exitstatus, diagnostic)
        assert all(label + answer.encode("utf-8") not in visible for label, answer in prompts
                   if label in (PROMPT, CREATE, CONFIRM, OLD_PROMPT, SETUP)), "Secret input was echoed"
        assert OLD_PASSPHRASE.encode() not in visible, "Legacy passphrase was echoed"
        return visible
    finally:
        if process.isalive():
            process.close(force=True)
        process.fileobj.close()


def create_qr(archive, destination):
    from types import ModuleType

    importer = zipimport.zipimporter(str(archive))
    module = ModuleType("qr_fixture_application")
    sys.modules[module.__name__] = module
    sys.path.insert(0, str(archive))
    try:
        exec(importer.get_code("__main__"), module.__dict__)
    finally:
        sys.path.pop(0)
    payload = module.Migration(version=2, size=1, index=0)
    payload.entries.add(name=ACCOUNT, issuer=ISSUER, secret=SECRET, type=2,
                        unique_id="synthetic-google-account")
    uri = b"otpauth-migration://offline?data=" + base64.b64encode(payload.SerializeToString())
    barcode = zxingcpp.create_barcode(uri, zxingcpp.BarcodeFormat.QRCode)
    qr = zxingcpp.write_barcode_to_image(barcode, scale=5)
    Image.fromarray(qr).save(destination)


def expected_code(step):
    digest = hmac.digest(SECRET, step.to_bytes(8, "big"), hashlib.sha1)
    offset = digest[-1] & 15
    value = int.from_bytes(digest[offset:offset + 4], "big") & 0x7fff_ffff
    return f"{value % 1_000_000:06}".encode()


def verify_code(password, account_id="1"):
    start = int(time.time()) // 30
    output = console(["show", account_id], [(PROMPT, password)])
    end = int(time.time()) // 30
    match = re.search(rb"\b([0-9]{6})  \([0-9]+s remaining\)", output)
    assert match and match[1] in {expected_code(step) for step in range(start, end + 1)}, "TOTP mismatch"


def verify_encrypted(db):
    content = db.read_bytes()
    assert all(value not in content for value in (ACCOUNT.encode(), ISSUER.encode(), SECRET, SECRET.hex().encode()))
    with closing(sqlite3.connect(db)) as connection:
        assert connection.execute("SELECT version FROM protection").fetchone() == (3,)
        encrypted = connection.execute("SELECT protected FROM accounts WHERE id = 1").fetchone()[0]
    wrapped_key = db.with_name("vault.key").read_bytes()
    local_key = win32crypt.CryptUnprotectData(wrapped_key, None, None, None, 1)[1]
    assert len(local_key) == 32 and local_key not in content and local_key != wrapped_key
    try:
        win32crypt.CryptUnprotectData(encrypted, None, None, None, 1)
    except DPAPIError:
        return
    raise AssertionError("An account record did not use the PIN vault format")


def read_clipboard():
    win32clipboard.OpenClipboard()
    try:
        exclusion = win32clipboard.RegisterClipboardFormat("ExcludeClipboardContentFromMonitorProcessing")
        assert win32clipboard.IsClipboardFormatAvailable(exclusion), "Clipboard history exclusion is missing"
        return win32clipboard.GetClipboardData(win32clipboard.CF_UNICODETEXT).encode("ascii")
    finally:
        win32clipboard.CloseClipboard()


def verify_camera(archive):
    sys.path.insert(0, str(archive))
    import portable_camera

    class TestError(Exception):
        pass

    class Batch:
        complete = False

    urls = Queue()
    outcome = Queue()
    bind_addresses = []
    class TrackingServer(portable_camera.HTTPServer):
        def __init__(self, address, handler):
            bind_addresses.append(address)
            super().__init__(address, handler)

    def run_camera():
        try:
            portable_camera.scan_camera(Batch(), 0, TestError)
        except Exception as error:
            outcome.put(error)

    with patch.object(portable_camera, "HTTPServer", TrackingServer), patch.object(
        portable_camera.webbrowser, "open", urls.put
    ):
        thread = Thread(target=run_camera, daemon=True)
        thread.start()
        try:
            url = urlsplit(urls.get(timeout=10))
        except Empty:
            if not outcome.empty():
                raise outcome.get_nowait() from None
            raise AssertionError("Camera server did not start") from None
        assert bind_addresses == [("127.0.0.1", 0)] and url.hostname == "127.0.0.1"
        origin = f"{url.scheme}://{url.netloc}"
        connection = HTTPConnection(url.hostname, url.port, timeout=5)

        def request(method, path, headers):
            connection.request(method, path, headers=headers)
            response = connection.getresponse()
            body = response.read()
            return response.status, body

        try:
            assert request("GET", "/", {})[0] == 404
            assert request("GET", url.path, {"Host": "other.example.invalid"})[0] == 404
            assert request("GET", url.path, {})[0] == 200
            response = request("POST", url.path + "scan", {"Origin": "https://other.example.invalid"})
            assert response == (403, b"")
            assert request("POST", url.path + "cancel", {"Origin": origin})[0] == 204
        finally:
            connection.close()
        thread.join(timeout=5)
        assert not thread.is_alive() and str(outcome.get_nowait()) == "Import cancelled."
    print("PASS: camera listens on loopback and rejects foreign Host and Origin")


def main():
    mode, installed, dependency, qr = sys.argv[1:]
    sys.path.insert(0, dependency)
    password = "0042"
    db = Path(os.environ["LOCALAPPDATA"]) / "AuthenticatorCLI" / "accounts.db"
    if mode == "seed-legacy":
        from legacy_vault_fixture import seed_vault

        seed_vault(db.parent, OLD_PASSPHRASE, ACCOUNT, ISSUER, SECRET)
        return
    if mode == "verify-legacy":
        prompts = [(OLD_PROMPT, OLD_PASSPHRASE), (CREATE, password), (CONFIRM, password)]
        assert f"1  {ISSUER} / {ACCOUNT}".encode() in console(["list"], prompts)
        verify_code(password)
        return

    archive = Path(installed) / "otp.pyz"
    with ZipFile(archive) as bundle:
        assert bundle.testzip() is None and "__main__.pyc" in bundle.namelist()
        assert not any(name.endswith(".py") for name in bundle.namelist())
        assert "otp_tui.pyc" in bundle.namelist()
        assert "otp_clipboard.pyc" in bundle.namelist()
    incorrect = "8391"
    if mode == "fresh":
        assert b"No accounts" in console([])
        create_qr(archive, Path(qr))
        assert b"Imported 1" in console(["import", qr], [(CREATE, password), (CONFIRM, password)])
        assert ACCOUNT.encode() in console(["list"], [(PROMPT, "００４２")])
        assert b"Cancelled." in console([], [(PROMPT, "q")], status=1)
        verify_camera(archive)
        key = base64.b32encode(SECRET).decode().rstrip("=")
        manual = console(["add"], [
            (PROMPT, password), (SETUP, key),
            (b"Account name: ", "manual@example.invalid"), (b"Service name (optional): ", ISSUER),
        ])
        assert b"Imported 1" in manual
        link = f"otpauth://totp/Fixture:qr@example.invalid?secret={key}&issuer=Fixture"
        setup_qr = Path(qr).with_name("standard.png")
        barcode = zxingcpp.create_barcode(link.encode(), zxingcpp.BarcodeFormat.QRCode)
        Image.fromarray(zxingcpp.write_barcode_to_image(barcode, scale=5)).save(setup_qr)
        assert b"Imported 1" in console(["import", str(setup_qr)], [(PROMPT, password)])
        assert b"already registered 1" in console(["add"], [(PROMPT, password), (SETUP, link)])
        verify_code(password, "2")
        verify_code(password, "3")
        print("PASS: standard setup key, standard QR image and hidden setup link on Windows")
    else:
        previous = db.read_bytes()
        legacy = [(OLD_PROMPT, OLD_PASSPHRASE)]
        wrong_old = console(["list"], [(OLD_PROMPT, "wrong legacy fixture")], status=1)
        assert b"Wrong vault passphrase" in wrong_old and db.read_bytes() == previous
        invalid = console(["list"], legacy + [(CREATE, password), (CONFIRM, incorrect)], status=1)
        assert b"confirmation does not match" in invalid and db.read_bytes() == previous
        assert not db.with_name("vault.key").exists()
        result = console(["list"], legacy + [(CREATE, password), (CONFIRM, password)])
        assert f"1  {ISSUER} / {ACCOUNT}".encode() in result

    verify_encrypted(db)
    verify_code(password)
    before = db.read_bytes()
    output = console(["show", "1"], [(PROMPT, incorrect)], status=1)
    assert b"Wrong vault PIN" in output and b"s remaining)" not in output
    assert db.read_bytes() == before
    print(f"PASS: {mode} console, hidden PIN, protected database, rejected wrong PIN, valid TOTP")
    if mode == "fresh":
        prepare_emulator(Path(qr).parent / "terminal-emulator")
    else:
        sys.path.insert(0, str(Path(qr).parent / "terminal-emulator"))
    for link in fixture_links():
        added = console(["add"], [(PROMPT, password), (SETUP, link)])
        assert b"Imported 1" in added
    before = db.read_bytes()
    wrong = console([], [(PROMPT, incorrect)], status=1)
    assert b"Wrong vault PIN" in wrong and b"s remaining)" not in wrong
    captured = console([], [(PROMPT, password)], interaction=exercise_picker)
    assert captured.count(PROMPT) == 1 and db.read_bytes() == before
    print(f"PASS: {mode} terminal picker unlock, search, arrows, TOTP rollover and quit")
    if mode == "fresh":
        console([], [(PROMPT, password)], interaction=lambda read, send: exercise_clipboard(read, send, read_clipboard))
        assert db.read_bytes() == before
        print("PASS: Windows native clipboard from keyboard and mouse, with history exclusion")

    def archive_command(args, answers=(), status=0):
        return console(args, [(PROMPT, password), *answers], status=status)

    verify_archive(archive_command, f"{ISSUER} / {ACCOUNT}".encode())
    print(f"PASS: {mode} archive, unarchive and confirmed purge")
    if mode == "fresh":
        before_lock = db.read_bytes()
        for attempt in range(3):
            expected = b"Wrong vault PIN" if attempt < 2 else b"1800 seconds"
            assert expected in console(["list"], [(PROMPT, incorrect)], status=1)
        assert b"Too many incorrect PIN attempts" in console(["list"], [(PROMPT, password)], status=1)
        assert db.read_bytes() == before_lock


if __name__ == "__main__":
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    from verify_tui import COLUMNS, ROWS, exercise_clipboard, exercise_picker, fixture_links, prepare_emulator, verify_archive

    main()
