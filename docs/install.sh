#!/bin/sh
set -eu

fail() {
  printf 'cli-authenticator: %s\n' "$*" >&2
  exit 1
}

version=1.5.0
case "$(uname -s):$(uname -m)" in
  Darwin:arm64)
    platform=macos-apple-silicon
    checksum=f7aca30a62eb6b8a36728535305005752ad8bfca83f996cccc5e5fec3093a357 ;;
  Darwin:x86_64)
    platform=macos-intel
    checksum=e6b43a7cd9737b271f037bdd96197aa981fb79ec054567f78c921968bc568aa0 ;;
  Linux:x86_64)
    platform=linux-x64
    checksum=9f87f433957819dcbccf99c0fb5ee964d6a46aaab5df27396c259826813c4848 ;;
  Linux:aarch64|Linux:arm64)
    platform=linux-arm64
    checksum=1e8ee77551bef1774a81204d3f46abadb08da3478b0d1a0f00bcf9d660223aaa ;;
  *) fail 'Use the OS-specific download at https://ttr1563.github.io/cli-authenticator/.' ;;
esac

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

if [ -L "$target" ] || [ -e "$target" ]; then
  [ ! -L "$target" ] && [ -d "$target" ] &&
    [ -f "$target/.archive-sha256" ] && grep -Fxq "$checksum" "$target/.archive-sha256" &&
    "$target/otp" --help >/dev/null || fail "Existing installation at $target could not be verified."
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
  "$scratch/cli-authenticator/otp" --help >/dev/null ||
    fail 'The bundled executable could not start on this computer.'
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
