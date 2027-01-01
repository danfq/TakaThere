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
