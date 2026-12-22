#!/bin/sh
set -eu

fail() {
  printf 'cli-authenticator: %s\n' "$*" >&2
  exit 1
}

version=1.7.6
case "$(uname -s):$(uname -m)" in
  Darwin:arm64)
    platform=macos-apple-silicon
    checksum=09d896c922aef2b02fc7202f232e2aa1ba5ea4473f8eba766e252cd3e0fdaa43 ;;
  Darwin:x86_64)
    platform=macos-intel
    checksum=4fa7c9a2e70b2696959dea6f5015549f88dfd430b995ae32495ba46aeff76915 ;;
  Linux:x86_64)
    platform=linux-x64
    checksum=0f7864715b75049e7fe88fe02931c3ba9d4f53518556c50d8ddabfd46992a288 ;;
  Linux:aarch64|Linux:arm64)
    platform=linux-arm64
    checksum=401d66ce6f82ff9e6728e881e4aba55063b2b5d28887f014ab769cab95288a2f ;;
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
