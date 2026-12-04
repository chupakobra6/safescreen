#!/bin/zsh

set -euo pipefail

script_directory="${0:A:h}"
repository_root="${script_directory:h:h}"
source "$script_directory/app-bundle.sh"

scratch="$(mktemp -d)"
trap 'chflags -R nouchg "$scratch" || true; rm -rf "$scratch"' EXIT
installed="$scratch/Overlay Browser.app"
staged="$scratch/staging/Overlay Browser.app"

stage_bundle() {
  prepare_app_bundle "$staged" "$1"
  cp /usr/bin/true "$staged/Contents/MacOS/OverlayBrowser"
  sign_app_bundle "$staged"
}

replace_bundle() {
  swift "$script_directory/replace-app-bundle.swift" "$staged" "$installed"
}

assert_bundle_version() {
  local bundle="$1"
  local version="$2"
  [[ "$(plutil -extract CFBundleVersion raw -o - "$bundle/Contents/Info.plist")" == "$version" ]]
  codesign --verify --deep --strict "$bundle"
}

stage_bundle 1
replace_bundle
[[ ! -e "$staged" ]]
assert_bundle_version "$installed" 1

stage_bundle 2
chflags uchg "$staged"
if failure="$(replace_bundle 2>&1)"; then
  print -u2 -r -- "Replacement unexpectedly accepted an immutable staged bundle"
  exit 1
fi
[[ "$failure" == "Cannot replace "* ]]
assert_bundle_version "$installed" 1
assert_bundle_version "$staged" 2

chflags nouchg "$staged"
replace_bundle
assert_bundle_version "$installed" 2
assert_bundle_version "$staged" 1
