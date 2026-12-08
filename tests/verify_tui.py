"""Verify the installed account picker by driving its actual terminal screen."""

import base64
import hashlib
import hmac
from io import BytesIO
import re
import time
from urllib.request import urlopen
from zipfile import ZipFile


ROWS, COLUMNS = 24, 190
SECRET = b"Terminal scenario fixture only"
OTHER_SECRET = b"Alternate terminal scenario fixture"
ALPHA = b"Fixture / picker-q-alpha"
BETA = b"Fixture / picker-q-beta"
PERIOD = 7


def verify_archive(run, label):
    assert label in run(["list"])
    assert b"Account archived" in run(["archive", "1"])
    assert label not in run(["list"])
    assert label in run(["list", "--archived"])
    assert b"Unknown account ID" in run(["show", "1"], status=1)
    assert b"Account restored" in run(["unarchive", "1"])
    assert b"1  " + label in run(["list"])
    run(["archive", "1"])
    confirmation = b"Type the ID to confirm: "
    assert b"Deletion cancelled" in run(["purge", "1"], [(confirmation, "2")], status=1)
    assert label in run(["list", "--archived"])
    assert b"permanently deleted" in run(["purge", "1"], [(confirmation, "1")])
    assert b"No archived accounts" in run(["list", "--archived"])


WHEELS = {
    "https://files.pythonhosted.org/packages/59/d0/bb522283b90853afbf506cd5b71c650cf708829914efd0003d615cf426cd/pyte-0.8.2-py3-none-any.whl":
        "85db42a35798a5aafa96ac4d8da78b090b2c933248819157fc0e6f78876a0135",
    "https://files.pythonhosted.org/packages/ca/77/61587cff9534a911b3116009f42de1edb2fa12bbb7c45ca92c4a415993f1/wcwidth-0.9.5-py3-none-any.whl":
        "ef205150ff317032d633de2d8ca26d03dc8d5ba6a00294f6acfd1d0cfe1365d6",
}


def prepare_emulator(destination):
    import sys

    destination.mkdir()
    for url, expected in WHEELS.items():
        with urlopen(url, timeout=30) as response:
            wheel = response.read()
        assert hashlib.sha256(wheel).hexdigest() == expected, "Unexpected test wheel digest"
        with ZipFile(BytesIO(wheel)) as archive:
            archive.extractall(destination)
    sys.path.insert(0, str(destination))


def fixture_links():
    for name, secret in (("picker-q-alpha", SECRET), ("picker-q-beta", OTHER_SECRET)):
        key = base64.b32encode(secret).decode("ascii").rstrip("=")
        yield f"otpauth://totp/Fixture:{name}?secret={key}&period={PERIOD}"


def expected_code(secret, step):
    digest = hmac.digest(secret, step.to_bytes(8, "big"), hashlib.sha1)
    offset = digest[-1] & 15
    value = int.from_bytes(digest[offset:offset + 4], "big") & 0x7fffffff
    return f"{value % 1000000:06}".encode()


def terminal_screen(read):
    from pyte import ByteStream, Screen

    screen = Screen(COLUMNS, ROWS)
    stream = ByteStream(screen)
    def expect(pattern):
        while not (match := re.search(pattern, "\n".join(screen.display).encode())):
            try:
                data = read()
            except AssertionError as error:
                raise AssertionError(f"Terminal did not show {pattern!r}") from error
            assert data, f"Terminal closed before displaying {pattern!r}"
            stream.feed(data)
        return match

    return screen, expect


def exercise_picker(read, send):
    _, expect = terminal_screen(read)
    code = rb"Code:\s+(\d{6})\s+\(([1-7])s remaining\)"
    expect(rb"CLI Authenticator")
    send("/PICKER-Q")
    expect(rb"> " + ALPHA)
    assert expect(code)[1] in {
        expected_code(SECRET, (int(time.time()) - seconds) // PERIOD) for seconds in range(2)
    }, "The first filtered account displays a different code"
    send("\r")
    send("\x1b[B")
    expect(rb"> " + BETA)

    before = expect(code)[1]
    step = int(time.time()) // PERIOD
    assert before in {expected_code(OTHER_SECRET, value) for value in (step - 1, step)}
    next_code = expected_code(OTHER_SECRET, step + 1)
    if next_code == before:
        next_code = expected_code(OTHER_SECRET, step + 2)
    expect(rb"Code:\s+" + next_code + rb"\s+\([1-7]s remaining\)")
    send("\x1b[A")
    expect(rb"> " + ALPHA)

    send("/nonexistent")
    expect(rb"No matching accounts")
    expect("Code: —".encode())
    send("\r")
    send("\x1b")
    expect(rb"> [^\n]*@example\.invalid")
    send("q")


def exercise_clipboard(read, send, read_clipboard):
    screen, expect = terminal_screen(read)

    def assert_paste(secret):
        step = int(time.time()) // PERIOD
        current_codes = {expected_code(secret, value) for value in (step - 1, step)}
        assert read_clipboard() in current_codes, "Clipboard does not contain the selected account's code"

    expect(rb"\[Copy\]")
    expect(rb"Enter/Space/c Copy")
    send("/FIXTURE / PICKER-Q")
    expect(rb"> " + ALPHA)
    send("\r\x1b[F")
    expect(rb"> " + BETA)
    send("\x1b[5~")
    expect(rb"> " + ALPHA)
    send("\x1b[6~")
    expect(rb"> " + BETA)
    send("c")
    expect(rb"Code copied\.")
    assert_paste(OTHER_SECRET)
    expect(rb"Home/End")
    previous_copy = read_clipboard()
    send("\x1b")
    expect(rb"Search: *\n")
    send("/FIXTURE / PICKER-Q")
    expect(rb"> " + ALPHA)
    send("\r\x1b[F")
    expect(rb"> " + BETA)
    assert read_clipboard() == previous_copy, "Confirming a search copied a code"
    send("\x1b[H")
    expect(rb"> " + ALPHA)
    send("\r")
    expect(rb"Code copied\.")
    assert_paste(SECRET)
    expect(rb"Home/End")
    send("\x1b[F")
    expect(rb"> " + BETA)
    send(" ")
    expect(rb"Code copied\.")
    assert_paste(OTHER_SECRET)
    expect(rb"Home/End")
    send("\x1b[H")
    expect(rb"> " + ALPHA)
    row, column = next(
        (index + 1, line.index("[Copy]") + 2)
        for index, line in enumerate(screen.display) if "[Copy]" in line
    )
    send(f"\x1b[<0;{column};{row}M\x1b[<0;{column};{row}m")
    expect(rb"Code copied\.")
    assert_paste(SECRET)
    send("q")
