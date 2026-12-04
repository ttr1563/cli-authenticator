"""Exercise the product update command with synthetic releases on native runners."""

import base64
from hashlib import file_digest
from importlib.util import module_from_spec, spec_from_file_location
from io import BytesIO
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tarfile
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parent))
from verify_tui import COLUMNS, ROWS


ROOT = Path(__file__).resolve().parents[1]
WINDOWS = sys.platform == "win32"
CURRENT, FIRST, LATEST = "900.0.0", "900.1.0", "900.10.0"
RELEASES = "https://github.com/ttr1563/cli-authenticator/releases/download"
FIXTURE_ENTRY = """\
import json
import os
from pathlib import Path
import otp_update
import otp_application

if fixture := os.environ.get("OTP_UPDATE_RELEASES"):
    otp_update.release_page = lambda page: json.loads(Path(fixture).read_text(encoding="utf-8"))
otp_application.main()
"""
POWERSHELL_TRANSPORT = r"""
function Invoke-WebRequest {
    param([string]$Uri, [string]$OutFile, [int]$TimeoutSec, [switch]$UseBasicParsing)
    if ($Uri -cne $env:OTP_UPDATE_ASSET_URL) { throw 'Unexpected update asset URL' }
    Copy-Item -LiteralPath $env:OTP_UPDATE_ASSET_FILE -Destination $OutFile
}
"""
SHELL_TRANSPORT = """\
#!/bin/sh
destination=
url=
for argument do
  if [ "$destination" = next ]; then destination=$argument; fi
  if [ "$argument" = --output ]; then destination=next; fi
  if [ "$argument" = "$OTP_UPDATE_ASSET_URL" ]; then url=$argument; fi
done
[ -n "$url" ] && [ -n "$destination" ] || exit 1
cp "$OTP_UPDATE_ASSET_FILE" "$destination"
"""


def load_terminal_helper():
    filename = "verify-windows-passphrase.py" if WINDOWS else "verify-unix-release.py"
    spec = spec_from_file_location("update_terminal", ROOT / "tests" / filename)
    helper = module_from_spec(spec)
    spec.loader.exec_module(helper)
    helper.COLUMNS, helper.ROWS = COLUMNS, ROWS
    return helper


def build_fixture_app(baseline, output, version, delta):
    installers = {}
    for name in ("install.sh", "install.ps1"):
        content = (ROOT / "docs" / name).read_text(encoding="utf-8")
        if name == "install.ps1":
            anchor = "$ErrorActionPreference = 'Stop'\n"
            assert content.count(anchor) == 1, "PowerShell transport hook is missing"
            content = content.replace(anchor, anchor + POWERSHELL_TRANSPORT)
        installers[name] = content
    entries = set(delta.namelist())
    assert entries == {"otp_application.pyc", "otp_update.pyc"}, "Unexpected fixture delta"
    with ZipFile(baseline) as old, ZipFile(output, "w", compression=ZIP_DEFLATED) as app:
        for item in old.namelist():
            if item not in {"__main__.pyc", "otp_update.pyc", "release-version.txt"} and not item.startswith("update-installers/"):
                app.writestr(item, old.read(item))
        for item in entries:
            app.writestr(item, delta.read(item))
        app.writestr("__main__.py", FIXTURE_ENTRY)
        app.writestr("release-version.txt", version + "\n")
        for name, content in installers.items():
            app.writestr("update-installers/" + name, content)


def pack(folder, output):
    if WINDOWS:
        with ZipFile(output, "w", compression=ZIP_DEFLATED, compresslevel=1) as archive:
            for item in folder.rglob("*"):
                if item.is_file():
                    archive.write(item, item.relative_to(folder.parent))
    else:
        with tarfile.open(output, "w:gz", compresslevel=1) as archive:
            archive.add(folder, arcname=folder.name)
    with output.open("rb") as stream:
        return file_digest(stream, "sha256").hexdigest()


def release(version, filename, checksum):
    return {"tag_name": "v" + version, "draft": False, "prerelease": False,
            "assets": [{"name": filename, "state": "uploaded", "digest": "sha256:" + checksum}]}


