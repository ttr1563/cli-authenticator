"""Check DPAPI, import, and migration with the packaged Windows app."""

import base64
from contextlib import closing, redirect_stderr, redirect_stdout
from io import StringIO
import os
from pathlib import Path
import re
import secrets
import sqlite3
import sys
from tempfile import TemporaryDirectory
from types import ModuleType
from unittest.mock import patch
import zipimport

from PIL import Image
import win32crypt
from pywintypes import error as DPAPIError
import zxingcpp


def load_application(filename, alias):
    module = ModuleType(alias)
    module.__file__ = str(filename)
    sys.modules[alias] = module
    importer = zipimport.zipimporter(str(filename))
    exec(importer.get_code("__main__"), module.__dict__)
    return module


def invoke(app, *args, answers=(), status=0, confirm_id=""):
    # Supply synthetic passphrases at the input boundary only. DPAPI is native.
    output, error = StringIO(), StringIO()
    with (
        patch.object(sys, "argv", ["otp", *args]),
        patch.object(app.getpass, "getpass", side_effect=answers) as prompt,
        patch("builtins.input", return_value=confirm_id),
        patch.object(app.time, "time", return_value=1_700_000_003),
        redirect_stdout(output),
        redirect_stderr(error),
    ):
        code = 0
        try:
            app.main()
        except SystemExit as exit_status:
            code = exit_status.code
    assert code == status, (args[0], code, error.getvalue())
    assert prompt.call_count == len(answers), args[0]
    return output.getvalue(), error.getvalue()


def write_sample_qr(app, path):
    payload = app.Migration(version=1, size=1, index=0, batch_id=1)
    for name in ("first@example.invalid", "second@example.invalid"):
        payload.entries.add(name=name, issuer="CLI Authenticator Test", secret=secrets.token_bytes(20), type=2)
    uri = b"otpauth-migration://offline?data=" + base64.b64encode(payload.SerializeToString())
    barcode = zxingcpp.create_barcode(uri, zxingcpp.BarcodeFormat.QRCode)
    Image.fromarray(zxingcpp.write_barcode_to_image(barcode, scale=5)).save(path)


def read_first_record(db_path):
    with closing(sqlite3.connect(db_path)) as db:
        return db.execute("SELECT protected FROM accounts ORDER BY id LIMIT 1").fetchone()[0]


def verify_migration(baseline, candidate, path, qr, password, incorrect):
    with patch.dict(os.environ, {"LOCALAPPDATA": str(path)}):
        assert "Imported 2" in invoke(baseline, "import", str(qr))[0]
        old_list, _ = invoke(baseline, "list")
        old_code, _ = invoke(baseline, "show", "1")
        db_path = path / "AuthenticatorCLI" / "accounts.db"
        old_content = db_path.read_bytes()
        assert win32crypt.CryptUnprotectData(read_first_record(db_path), None, None, None, 1)[1]
        assert "confirmation" in invoke(candidate, "list", answers=(password, incorrect), status=1)[1]
        assert db_path.read_bytes() == old_content

        assert invoke(candidate, "list", answers=(password, password))[0] == old_list
        assert invoke(candidate, "show", "1", answers=(password,))[0] == old_code
        assert re.fullmatch(r"\d{6}  \(\d+s remaining\)\n", old_code) is not None
        try:
            win32crypt.CryptUnprotectData(read_first_record(db_path), None, None, None, 1)
        except DPAPIError:
            pass
        else:
            raise AssertionError("DPAPI opened migrated data without the derived passphrase")

        migrated_content = db_path.read_bytes()
        commands = (("list",), ("show", "1"), ("import", str(qr)), ("remove", "1"))
        for args in commands:
            output, error = invoke(candidate, *args, answers=(incorrect,), status=1)
            assert not output and "Wrong vault passphrase" in error, args[0]
        assert db_path.read_bytes() == migrated_content
        assert "already registered 2" in invoke(candidate, "import", str(qr), answers=(password,))[0]
        assert "Account removed" in invoke(candidate, "remove", "1", answers=(password,), confirm_id="1")[0]
        assert "2  CLI Authenticator Test / second@example.invalid" in invoke(
            candidate, "list", answers=(password,)
        )[0]
    print("PASS: native DPAPI migration, protected records, stable account IDs and TOTP, rejection and removal")


def verify_fresh_install(candidate, path, qr, password):
    with patch.dict(os.environ, {"LOCALAPPDATA": str(path)}):
        assert "No accounts" in invoke(candidate, "list")[0]
        assert "15 characters" in invoke(candidate, "import", str(qr), answers=("123456",), status=1)[1]
        assert "Imported 2" in invoke(candidate, "import", str(qr), answers=(password, password))[0]
        assert re.fullmatch(
            r"\d{6}  \(\d+s remaining\)\n", invoke(candidate, "show", "1", answers=(password,))[0]
        ) is not None
    print("PASS: native DPAPI on fresh import and unlock")


def main():
    baseline = load_application(Path(sys.argv[1]), "released_otp")
    candidate = load_application(Path(sys.argv[2]), "candidate_otp")
    password = "Windows テスト専用の解除フレーズ " + secrets.token_hex(12)
    incorrect = "Incorrect fixture " + secrets.token_hex(12)
    with TemporaryDirectory(prefix="otp-ci-") as directory:
        root = Path(directory)
        qr = root / "synthetic-accounts.png"
        write_sample_qr(baseline, qr)
        verify_migration(baseline, candidate, root / "migration", qr, password, incorrect)
        verify_fresh_install(candidate, root / "fresh", qr, password)


if __name__ == "__main__":
    main()
