"""Verify the packaged CLI and installation on a native Unix runner."""

import base64
from contextlib import contextmanager
import fcntl
import hashlib
from io import BytesIO
import json
import os
from pathlib import Path
import pty
import re
import select
import shutil
import struct
import subprocess
import sys
import termios
from tempfile import TemporaryDirectory
import time
import urllib.request
import zipfile

ROOT = Path(__file__).resolve().parent.parent
GUIDE = "https://ttr1563.github.io/cli-authenticator/"
RELEASES = "https://github.com/ttr1563/cli-authenticator/releases/download/"
PASSPHRASE = b"synthetic test login phrase"
PIN = b"0042"
SECRET = b"Synthetic Unix release fixture"
KEY = base64.b32encode(SECRET).rstrip(b"=")
LINK = b"otpauth://totp/Fixture%3Aqr%40example.invalid?issuer=Fixture&period=60&digits=8&algorithm=SHA256&secret=" + KEY
SETUP = b"Setup key or otpauth://totp link: "
VAULT = b"Vault PIN (4 digits): "
CREATE_PIN = [(b"Create a vault PIN (4 digits, 0-9): ", PIN), (b"Confirm the vault PIN (4 digits): ", PIN)]
PROMPTS = [(VAULT, PIN)]
SHA256 = re.compile(r"^[a-f0-9]{64}$")


def download(url, destination, expected=None):
    with urllib.request.urlopen(url, timeout=60) as response, destination.open("wb") as output:
        shutil.copyfileobj(response, output)
    if expected:
        assert SHA256.fullmatch(expected) and hashlib.sha256(destination.read_bytes()).hexdigest() == expected


def terminal(launcher, args, answers, environment, status=0, interaction=None):
    description = " ".join(args) or "account picker"
    pid, descriptor = pty.fork()
    if pid == 0:
        if interaction:
            fcntl.ioctl(0, termios.TIOCSWINSZ, struct.pack("HHHH", ROWS, COLUMNS, 0, 0))
            environment = dict(environment, TERM="xterm-256color")
        os.execve(launcher, [str(launcher), *args], environment)
    output = BytesIO()
    deadline = time.monotonic() + 30

    def read():
        remaining = deadline - time.monotonic()
        assert remaining > 0 and select.select([descriptor], [], [], remaining)[0], f"Timed out: {description}"
        try:
            return os.read(descriptor, 4096)
        except OSError:
            return b""

    try:
        for prompt, answer in answers:
            part = bytearray()
            while prompt not in part:
                data = read()
                assert data, f"Missing prompt for {description}: {prompt!r}"
                part.extend(data)
            output.write(part)
            os.write(descriptor, answer + b"\n")
        if interaction:
            def read_screen():
                data = read()
                output.write(data)
                if b"\x1b[6n" in data:
                    os.write(descriptor, b"\x1b[1;1R")
                return data

            interaction(read_screen, lambda keys: os.write(descriptor, keys.encode("utf-8")))
        while data := read():
            output.write(data)
        _, exit_status = os.waitpid(pid, 0)
        assert os.waitstatus_to_exitcode(exit_status) == status, f"Unexpected exit status: {description}"
        result = output.getvalue()
        assert all(value not in result for value in (PASSPHRASE, KEY, LINK)), "Secret appeared in output"
        assert all(prompt + answer not in result for prompt, answer in answers if b"vault PIN" in prompt or prompt == VAULT)
        return result
    finally:
        os.close(descriptor)


def qr_fixtures(directory, archived_app):
    # This subprocess runs with the same interpreter and wheels installed for users.
    import sys
    from types import ModuleType
    import zipimport

    from PIL import Image
    import zxingcpp

    def write(value, name):
        barcode = zxingcpp.create_barcode(value, zxingcpp.BarcodeFormat.QRCode)
        Image.fromarray(zxingcpp.write_barcode_to_image(barcode, scale=4)).save(directory / name)

    write(LINK, "setup.png")
    app = ModuleType("test_fixture_app")
    sys.modules[app.__name__] = app
    sys.path.insert(0, str(archived_app))
    try:
        exec(zipimport.zipimporter(str(archived_app)).get_code("__main__"), app.__dict__)
    finally:
        sys.path.pop(0)
    for index in range(2):
        payload = app.Migration(version=1, size=2, index=index, batch_id=124)
        payload.entries.add(name=f"migration-{index}", issuer="Fixture", secret=SECRET, type=2)
        write(b"otpauth-migration://offline?data=" + base64.b64encode(payload.SerializeToString()), f"page-{index}.png")


