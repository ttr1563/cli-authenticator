#!/bin/bash
set -euo pipefail

target=$1
case "$target" in
  windows-x64) suffix=zip ;;
  *) suffix=tar.gz ;;
esac
asset_id=$(jq -er --arg target "$target" '.[$target] | numbers' <<< "$DRAFT_RELEASE_ASSETS")
archive="cli-authenticator-$target.$suffix"
gh api --header 'Accept: application/octet-stream' \
  "repos/$GITHUB_REPOSITORY/releases/assets/$asset_id" > "$archive"
case "$target" in
  windows-x64) path=$(cygpath -w "$PWD/$archive") ;;
  *) path="$PWD/$archive" ;;
esac
printf 'RELEASE_CANDIDATE_FILE=%s\n' "$path" >> "$GITHUB_ENV"