def run_scenario(scratch, baseline, old_launcher, target, delta, terminal_support):
    home = scratch / "test profile"
    if WINDOWS:
        runtime = "runtime/python.exe"
        root = home / "Programs/CLIAuthenticator"
        vault = home / "AuthenticatorCLI"
        launcher = root / "bin/otp.cmd"
        os.environ["LOCALAPPDATA"] = str(home)
        assert terminal_support is not None
        sys.path.insert(0, str(terminal_support))
    else:
        runtime = "runtime/bin/python3.12"
        root = home / ".local/opt/cli-authenticator"
        vault = (home / "Library/Application Support/AuthenticatorCLI" if sys.platform == "darwin"
                 else home / "data/authenticator-cli")
        launcher = home / ".local/bin/otp"
        os.environ.update(HOME=str(home), XDG_DATA_HOME=str(home / "data"))
        transport = scratch / "transport"
        transport.mkdir()
        proxy = transport / "curl"
        proxy.write_text(SHELL_TRANSPORT, encoding="ascii")
        proxy.chmod(0o700)
        os.environ["PATH"] = str(transport) + os.pathsep + os.environ["PATH"]

    os.environ["PATH"] = str(launcher.parent) + os.pathsep + os.environ["PATH"]
    launcher.parent.mkdir(parents=True)
    original = old_launcher.read_text(encoding="ascii")
    assert baseline.name in original
    launcher.write_text(original.replace(baseline.name, CURRENT), encoding="ascii")
    launcher.chmod(0o700)
    app = root / CURRENT
    shutil.copytree(baseline, app, symlinks=True)
    build_fixture_app(baseline / "otp.pyz", app / "otp.pyz", CURRENT, delta)

    helper = load_terminal_helper()
    if WINDOWS:
        key = base64.b32encode(helper.SECRET).decode("ascii").rstrip("=")
        link = f"otpauth://totp/Fixture:{helper.ACCOUNT}?secret={key}&issuer=Fixture"
        prompts = [(helper.CREATE, "0042"), (helper.CONFIRM, "0042"), (helper.SETUP, link)]
        assert b"Imported 1" in helper.console(["add"], prompts)
    else:
        prompts = helper.CREATE_PIN + [(helper.SETUP, helper.LINK)]
        assert b"Imported 1" in helper.terminal(launcher, ["add"], prompts, os.environ)
    before = {p.name: p.read_bytes() for p in vault.iterdir() if p.is_file()}
    assert {"accounts.db", "vault.key"}.issubset(before)

    fixture = scratch / "payload" / "cli-authenticator"
    shutil.copytree(baseline, fixture, symlinks=True, ignore=shutil.ignore_patterns(".archive-sha256"))
    filename = "cli-authenticator-" + target + (".zip" if WINDOWS else ".tar.gz")
    assets = {}
    for version in (FIRST, LATEST):
        build_fixture_app(baseline / "otp.pyz", fixture / "otp.pyz", version, delta)
        dest = scratch / ("v" + version)
        dest.mkdir()
        artifact = dest / filename
        assets[version] = artifact, pack(fixture, artifact)
    releases = [release(v, filename, checksum) for v, (_, checksum) in assets.items()]
    listing = scratch / "releases.json"
    os.environ["OTP_UPDATE_RELEASES"] = str(listing)
    listing.write_text(json.dumps(releases), encoding="utf-8")

    def invoke(*args, status=0, direct=None):
        if direct:
            command = [str(direct / runtime), "-I", "-B", str(direct / "otp.pyz"), *args]
        elif WINDOWS:
            command = [os.environ["COMSPEC"], "/d", "/c", "otp", *args]
        else:
            command = [str(launcher), *args]
        result = subprocess.run(command, stdin=subprocess.DEVNULL, capture_output=True,
                                text=True, timeout=120, cwd=scratch)
        assert result.returncode == status, (args, result.returncode, result.stdout, result.stderr)
        return result.stdout + result.stderr

    def transport_for(version, artifact=None):
        os.environ["OTP_UPDATE_ASSET_FILE"] = str(artifact or assets[version][0])
        os.environ["OTP_UPDATE_ASSET_URL"] = f"{RELEASES}/v{version}/{filename}"

    def verify_current(version):
        assert invoke("--version").strip() == "CLI Authenticator " + version
        assert before == {p.name: p.read_bytes() for p in vault.iterdir() if p.is_file()}, "Vault bytes changed"

    versions = invoke("update", "--list")
    assert versions.index("v" + LATEST) < versions.index("v" + FIRST)
    assert "Choose a newer version" in invoke("update", "--version", "1.6.0", status=1)
    assert "is unavailable" in invoke("update", "--version", "900.2.0", status=1)
    assert "not allowed" in invoke("update", "--list", "--version", FIRST, status=2)

    listing.write_text(json.dumps([release(FIRST, filename, "0" * 64)]), encoding="utf-8")
    transport_for(FIRST)
    assert "checksum did not match" in invoke("update", "--version", FIRST, status=1).lower()
    verify_current(CURRENT)
    listing.write_text(json.dumps([release(FIRST, filename, assets[LATEST][1])]), encoding="utf-8")
    transport_for(FIRST, assets[LATEST][0])
    expected = "bundled cli version did not match" if WINDOWS else "bundled executable could not be verified"
    assert expected in invoke("update", "--version", FIRST, status=1).lower()
    verify_current(CURRENT)

    listing.write_text(json.dumps(releases), encoding="utf-8")
    transport_for(FIRST)
    assert f"Updated CLI Authenticator from v{CURRENT} to v{FIRST}" in invoke("update", "--version", "v" + FIRST)
    verify_current(FIRST)
    transport_for(LATEST)
    assert "active installation changed" in invoke("update", direct=app, status=1).lower()
    verify_current(FIRST)
    assert f"Updated CLI Authenticator from v{FIRST} to v{LATEST}" in invoke("update")
    verify_current(LATEST)

    del os.environ["OTP_UPDATE_RELEASES"]
    assert "No newer stable version is available" in invoke("update", "--list")
    if WINDOWS:
        helper.verify_code("0042")
    else:
        assert b"s remaining)" in helper.terminal(launcher, ["show", "1"], helper.PROMPTS, os.environ)
    print(f"PASS: {target} version list and selection, verified update, failed-update preservation, stale launcher and existing PIN/TOTP")


def main():
    baseline, old_launcher = map(Path, sys.argv[1:3])
    target = sys.argv[3]
    terminal_support = Path(sys.argv[4]) if WINDOWS else None
    fixture = Path(os.environ.pop("UPDATE_TEST_APP_FILE"))
    payload = fixture.read_bytes()
    fixture.unlink()
    with ZipFile(BytesIO(payload)) as delta:
        with TemporaryDirectory(prefix="otp update ") as temp:
            run_scenario(Path(temp), baseline.resolve(), old_launcher.resolve(), target, delta, terminal_support)


if __name__ == "__main__":
    main()