@contextmanager
def sway_session(scratch, environment):
    runtime = scratch / "wayland"
    runtime.mkdir(mode=0o700)
    env = dict(environment, XDG_RUNTIME_DIR=str(runtime), WLR_BACKENDS="headless",
               WLR_RENDERER="pixman", WLR_LIBINPUT_NO_DEVICES="1")
    env.pop("DISPLAY", None)
    env.pop("WAYLAND_DISPLAY", None)
    env.pop("WAYLAND_SOCKET", None)
    with (scratch / "sway.log").open("wb") as log:
        compositor = subprocess.Popen(["sway", "--config", "/dev/null"], env=env, stdout=log, stderr=log)
        try:
            deadline = time.monotonic() + 10
            while compositor.poll() is None and time.monotonic() < deadline:
                sockets = [path for path in runtime.glob("wayland-*") if path.is_socket()]
                if sockets:
                    yield dict(env, WAYLAND_DISPLAY=sockets[0].name)
                    return
                time.sleep(0.1)
            raise AssertionError("Wayland compositor did not start.\n" + (scratch / "sway.log").read_text())
        finally:
            if compositor.poll() is None:
                compositor.terminate()
            compositor.wait(timeout=10)


def verify_desktop_clipboard(launcher, scratch, environment, target):
    def exercise(label, command, env):
        def run_scenario(read, send):
            exercise_clipboard(read, send, lambda: subprocess.check_output(
                command, env=env, timeout=3
            ))

        terminal(launcher, [], PROMPTS, env, interaction=run_scenario)
        print(f"PASS: {target} {label} clipboard from keyboard and mouse")

    if target.startswith("macos-"):
        exercise("native", ["/usr/bin/pbpaste"], environment)
    else:
        x11 = dict(environment)
        x11.pop("WAYLAND_DISPLAY", None)
        exercise("X11", ["xclip", "-selection", "clipboard", "-out"], x11)
        with sway_session(scratch, environment) as wayland:
            exercise("Wayland", ["wl-paste", "--no-newline"], wayland)


def verify_cli(launcher, installed, scratch, environment, target):
    app = installed / "otp.pyz"
    bundled = installed / "runtime/bin/python3.12"
    with zipfile.ZipFile(app) as bundle:
        assert "__main__.pyc" in bundle.namelist() and not any(name.endswith(".py") for name in bundle.namelist())
        assert bundle.testzip() is None
        assert "otp_tui.pyc" in bundle.namelist()
        assert "otp_clipboard.pyc" in bundle.namelist()
    subprocess.run([bundled, "-I", "-B", __file__, "--fixtures", scratch, app], check=True, env=environment)
    assert b"No accounts" in terminal(launcher, ["list"], [], environment)
    assert b"No accounts" in terminal(launcher, [], [], dict(environment, TERM="xterm-256color"))
    add = [(SETUP, KEY), (b"Account name: ", b"manual@example.invalid"), (b"Service name (optional): ", b"Fixture")]
    assert b"Imported 1" in terminal(launcher, ["add"], CREATE_PIN + add, environment)
    assert b"Imported 1" in terminal(launcher, ["import", str(scratch / "setup.png")], PROMPTS, environment)
    assert b"already registered 1" in terminal(launcher, ["add"], PROMPTS + [(SETUP, LINK)], environment)
    first_page = str(scratch / "page-0.png")
    assert b"Export is incomplete" in terminal(launcher, ["import", first_page], PROMPTS, environment, status=1)
    assert b"Imported 2" in terminal(launcher, ["import", first_page, str(scratch / "page-1.png")], PROMPTS, environment)
    assert b"2  Fixture / qr@example.invalid" in terminal(launcher, ["list"], PROMPTS, environment)
    assert re.search(rb"\b\d{6}  \(\d+s remaining\)", terminal(launcher, ["show", "1"], PROMPTS, environment))
    assert re.search(rb"\b\d{8}  \(\d+s remaining\)", terminal(launcher, ["show", "2"], PROMPTS, environment))
    assert b"Wrong vault PIN" in terminal(
        launcher, ["show", "1"], [(VAULT, b"7602")], environment, status=1
    )
    user_dir = Path(environment["HOME"])
    db = (
        user_dir / "Library/Application Support/AuthenticatorCLI/accounts.db"
        if target.startswith("macos-") else Path(environment["XDG_DATA_HOME"]) / "authenticator-cli/accounts.db"
    )
    content = db.read_bytes()
    assert all(value not in content for value in (SECRET, SECRET.hex().encode(), b"manual@example.invalid"))
    assert not db.stat().st_mode & 0o077 and not db.parent.stat().st_mode & 0o077
    key_file = db.with_name("vault.key")
    assert key_file.stat().st_size == 32 and key_file.stat().st_mode & 0o777 == 0o600
    prepare_emulator(scratch / "terminal-emulator")
    for link in fixture_links():
        assert b"Imported 1" in terminal(launcher, ["add"], PROMPTS + [(SETUP, link.encode())], environment)
    before = db.read_bytes()
    wrong = terminal(launcher, [], [(VAULT, b"7602")],
                     dict(environment, TERM="xterm-256color"), status=1)
    assert b"Wrong vault PIN" in wrong and b"\x1b[?1049h" not in wrong
    captured = terminal(launcher, [], PROMPTS, environment, interaction=exercise_picker)
    assert captured.count(VAULT) == 1 and b"\x1b[?1049l" in captured
    assert db.read_bytes() == before
    print(f"PASS: {target} terminal picker unlock, search, arrows, TOTP rollover and quit")
    verify_desktop_clipboard(launcher, scratch, environment, target)
    assert db.read_bytes() == before

    def archive_command(args, answers=(), status=0):
        replies = [(prompt, answer.encode()) for prompt, answer in answers]
        return terminal(launcher, args, PROMPTS + replies, environment, status=status)

    verify_archive(archive_command, b"Fixture / manual@example.invalid")
    print(f"PASS: {target} archive, unarchive and confirmed purge")
    before_lock = db.read_bytes()
    for attempt in range(3):
        expected = b"Wrong vault PIN" if attempt < 2 else b"1800 seconds"
        assert expected in terminal(launcher, ["list"], [(VAULT, b"7602")], environment, status=1)
    assert b"Too many incorrect PIN attempts" in terminal(launcher, ["list"], PROMPTS, environment, status=1)
    assert db.read_bytes() == before_lock


