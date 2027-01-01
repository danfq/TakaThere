app := "build/TakaThere.app"

# the apple developer team every build is signed for
export TAKA_TEAM := env("TAKA_TEAM", "73H669GA5T")

# notarytool keychain profile, created once with xcrun notarytool store-credentials
notary := env("TAKA_NOTARY", "takathere")

# list recipes
default:
    @just --list

# run from source, without the bundle
dev:
    swift run

# run the tests
test:
    swift test

# build build/TakaThere.app, signed with Apple Development
bundle:
    scripts/bundle.sh dev

# bundle, copy to /Applications and open it
install: bundle
    pkill -x TakaThere || true
    rm -rf /Applications/TakaThere.app
    cp -R {{app}} /Applications/
    open /Applications/TakaThere.app

# sign with Developer ID, notarize and zip, for direct downloads
release:
    scripts/bundle.sh developer-id
    ditto -c -k --keepParent {{app}} build/TakaThere.zip
    xcrun notarytool submit build/TakaThere.zip --keychain-profile {{notary}} --wait
    xcrun stapler staple {{app}}
    rm build/TakaThere.zip
    ditto -c -k --keepParent {{app}} build/TakaThere.zip
    @echo "notarized build/TakaThere.zip"

# sign for the mac app store and package build/TakaThere.pkg
appstore:
    scripts/bundle.sh app-store

# render the app store screenshots into build/screenshots
# runs from the terminal, whose screen recording permission screencapture needs
screenshots:
    mkdir -p build
    swiftc -D SCREENSHOTS -swift-version 5 -O -target arm64-apple-macos26 \
        $(find Sources/TakaThere -name "*.swift" ! -name App.swift) scripts/screenshots/main.swift \
        -o build/screenshots-renderer
    build/screenshots-renderer build/screenshots
    # app store connect refuses any alpha channel, even a fully opaque one
    for png in build/screenshots/*.png; do sips -s format jpeg -s formatOptions 92 "$png" --out "${png%.png}.jpg" >/dev/null && rm "$png"; done
