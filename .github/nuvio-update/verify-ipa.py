"""Check the archive identity before allowing TVSign to consume a release."""
import plistlib
import sys
import zipfile

BUNDLE_ID = "com.pyksel.nuviotvos"
APP = "Payload/NuvioTV.app"

with zipfile.ZipFile(sys.argv[1]) as ipa:
    broken = ipa.testzip()
    if broken is not None:
        raise ValueError(f"Corrupt IPA member: {broken}")

    app = plistlib.loads(ipa.read(f"{APP}/Info.plist"))
    if app["CFBundleIdentifier"] != BUNDLE_ID:
        raise ValueError(f"Unexpected application ID: {app['CFBundleIdentifier']}")
    if app["CFBundleShortVersionString"] != sys.argv[2]:
        raise ValueError(f"IPA version {app['CFBundleShortVersionString']} differs from {sys.argv[2]}")
    if app["CFBundleSupportedPlatforms"] != ["AppleTVOS"]:
        raise ValueError("IPA is not an Apple TV device build")
    ipa.getinfo(f"{APP}/{app['CFBundleExecutable']}")

    extensions = [
        plistlib.loads(ipa.read(path))
        for path in ipa.namelist()
        if path.startswith(f"{APP}/PlugIns/") and path.endswith(".appex/Info.plist")
    ]
    if f"{BUNDLE_ID}.TopShelf" not in {ext["CFBundleIdentifier"] for ext in extensions}:
        raise ValueError("Top Shelf extension identity changed or the extension is missing")
    if f"{APP}/embedded.mobileprovision" in ipa.namelist():
        raise ValueError("TVSign needs the existing unsigned artifact with no provisioning profile")
