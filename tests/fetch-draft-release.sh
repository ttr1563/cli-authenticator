#!/bin/bash
set -euo pipefail

target=$1
case "$target" in
  windows-x64) suffix=zip ;;
  *) suffix=tar.gz ;;
esac
url=$(jq -er --arg target "$target" '.[$target] | strings' <<< "$DRAFT_RELEASE_URLS")
if [[ ! "$url" =~ ^https://release-assets\.githubusercontent\.com/[^\"[:space:]]+$ ]]; then
  printf 'Invalid GitHub draft asset URL for %s.\n' "$target" >&2
  exit 1
fi
archive="cli-authenticator-$target.$suffix"
printf 'url = "%s"\n' "$url" | curl --config - --fail --silent --show-error \
  --proto '=https' --max-time 120 --output "$archive"
case "$target" in
  windows-x64) path=$(cygpath -w "$PWD/$archive") ;;
  *) path="$PWD/$archive" ;;
esac
printf 'RELEASE_CANDIDATE_FILE=%s\n' "$path" >> "$GITHUB_ENV"
