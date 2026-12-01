#!/bin/sh
set -eu

fail() {
  printf 'cli-authenticator: %s\n' "$*" >&2
  exit 1
}

version=1.3.0
case "$(uname -s):$(uname -m)" in
  Darwin:arm64)
    platform=macos-apple-silicon
    checksum=1b0e2b9bd79899ab93806c3859e1dbc9b280d9e7a04d1277deb8d1ee171c276e ;;
  Darwin:x86_64)
    platform=macos-intel
    checksum=79710325f228bddf85391747abd489244183512d134c445ded93957c66eaa522 ;;
  Linux:x86_64)
    platform=linux-x64
    checksum=1024fc176a3d9d4f4a851da5639c25e1e75249a9838ed8b1ebc1614b3eaefc8c ;;
  Linux:aarch64|Linux:arm64)
    platform=linux-arm64
    checksum=3c1bd7bbdaf9019494b0b02fec27bd2f23dab0a46332ac26db8a5fd2fa9b043a ;;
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
