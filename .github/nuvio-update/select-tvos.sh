#!/usr/bin/env bash
set -euo pipefail

[[ "$(uname -m)" == arm64 ]] || { echo "Apple Silicon is required by the vendored simulator frameworks." >&2; exit 1; }
if [[ -n "$XCODE_DEVELOPER_DIR" ]]; then
  export DEVELOPER_DIR="$XCODE_DEVELOPER_DIR"
else
  export DEVELOPER_DIR="$(xcode-select -p)"
  # The persistent Mac needs room for SwiftPM, simulator tests and an archive.
  free_kib=$(df -k "$GITHUB_WORKSPACE" | awk 'NR==2 {print $4}')
  (( free_kib >= 15 * 1024 * 1024 )) || { echo "The self-hosted runner needs at least 15 GiB free." >&2; exit 1; }
fi

test -x "$DEVELOPER_DIR/usr/bin/xcodebuild"
xcode_version=$(xcodebuild -version)
printf '%s\n' "$xcode_version"
major=$(awk '/^Xcode / {split($2, version, "."); print version[1]}' <<< "$xcode_version")
[[ "$major" =~ ^[0-9]+$ ]] && (( major >= 26 )) || { echo "Xcode 26 or later is required." >&2; exit 1; }
xcrun --sdk appletvos --show-sdk-path
xcrun --sdk appletvsimulator --show-sdk-path

device=$(xcrun simctl list devices available --json | python3 -c '
import json
import sys

expected = sys.argv[1].replace(".", "-")
devices = json.load(sys.stdin)["devices"]
runtime_devices = [
    (tuple(map(int, runtime.split(".tvOS-")[1].split("-"))), device)
    for runtime, entries in devices.items()
    if ".tvOS-" in runtime and (not expected or runtime.endswith(".tvOS-" + expected))
    for device in entries
    if device["name"].startswith("Apple TV")
]
if not runtime_devices:
    requested = sys.argv[1] or "any installed version"
    sys.exit(f"No available Apple TV simulator for tvOS {requested}")
_, selected = max(runtime_devices, key=lambda pair: (pair[0], "4K" in pair[1]["name"], pair[1]["state"] == "Booted"))
print(selected["udid"])
' "$TVOS_RUNTIME")

{
  printf 'DEVELOPER_DIR=%s\n' "$DEVELOPER_DIR"
  printf 'NUVIO_TEST_DESTINATION=platform=tvOS Simulator,id=%s\n' "$device"
  printf 'NUVIO_BUILD_ROOT=%s\n' "$(mktemp -d "$RUNNER_TEMP/nuvio-build.XXXXXX")"
} >> "$GITHUB_ENV"
