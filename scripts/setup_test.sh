#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
# shellcheck source=setup.sh
source "$root/scripts/setup.sh"

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

assert_eq() {
  local got=$1 want=$2 label=$3
  if [[ $got != "$want" ]]; then
    fail "${label}: got ${got}, want ${want}"
  fi
}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

assert_eq "$(normalize_version "v0.65.0")" "0.65.0" "strip leading v"
assert_eq "$(normalize_version "0.63.0")" "0.63.0" "plain version"
if normalize_version "../etc" >/dev/null 2>&1; then
  fail "path-like version was accepted"
fi

printf '%s\n' 'package solidcraft' 'const SolidCraftVersion = "0.63.0"' >"$tmp/version.go"
assert_eq "$(parse_version_file "$tmp/version.go")" "0.63.0" "version file"
if parse_version_file "$tmp/missing.go" >/dev/null 2>&1; then
  fail "missing version file was accepted"
fi

assert_eq "$(asset_name Linux X64 0.65.0)" "solidcraft-cli-0.65.0-linux-x86_64.tar.gz" "linux x64"
assert_eq "$(asset_name Linux ARM64 0.65.0)" "solidcraft-cli-0.65.0-linux-aarch64.tar.gz" "linux arm64"
assert_eq "$(asset_name macOS ARM64 0.65.0)" "solidcraft-cli-0.65.0-macos-aarch64.zip" "macos arm64"
assert_eq "$(asset_name macOS X64 0.65.0)" "solidcraft-cli-0.65.0-macos-x86_64.zip" "macos x64"
assert_eq "$(asset_name Windows X64 0.65.0)" "solidcraft-cli-0.65.0-windows-x64.zip" "windows x64"
assert_eq "$(asset_name Windows ARM64 0.65.0)" "solidcraft-cli-0.65.0-windows-arm64.zip" "windows arm64"
assert_eq "$(asset_name Windows X86 0.63.0)" "solidcraft-cli-0.63.0-windows-x86.zip" "windows x86"
if asset_name FreeBSD X64 0.65.0 >/dev/null 2>&1; then
  fail "freebsd was accepted"
fi

payload="solidcraft-cli"
printf '%s' "$payload" >"$tmp/solidcraft-cli-0.65.0-linux-x86_64.tar.gz"
if command -v sha256sum >/dev/null 2>&1; then
  hash=$(sha256sum "$tmp/solidcraft-cli-0.65.0-linux-x86_64.tar.gz" | awk '{ print $1 }')
else
  hash=$(shasum -a 256 "$tmp/solidcraft-cli-0.65.0-linux-x86_64.tar.gz" | awk '{ print $1 }')
fi
printf '%s  %s\n' "$hash" "solidcraft-cli-0.65.0-linux-x86_64.tar.gz" >"$tmp/SHA256SUMS.txt"
verify_checksum "$tmp/SHA256SUMS.txt" "$tmp/solidcraft-cli-0.65.0-linux-x86_64.tar.gz"
printf '%s  %s\n' "deadbeef" "solidcraft-cli-0.65.0-linux-x86_64.tar.gz" >"$tmp/SHA256SUMS.txt"
if verify_checksum "$tmp/SHA256SUMS.txt" "$tmp/solidcraft-cli-0.65.0-linux-x86_64.tar.gz" >/dev/null 2>&1; then
  fail "bad checksum was accepted"
fi

echo "ok"
