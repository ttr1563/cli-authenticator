#!/bin/sh
set -eu

fail() {
  printf 'cli-authenticator: %s\n' "$*" >&2
  exit 1
}

version=1.7.4
case "$(uname -s):$(uname -m)" in
  Darwin:arm64)
    platform=macos-apple-silicon
    checksum=0b8aeaed1e0d4299b21c2ced66e66da667b218d713c2e62c807470d425342924 ;;
  Darwin:x86_64)
    platform=macos-intel
    checksum=94840a873c07cdc91fd2f00ebf44adf8724107b80832993425c1dab726794cbe ;;
  Linux:x86_64)
    platform=linux-x64
    checksum=d1d528ef67258858adf0a50d5ad546f257882f1086f77b2b9b60f73e03e506af ;;
  Linux:aarch64|Linux:arm64)
    platform=linux-arm64
    checksum=252f4bf1bff9e7975b09dcab74a2c1a518e2c11c31a63002766895591fc6643c ;;
  *) fail 'Use the OS-specific download at https://ttr1563.github.io/cli-authenticator/.' ;;
esac

current=
if [ "$#" -ne 0 ]; then
  [ "$#" -eq 4 ] && [ "$1" = '--update' ] || fail 'Unexpected installer arguments.'
  version=$2
  checksum=$3
  current=$4
  case "$version:$current" in *[!0123456789.:]*) fail 'An update requires a newer stable version.' ;; esac
  LC_ALL=C awk -v to="$version" -v from="$current" '
    BEGIN {
      pattern = "^(0|[1-9][0-9]{0,5})([.](0|[1-9][0-9]{0,5})){2}$"
      if (to !~ pattern || from !~ pattern) exit 1
      split(to, target, ".")
      split(from, current, ".")
      for (i = 1; i <= 3; i++) {
        if (target[i] + 0 != current[i] + 0) exit !(target[i] + 0 > current[i] + 0)
      }
      exit 1
    }
  ' || fail 'An update requires a newer stable version.'
  [ "${#checksum}" -eq 64 ] || fail 'An update requires a SHA-256 checksum.'
  case "$checksum" in *[!0123456789abcdef]*) fail 'An update requires a SHA-256 checksum.' ;; esac
fi

: "${HOME:?HOME must point to your user directory}"
root="$HOME/.local/opt/cli-authenticator"
bindir="$HOME/.local/bin"
launcher="$bindir/otp"
target="$root/$version"
marker='# Managed by the CLI Authenticator installer'

if [ -L "$launcher" ] || { [ -e "$launcher" ] && ! { [ -f "$launcher" ] && grep -Fxq "$marker" "$launcher"; }; }; then
  fail "An existing command already uses $launcher. Move it before installing."
fi

umask 077
mkdir -p "$root" "$bindir"
lock="$root/.install-lock"
mkdir "$lock" 2>/dev/null || fail "Another installation is in progress (lock: $lock)."
scratch=
shim=
cleanup() {
  [ -z "$scratch" ] || rm -rf -- "$scratch"
  [ -z "$shim" ] || rm -f -- "$shim"
  rmdir "$lock"
}
trap cleanup 0
trap 'exit 1' HUP INT TERM

if [ -n "$current" ]; then
  expected=$(printf 'exec "$HOME/.local/opt/cli-authenticator/%s/otp" "$@"\n' "$current")
  [ ! -L "$launcher" ] && [ -f "$launcher" ] && grep -Fxq "$marker" "$launcher" &&
    grep -Fxq "$expected" "$launcher" ||
    fail 'The active installation changed. Run otp update again from the active launcher.'
fi

verify_installation() {
  [ -x "$1/otp" ] && "$1/otp" --help >/dev/null || return 1
  [ -z "$current" ] || [ "$("$1/otp" --version)" = "CLI Authenticator $version" ]
}

if [ -L "$target" ] || [ -e "$target" ]; then
  [ ! -L "$target" ] && [ -d "$target" ] &&
    [ -f "$target/.archive-sha256" ] && grep -Fxq "$checksum" "$target/.archive-sha256" &&
    verify_installation "$target" || fail "Existing installation at $target could not be verified."
else
  scratch=$(mktemp -d "$root/.install.XXXXXX")
  filename="cli-authenticator-$platform.tar.gz"
  curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
    --connect-timeout 15 --max-time 120 \
    "https://github.com/ttr1563/cli-authenticator/releases/download/v$version/$filename" \
    --output "$scratch/$filename"

  if command -v sha256sum >/dev/null 2>&1; then
    printf '%s  %s\n' "$checksum" "$scratch/$filename" | sha256sum -c - >/dev/null ||
      fail 'Download checksum did not match.'
  else
    printf '%s  %s\n' "$checksum" "$scratch/$filename" | shasum -a 256 -c - >/dev/null ||
      fail 'Download checksum did not match.'
  fi

  tar -xzf "$scratch/$filename" -C "$scratch"
  verify_installation "$scratch/cli-authenticator" ||
    fail 'The bundled executable could not be verified on this computer.'
  printf '%s\n' "$checksum" > "$scratch/cli-authenticator/.archive-sha256"
  mv "$scratch/cli-authenticator" "$target"
fi

shim=$(mktemp "$bindir/.otp.XXXXXX")
{
  printf '%s\n' '#!/bin/sh' "$marker"
  printf 'exec "$HOME/.local/opt/cli-authenticator/%s/otp" "$@"\n' "$version"
} > "$shim"
chmod 755 "$shim"
mv -f "$shim" "$launcher"
shim=

printf 'Installed CLI Authenticator %s.\n' "$version"
printf '%s\n' 'Start with: "$HOME/.local/bin/otp" --help'
if [ "$(command -v otp || true)" = "$launcher" ]; then
  printf '%s\n' 'You can also run: otp --help'
fi
