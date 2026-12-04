#!/bin/bash
set -euo pipefail

target=$1
case "$target" in
  windows-x64) suffix=zip ;;
  *) suffix=tar.gz ;;
esac
download_asset() {
  local url=$1 output=$2
  if [[ ! "$url" =~ ^https://release-assets\.githubusercontent\.com/[^\"[:space:]]+$ ]]; then
    printf 'Invalid GitHub draft asset URL for %s.\n' "$target" >&2
    exit 1
  fi
  printf 'url = "%s"\n' "$url" | curl --config - --fail --silent --show-error \
    --proto '=https' --max-time 120 --output "$output"
}
if jq -e 'has("update_fixture")' <<< "$DRAFT_RELEASE_URLS" >/dev/null; then
  umask 077
  destination=${RUNNER_TEMP:?}
  if [[ "$target" == windows-x64 ]]; then destination=$(cygpath -u "$destination"); fi
  fixture=$(mktemp "$destination/otp-update-app.XXXXXX")
  url=$(jq -er '.update_fixture | strings' <<< "$DRAFT_RELEASE_URLS")
  checksum=$(jq -er '.update_sha256 | strings | select(test("^[a-f0-9]{64}$"))' <<< "$DRAFT_RELEASE_URLS")
  download_asset "$url" "$fixture"
  if command -v sha256sum >/dev/null 2>&1; then
    printf '%s  %s\n' "$checksum" "$fixture" | sha256sum -c - >/dev/null
  else
    printf '%s  %s\n' "$checksum" "$fixture" | shasum -a 256 -c - >/dev/null
  fi
  if [[ "$target" == windows-x64 ]]; then fixture=$(cygpath -w "$fixture"); fi
  printf 'UPDATE_TEST_APP_FILE=%s\n' "$fixture" >> "$GITHUB_ENV"
  exit 0
fi
url=$(jq -er --arg target "$target" '.[$target] | strings' <<< "$DRAFT_RELEASE_URLS")
archive="cli-authenticator-$target.$suffix"
download_asset "$url" "$archive"
case "$target" in
  windows-x64) path=$(cygpath -w "$PWD/$archive") ;;
  *) path="$PWD/$archive" ;;
esac
printf 'RELEASE_CANDIDATE_FILE=%s\n' "$path" >> "$GITHUB_ENV"
