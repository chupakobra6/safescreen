prepare_app_bundle() {
  local bundle="$1"
  local build_number="$2"
  local info_plist="$bundle/Contents/Info.plist"

  mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources"
  cp "$repository_root/Packaging/macOS/Info.plist" "$info_plist"
  cp "$repository_root/Packaging/macOS/AppIcon.icns" "$bundle/Contents/Resources/AppIcon.icns"
  plutil -replace CFBundleVersion -string "$build_number" "$info_plist"
}

sign_app_bundle() {
  local bundle="$1"
  xattr -cr "$bundle"
  codesign --force --sign - --timestamp=none "$bundle"
  codesign --verify --deep --strict --verbose=2 "$bundle"
}
