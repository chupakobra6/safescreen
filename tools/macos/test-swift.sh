#!/bin/sh
set -eu

developer_dir=$(xcode-select -p)
report=$(mktemp "${TMPDIR:-/tmp}/overlay-swift-tests.XXXXXX")
trap 'rm -f "$report"' EXIT

DEVELOPER_DIR="$developer_dir" xcrun swift test --enable-swift-testing --disable-xctest -Xswiftc -F \
  -Xswiftc "$developer_dir/Library/Developer/Frameworks" "$@" --xunit-output "$report"

if [ ! -s "$report" ] || [ "$(xmllint --xpath 'boolean(/testsuites/testsuite/testcase[not(skipped)])' "$report")" != true ]; then
  printf '%s\n' 'Swift Testing не выполнил ни одного теста. Проверь фильтр и настройки toolchain.' >&2
  exit 1
fi
