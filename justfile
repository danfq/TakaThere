app := "build/TakaThere.app"

# list recipes
default:
    @just --list

# run from source, without the bundle
dev:
    swift run

# run the tests
test:
    swift test

# build a release .app into build/
bundle:
    swift build -c release --arch arm64 --arch x86_64
    rm -rf {{app}} build/AppIcon.iconset
    mkdir -p {{app}}/Contents/MacOS {{app}}/Contents/Resources build/AppIcon.iconset
    cp "$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/TakaThere" {{app}}/Contents/MacOS/
    cp Resources/Info.plist {{app}}/Contents/
    for size in 16 32 128 256 512; do \
        sips -s format png -z $size $size assets/icon.svg --out build/AppIcon.iconset/icon_${size}x${size}.png >/dev/null; \
        sips -s format png -z $((size * 2)) $((size * 2)) assets/icon.svg --out build/AppIcon.iconset/icon_${size}x${size}@2x.png >/dev/null; \
    done
    iconutil -c icns build/AppIcon.iconset -o {{app}}/Contents/Resources/AppIcon.icns
    codesign --force --sign - {{app}}
    @echo "built {{app}}"

# bundle, copy to /Applications and open it
install: bundle
    pkill -x TakaThere || true
    rm -rf /Applications/TakaThere.app
    cp -R {{app}} /Applications/
    open /Applications/TakaThere.app