def verify_legacy_pin_migration(launcher, scratch, environment, target):
    baseline = scratch / "legacy"
    baseline.mkdir()
    pins = baseline / "release-assets.json"
    revision = "e7e034ff0ccae6c6806707e96ebd7d6030b3e4d8"
    download(f"https://raw.githubusercontent.com/ttr1563/cli-authenticator/{revision}/packaging/release-assets.json",
             pins, "7fa87bc71b3289ba9f77ce28899a5f4d7a79b166876fc833b546ec6ed77f75c4")
    asset = json.loads(pins.read_text(encoding="utf-8"))["assets"][target]
    archive = baseline / asset["file"]
    download(f"{RELEASES}v1.5.0/{asset['file']}", archive, asset["sha256"])
    subprocess.run(["tar", "-xzf", archive], cwd=baseline, check=True)
    old = baseline / "cli-authenticator/otp"
    home = baseline / "home"
    home.mkdir()
    env = dict(environment, HOME=str(home), XDG_DATA_HOME=str(home / "data"))
    create = [(b"Create a vault passphrase: ", PASSPHRASE), (b"Confirm the vault passphrase: ", PASSPHRASE)]
    old_unlock = [(b"Vault passphrase: ", PASSPHRASE)]
    assert b"Imported 1" in terminal(old, ["add"], create + [(SETUP, LINK)], env)
    assert b"Account archived" in terminal(old, ["archive", "1"], old_unlock, env)
    directory = home / ("Library/Application Support/AuthenticatorCLI" if target.startswith("macos-")
                        else "data/authenticator-cli")
    db = directory / "accounts.db"
    original = db.read_bytes()
    mismatch = [CREATE_PIN[0], (CREATE_PIN[1][0], b"0043")]
    assert b"PIN confirmation does not match" in terminal(launcher, ["list"], old_unlock + mismatch, env, status=1)
    assert db.read_bytes() == original and not (directory / "vault.key").exists()
    assert b"1  Fixture / qr@example.invalid" in terminal(launcher, ["list", "--archived"], old_unlock + CREATE_PIN, env)
    assert b"1  Fixture / qr@example.invalid" in terminal(launcher, ["list", "--archived"], PROMPTS, env)
    print(f"PASS: {target} v1.5.0 passphrase migration, failed confirmation preservation and archive IDs")


def candidate_transport(scratch, remote, artifact, environment):
    bin_dir = scratch / "transport"
    bin_dir.mkdir()
    proxy = bin_dir / "curl"
    proxy.write_text(
        "#!/bin/sh\n"
        "destination=\nexpected=false\n"
        "for item do\n"
        "  if [ \"$destination\" = next ]; then destination=$item; fi\n"
        "  if [ \"$item\" = --output ]; then destination=next; fi\n"
        "  if [ \"$item\" = \"$ARTIFACT_URL\" ]; then expected=true; fi\n"
        "done\n"
        "if $expected && [ -n \"$destination\" ]; then cp \"$ARTIFACT_FILE\" \"$destination\"; exit; fi\n"
        "exec \"$REAL_CURL\" \"$@\"\n",
        encoding="utf-8",
    )
    proxy.chmod(0o700)
    return dict(environment, PATH=f"{bin_dir}:{environment['PATH']}",
                REAL_CURL=shutil.which("curl"), ARTIFACT_URL=remote, ARTIFACT_FILE=str(artifact))


