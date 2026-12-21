#!/bin/bash
set -euo pipefail
build_app() {
    local sdk="$1" output="$2" target="$3" platform="$4"
    local app="$output/EyeGuardian.app"
    mkdir -p "$app"
    xcrun --sdk "$sdk" swiftc -swift-version 5 -target "$target" -sdk "$(xcrun --sdk "$sdk" --show-sdk-path)" \
        -module-name EyeGuardian -parse-as-library -O EyeGuard/*.swift -o "$app/EyeGuardian"
    cp EyeGuard/Info.plist "$app/"
    plutil -replace CFBundleSupportedPlatforms -json "[\"$platform\"]" "$app/Info.plist"
    test "$(plutil -extract CFBundleSupportedPlatforms.0 raw "$app/Info.plist")" = "$platform"
    plutil -replace CFBundleVersion -string "${GITHUB_RUN_NUMBER:-1}" "$app/Info.plist"
    plutil -lint "$app/Info.plist"
    for size in 120 180; do
        sips -z "$size" "$size" Android/app/src/main/res/drawable/eye_guard_logo.png --out "$app/Icon$size.png"
    done
    if [[ "$sdk" == iphonesimulator ]]; then
        codesign --force --sign - "$app"
    fi
}
build_app iphoneos Payload arm64-apple-ios17.0 iPhoneOS
ditto -c -k --keepParent Payload EyeGuardian-unsigned.ipa
shasum -a 256 EyeGuardian-unsigned.ipa > SHA256SUMS.txt
unzip -t EyeGuardian-unsigned.ipa
build_app iphonesimulator simulator "$(uname -m)-apple-ios17.0-simulator" iPhoneSimulator
