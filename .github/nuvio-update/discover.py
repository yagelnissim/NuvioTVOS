"""Emit a GitHub Actions matrix for upstream tvOS releases awaiting publication."""
import json
import re
import sys

HOSTED_RUNNERS = [
    {"lane": "macos26", "labels": ["macos-26"], "xcode": "/Applications/Xcode_26.5.app/Contents/Developer", "runtime": "26.5"},
    {"lane": "macos15", "labels": ["macos-15"], "xcode": "/Applications/Xcode_26.3.app/Contents/Developer", "runtime": "26.2"},
    {"lane": "xcode27", "labels": ["xcode-27"], "xcode": "/Applications/Xcode_27.1.app/Contents/Developer", "runtime": "27.0"},
]
MAC_MINI = {"lane": "macmini", "labels": ["self-hosted", "macOS", "ARM64", "nuvio-tvos"], "xcode": "", "runtime": ""}
MINIMUM = (3, 5, 8)
UPSTREAM_TAG = re.compile(r"tvos-(?:beta-)?(\d+\.\d+\.\d+)")

with open(sys.argv[1]) as upstream_file, open(sys.argv[2]) as local_file:
    upstream = [release for page in json.load(upstream_file) for release in page]
    local = [release for page in json.load(local_file) for release in page]

published = {
    release["tag_name"]
    for release in local
    if not release["draft"] and any(
        asset["name"].endswith(".ipa") and asset["state"] == "uploaded"
        for asset in release["assets"]
    )
}
pending = {}
for release in upstream:
    source_tag = release["tag_name"]
    match = UPSTREAM_TAG.fullmatch(source_tag)
    if release["draft"] or match is None:
        continue
    version = match[1]
    version_key = tuple(map(int, version.split(".")))
    tag = f"v{version}"
    if version_key < MINIMUM or tag in published:
        continue
    candidate = {"source_tag": source_tag, "version": version, "tag": tag}
    if version_key in pending and pending[version_key] != candidate:
        raise ValueError(f"Two upstream release tags use version {version}")
    pending[version_key] = candidate

runners = [MAC_MINI] if len(sys.argv) > 4 and sys.argv[4] == "true" else HOSTED_RUNNERS

# Stay below GitHub Actions' 256 jobs per matrix while allowing the next poll to drain any backlog.
matrix = {"include": [pending[key] for key in sorted(pending)[:32]]}
build_matrix = {"include": [
    {**candidate, **runner} for candidate in matrix["include"] for runner in runners
]}
with open(sys.argv[3], "a") as output:
    print(f"matrix={json.dumps(matrix, separators=(',', ':'))}", file=output)
    print(f"build_matrix={json.dumps(build_matrix, separators=(',', ':'))}", file=output)
    print(f"pending={'true' if pending else 'false'}", file=output)