def verify_homebrew(target, candidate, remote, artifact, scratch):
    if not target.startswith("macos-") or os.environ.get("VERIFY_HOMEBREW") != "true":
        return
    env = dict(os.environ, HOMEBREW_NO_AUTO_UPDATE="1", HOMEBREW_NO_ANALYTICS="1")
    brew_repo = Path(subprocess.check_output(["brew", "--repository"], text=True, env=env).strip())
    tap = brew_repo / "Library/Taps/ttr1563/homebrew-release-verification"
    formula = tap / "Formula/cli-authenticator.rb"
    subprocess.run(["brew", "tap-new", "--no-git", "ttr1563/release-verification"], check=True, env=env)
    formula.parent.mkdir(parents=True, exist_ok=True)
    name = "ttr1563/release-verification/cli-authenticator"
    try:
        text = (ROOT / "Formula/cli-authenticator.rb").read_text(encoding="utf-8")
        if candidate:
            text = text.replace(remote, artifact.as_uri())
        formula.write_text(text, encoding="utf-8")
        subprocess.run(["brew", "install", "--formula", name], check=True, env=env, cwd=scratch)
        subprocess.run(["brew", "test", name], check=True, env=env, cwd=scratch)
    finally:
        subprocess.run(["brew", "uninstall", "--formula", name], check=False, env=env, cwd=scratch)
        shutil.rmtree(tap)
    print(f"PASS: {target} Homebrew formula")


def main():
    target = os.environ["RELEASE_TARGET"]
    expected_architecture = {"linux-x64": "x86_64", "linux-arm64": "aarch64",
                             "macos-apple-silicon": "arm64", "macos-intel": "x86_64"}
    assert os.uname().machine == expected_architecture[target]
    manifest = json.loads((ROOT / "packaging/release-assets.json").read_text(encoding="utf-8"))
    version = manifest["version"]
    asset = manifest["assets"][target]
    candidate = os.environ.get("RELEASE_CANDIDATE_BASE")
    candidate_file = os.environ.get("RELEASE_CANDIDATE_FILE")
    published = os.environ.get("VERIFY_PUBLISHED") == "true"
    remote = f"{RELEASES}v{version}/{asset['file']}"

    with TemporaryDirectory(prefix="otp release ") as directory:
        scratch = Path(directory)
        user_dir = scratch / "test home"
        user_dir.mkdir()
        environment = dict(os.environ, HOME=str(user_dir), XDG_DATA_HOME=str(scratch / "data"))
        archive = scratch / asset["file"]
        if candidate_file:
            candidate = Path(candidate_file).resolve().parent.as_uri()
        download(f"{candidate}/{asset['file']}" if candidate else remote, archive, asset["sha256"])
        installer = ROOT / "docs/install.sh"
        if published:
            installer = scratch / "published.sh"
            download(GUIDE + "install.sh", installer)
            assert installer.read_bytes() == (ROOT / "docs/install.sh").read_bytes()
        if candidate:
            environment = candidate_transport(scratch, remote, archive, environment)
        for _ in range(2):
            subprocess.run(["sh", str(installer)], env=environment, check=True, cwd=scratch)
        installed = user_dir / ".local/opt/cli-authenticator" / version
        launcher = user_dir / ".local/bin/otp"
        assert (installed / ".archive-sha256").read_text().strip() == asset["sha256"]
        if os.environ.get("UPDATE_TEST_APP_FILE"):
            subprocess.run([str(installed / "runtime/bin/python3.12"), "-I", "-B",
                            str(ROOT / "tests/verify-update-release.py"), str(installed), str(launcher), target],
                           check=True, cwd=scratch)
        verify_cli(launcher, installed, scratch, environment, target)
        verify_legacy_pin_migration(installed / "otp", scratch, environment, target)
        verify_homebrew(target, candidate, remote, archive, scratch)
    print(f"PASS: {target} bundled runtime, setup key, QR, URI, Google migration and encrypted vault")


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "--fixtures":
        qr_fixtures(Path(sys.argv[2]), Path(sys.argv[3]))
    else:
        from verify_tui import COLUMNS, ROWS, exercise_clipboard, exercise_picker, fixture_links, prepare_emulator, verify_archive

        main()
