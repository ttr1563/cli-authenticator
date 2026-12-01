"""Synchronize embedded installer pins from a verified release checksum file."""

import argparse
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent.parent
PREFIX = "https://github.com/ttr1563/cli-authenticator/releases/download/v"
TARGETS = (
    "windows-x64", "macos-apple-silicon", "macos-intel", "linux-x64", "linux-arm64",
)
FILES = {
    target: "cli-authenticator-" + target + (".zip" if target == "windows-x64" else ".tar.gz")
    for target in TARGETS
}


def replace_once(text, pattern, replacement):
    updated, count = re.subn(pattern, lambda match: replacement(match), text, flags=re.MULTILINE)
    if count != 1:
        raise ValueError(f"Expected exactly one installer field matching {pattern}; found {count}.")
    return updated


def release_pins(version, checksum_file):
    hashes = {}
    for line in checksum_file.read_text(encoding="utf-8").splitlines():
        checksum, filename = line.split(maxsplit=1)
        if not re.fullmatch(r"[a-f0-9]{64}", checksum) or filename in hashes:
            raise ValueError("Invalid or duplicate release checksum.")
        hashes[filename] = checksum
    return {
        "version": version,
        "assets": {target: {"file": name, "sha256": hashes[name]} for target, name in FILES.items()},
    }


def synchronized_files(pins):
    version = pins["version"]
    assets = pins["assets"]
    hashes = {target: entry["sha256"] for target, entry in assets.items()}
    ps_path = ROOT / "docs/install.ps1"
    ps = ps_path.read_text(encoding="utf-8")
    ps = replace_once(ps, r"^(    \$version = )'.*'$", lambda m: f"{m[1]}'{version}'")
    ps = replace_once(ps, r"^(    \$archiveUrl = )'.*'$",
                      lambda m: f"{m[1]}'{PREFIX}{version}/{FILES['windows-x64']}'")
    ps = replace_once(ps, r"^(    \$expectedHash = )'.*'$", lambda m: f"{m[1]}'{hashes['windows-x64']}'")

    sh_path = ROOT / "docs/install.sh"
    sh = sh_path.read_text(encoding="utf-8")
    sh = replace_once(sh, r"^version=.*$", lambda _: f"version={version}")

    formula_path = ROOT / "Formula/cli-authenticator.rb"
    formula = formula_path.read_text(encoding="utf-8")
    formula = replace_once(formula, r'^  version ".*"$', lambda _: f'  version "{version}"')

    for target in TARGETS[1:]:
        checksum = hashes[target]
        sh = replace_once(sh, rf"^(    platform={target}\n    checksum=)[a-f0-9]{{64}}",
                          lambda m: m[1] + checksum)
        formula = replace_once(
            formula, rf"^(      url )\"[^\"\n]+/{FILES[target]}\"\n(      sha256 )\"[a-f0-9]{{64}}\"",
            lambda m: f'{m[1]}"{PREFIX}{version}/{FILES[target]}"\n{m[2]}"{checksum}"',
        )

    spec_path = ROOT / "packaging/rpm/cli-authenticator.spec"
    spec = spec_path.read_text(encoding="utf-8")
    spec = replace_once(spec, r"^(Version:\s+)[^\n]+$", lambda m: m[1] + version)
    for arch, target in (("x86_64", "linux-x64"), ("aarch64", "linux-arm64")):
        spec = replace_once(
            spec, rf"^(%ifarch {arch}\n[^\n]+\n%global archive_sha256 )[a-f0-9]{{64}}$",
            lambda m: m[1] + hashes[target],
        )

    return {ps_path: ps, sh_path: sh, formula_path: formula, spec_path: spec}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    subparsers = parser.add_subparsers(dest="command", required=True)
    update = subparsers.add_parser("update")
    update.add_argument("version")
    update.add_argument("checksums", type=Path)
    subparsers.add_parser("check")
    args = parser.parse_args()
    manifest = ROOT / "packaging/release-assets.json"

    if args.command == "update":
        if not re.fullmatch(r"\d+\.\d+\.\d+", args.version):
            parser.error("Use a major.minor.patch release version.")
        pins = release_pins(args.version, args.checksums)
        files = synchronized_files(pins)
        for file, content in files.items():
            file.write_text(content, encoding="utf-8")
        manifest.write_text(json.dumps(pins, indent=2) + "\n", encoding="utf-8")
    else:
        pins = json.loads(manifest.read_text(encoding="utf-8"))
        for file, expected in synchronized_files(pins).items():
            if file.read_text(encoding="utf-8") != expected:
                parser.exit(1, f"Release pin differs from manifest: {file.relative_to(ROOT)}\n")


if __name__ == "__main__":
    main()
