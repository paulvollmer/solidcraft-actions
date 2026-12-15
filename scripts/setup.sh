#!/usr/bin/env bash
# Install solidcraft-cli from a tangency-labs/solidcraft release and put it on PATH.
set -euo pipefail

release_repo="tangency-labs/solidcraft"

curl_fetch() {
  curl --connect-timeout 20 --retry 5 --retry-delay 2 --retry-all-errors -fsSL "$@"
}

normalize_version() {
  local version=$1
  version=${version#v}
  if [[ ! $version =~ ^[0-9]+\.[0-9]+\.[0-9]+([.-][0-9A-Za-z.]+)?$ ]]; then
    echo "invalid solidcraft-cli version: ${version}" >&2
    return 1
  fi
  printf '%s\n' "$version"
}

asset_name() {
  local os=$1 arch=$2 version=$3
  local platform ext
  case "$os" in
    Linux)
      ext=tar.gz
      case "$arch" in
        X64) platform=linux-x86_64 ;;
        ARM64) platform=linux-aarch64 ;;
        *)
          echo "unsupported runner arch ${arch} on ${os}" >&2
          return 1
          ;;
      esac
      ;;
    macOS)
      ext=zip
      case "$arch" in
        X64) platform=macos-x86_64 ;;
        ARM64) platform=macos-aarch64 ;;
        *)
          echo "unsupported runner arch ${arch} on ${os}" >&2
          return 1
          ;;
      esac
      ;;
    *)
      echo "unsupported runner os ${os}" >&2
      return 1
      ;;
  esac
  printf 'solidcraft-cli-%s-%s.%s\n' "$version" "$platform" "$ext"
}

verify_checksum() {
  local sums=$1 file=$2
  local name expected actual
  name=$(basename "$file")
  expected=$(awk -v n="$name" '{ gsub(/\r/, ""); if ($2 == n) { print $1; exit } }' "$sums")
  if [[ -z $expected ]]; then
    echo "SHA256SUMS.txt has no entry for ${name}" >&2
    return 1
  fi
  if command -v sha256sum >/dev/null 2>&1; then
    actual=$(sha256sum "$file" | awk '{ print $1 }')
  else
    actual=$(shasum -a 256 "$file" | awk '{ print $1 }')
  fi
  if [[ $expected != "$actual" ]]; then
    echo "checksum mismatch for ${name}" >&2
    echo "expected ${expected}" >&2
    echo "actual   ${actual}" >&2
    return 1
  fi
}

find_cli() {
  local root=$1
  local path
  local matches=()
  while IFS= read -r path; do
    matches+=("$path")
  done < <(find "$root" -type f -name solidcraft-cli)
  if [[ ${#matches[@]} -ne 1 ]]; then
    echo "archive contains ${#matches[@]} solidcraft-cli binaries, want 1" >&2
    if [[ ${#matches[@]} -gt 0 ]]; then
      printf '  %s\n' "${matches[@]}" >&2
    fi
    return 1
  fi
  printf '%s\n' "${matches[0]}"
}

cli_version() {
  local bin=$1
  "$bin" --version | awk '{ print $NF }'
}

resolve_version() {
  local requested=${1:-}
  local token=${2:-}
  local tag

  if [[ -z $requested || $requested == latest ]]; then
    if ! command -v jq >/dev/null 2>&1; then
      echo "jq is required to resolve the latest solidcraft-cli release" >&2
      return 1
    fi
    local -a curl_args=(-H "Accept: application/vnd.github+json")
    if [[ -n $token ]]; then
      curl_args+=(-H "Authorization: Bearer ${token}")
    fi
    tag=$(curl_fetch "${curl_args[@]}" "https://api.github.com/repos/${release_repo}/releases/latest" |
      jq -r '.tag_name // empty')
    if [[ -z $tag ]]; then
      echo "could not read tag_name from the latest ${release_repo} release" >&2
      return 1
    fi
    normalize_version "$tag"
    return
  fi

  normalize_version "$requested"
}

install_cli() {
  local version=$1 os=$2 arch=$3
  local asset url root download extract archive sums bin bindir got

  asset=$(asset_name "$os" "$arch" "$version")
  url="https://github.com/${release_repo}/releases/download/v${version}"
  root="${RUNNER_TOOL_CACHE}/solidcraft-cli/${version}/${os}-${arch}"
  download="${root}/download"
  extract="${root}/extract"
  rm -rf "$root"
  mkdir -p "$download" "$extract"
  archive="${download}/${asset}"
  sums="${download}/SHA256SUMS.txt"

  echo "Downloading ${asset}"
  curl_fetch -o "$archive" "${url}/${asset}"
  curl_fetch -o "$sums" "${url}/SHA256SUMS.txt"
  verify_checksum "$sums" "$archive"

  case "$asset" in
    *.tar.gz) tar -xzf "$archive" -C "$extract" ;;
    *.zip) unzip -qo "$archive" -d "$extract" ;;
    *)
      echo "unknown archive type: ${asset}" >&2
      return 1
      ;;
  esac

  bin=$(find_cli "$extract")
  chmod +x "$bin"
  if [[ $os == macOS ]]; then
    xattr -dr com.apple.quarantine "$bin" 2>/dev/null || true
  fi

  got=$(cli_version "$bin")
  if [[ $got != "$version" ]]; then
    echo "solidcraft-cli --version printed ${got}, want ${version}" >&2
    return 1
  fi

  bindir=$(dirname "$bin")
  echo "$bindir" >>"$GITHUB_PATH"
  {
    echo "version=${version}"
    echo "bin=${bin}"
  } >>"$GITHUB_OUTPUT"
  echo "Installed solidcraft-cli ${version} at ${bin}"
}

main() {
  : "${RUNNER_OS:?RUNNER_OS is required}"
  : "${RUNNER_ARCH:?RUNNER_ARCH is required}"
  : "${RUNNER_TOOL_CACHE:?RUNNER_TOOL_CACHE is required}"
  : "${GITHUB_PATH:?GITHUB_PATH is required}"
  : "${GITHUB_OUTPUT:?GITHUB_OUTPUT is required}"

  local version
  version=$(resolve_version "${INPUT_VERSION:-}" "${INPUT_TOKEN:-}")
  install_cli "$version" "$RUNNER_OS" "$RUNNER_ARCH"
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  main "$@"
fi
