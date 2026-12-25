#!/bin/bash
# Build, package and (optionally) publish an Utter release.
#
#   ./release.sh 3.0.0            build + dmg + checks only (nothing published)
#   ./release.sh 3.0.0 --publish  also tag, create the GitHub release and update the Homebrew tap
#
# Run scripts/setup-signing.sh once before the first release.

set -e

OWNER="Ramnarayanan11"
REPO="$OWNER/utter"
TAP_REPO="$OWNER/homebrew-tap"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$SCRIPT_DIR/build/release"
APP="$BUILD_DIR/Build/Products/Release/Utter.app"
SIGN_DIR="$HOME/.config/utter-signing"
SIGN_NAME="Utter Release Signing"

# Publish with this project's own GitHub sign-in, not whichever account gh has active
[ -d "$HOME/.config/gh-utter" ] && export GH_CONFIG_DIR="$HOME/.config/gh-utter"

RED='\033[0;31m'; GREEN='\033[0;32m'; BLUE='\033[0;34m'; NC='\033[0m'
step() { echo -e "${BLUE}$1${NC}"; }
ok()   { echo -e "${GREEN}   $1${NC}"; }
fail() { echo -e "${RED}Error: $1${NC}"; exit 1; }
# git over HTTPS with the gh sign-in above
ghgit() { git -c credential.https://github.com.helper= -c credential.https://github.com.helper='!gh auth git-credential' "$@"; }

VERSION="$1"
PUBLISH="$2"
[ -z "$VERSION" ] && fail "usage: ./release.sh <version> [--publish]"
[ -z "$PUBLISH" ] || [ "$PUBLISH" = "--publish" ] || fail "unknown option $PUBLISH"
TAG="v$VERSION"
DMG="$SCRIPT_DIR/build/Utter-$VERSION.dmg"
cd "$SCRIPT_DIR"

# --- Checks -------------------------------------------------------------
step "1. Checks"
PLIST_VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Utter/Info.plist)
[ "$PLIST_VERSION" = "$VERSION" ] || fail "Info.plist says $PLIST_VERSION, not $VERSION"
git diff --quiet && git diff --cached --quiet || fail "uncommitted changes"
if [ "$PUBLISH" = "--publish" ]; then
    [ "$(git rev-parse --abbrev-ref HEAD)" = "main" ] || fail "release from main"
    ACCOUNT=$(gh api user -q .login 2>/dev/null || true)
    [ "$ACCOUNT" = "$OWNER" ] || fail "GitHub is signed in as '${ACCOUNT:-nobody}', not $OWNER"
    [ -d "$SIGN_DIR" ] || fail "no signing certificate; run scripts/setup-signing.sh"
    gh api "repos/$TAP_REPO" >/dev/null 2>&1 || fail "$TAP_REPO doesn't exist on GitHub yet"
    ghgit fetch -q origin main
    [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || fail "main differs from GitHub"
    REMOTE_TAGS=$(ghgit ls-remote --tags origin) || fail "can't read tags from GitHub"
    ! echo "$REMOTE_TAGS" | grep -q "refs/tags/$TAG$" || fail "tag $TAG already exists on GitHub"
    ok "publishing as $ACCOUNT"
fi
ok "version $VERSION, no uncommitted changes"

# --- Build --------------------------------------------------------------
step "2. Building Release"
xcodebuild -project Utter.xcodeproj -scheme Utter -configuration Release \
    -derivedDataPath "$BUILD_DIR" clean build >/dev/null 2>&1 || fail "build failed (run xcodebuild without >/dev/null to see why)"

if [ -d "$SIGN_DIR" ]; then
    (
        # codesign only finds certificates in keychains on the user's search list. A temporary
        # HOME gives this step its own list, so your real one isn't changed.
        KEYCHAIN="$SIGN_DIR/utter.keychain-db"
        PASSWORD=$(cat "$SIGN_DIR/password")
        HOME=$(mktemp -d); export HOME
        trap 'security lock-keychain "$KEYCHAIN"; rm -rf "$HOME"' EXIT
        mkdir -p "$HOME/Library/Preferences"
        security list-keychains -d user -s "$KEYCHAIN"
        security unlock-keychain -p "$PASSWORD" "$KEYCHAIN"
        find "$APP/Contents/Frameworks" -name '*.dylib' -exec codesign --force --timestamp=none -s "$SIGN_NAME" {} + 2>/dev/null
        codesign --force --timestamp=none --options runtime \
            --entitlements "$SCRIPT_DIR/Utter/Utter.entitlements" -s "$SIGN_NAME" "$APP" 2>/dev/null
    ) || fail "signing failed"
    codesign -dvv "$APP" 2>&1 | grep -q "Authority=$SIGN_NAME" || fail "app isn't signed with $SIGN_NAME"
    ok "signed with $SIGN_NAME"
else
    echo "   No signing certificate, so this copy is for local testing only"
fi

codesign --verify --deep --strict "$APP" || fail "signature check failed"
codesign -d --entitlements - "$APP" 2>/dev/null | grep -q "audio-input" || fail "microphone entitlement missing"
strings "$APP/Contents/MacOS/Utter" | grep -q "UTTER_DOCS_RENDER" && fail "debug render mode found in Release build"
BUILT_VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$APP/Contents/Info.plist")
[ "$BUILT_VERSION" = "$VERSION" ] || fail "built app is $BUILT_VERSION"
ok "built, signature valid, mic entitlement present, no debug code"

# --- Package ------------------------------------------------------------
step "3. Packaging"
rm -f "$DMG"
DMG_DIR=$(mktemp -d); chmod 755 "$DMG_DIR"
trap 'rm -rf "$DMG_DIR"' EXIT
ditto "$APP" "$DMG_DIR/Utter.app"
ln -s /Applications "$DMG_DIR/Applications"
hdiutil create -quiet -volname "Utter" -srcfolder "$DMG_DIR" -format UDZO "$DMG" || fail "couldn't create the dmg"
hdiutil verify -quiet "$DMG" || fail "dmg is damaged"
SHA256=$(shasum -a 256 "$DMG" | cut -d' ' -f1)
ok "$(basename "$DMG") ($(du -h "$DMG" | cut -f1)), sha256 $SHA256"

write_cask() {
    mkdir -p "$1"
    cat > "$1/utter.rb" <<CASK
cask "utter" do
  version "$VERSION"
  sha256 "$SHA256"

  url "https://github.com/$REPO/releases/download/v#{version}/Utter-#{version}.dmg"
  name "Utter"
  desc "Private on-device voice-to-text"
  homepage "https://github.com/$REPO"

  depends_on arch: :arm64
  depends_on macos: :sonoma

  app "Utter.app"

  # Utter isn't notarized by Apple yet. This removes the "downloaded" mark so it opens
  # without the macOS warning. Remove this block once releases are notarized.
  postflight do
    system_command "/usr/bin/xattr",
                   args: ["-dr", "com.apple.quarantine", "#{appdir}/Utter.app"],
                   sudo: false
  end

  zap trash: [
    "~/Library/Application Support/Utter",
    "~/Library/Preferences/io.github.ramnarayanan11.utter.plist",
  ]
end
CASK
}

write_cask "$SCRIPT_DIR/build/casks"
ok "cask written to build/casks for review"

if [ "$PUBLISH" != "--publish" ]; then
    echo ""
    echo "Dry run done. Nothing was published. Test $DMG, review build/casks/utter.rb, then run:"
    echo "  ./release.sh $VERSION --publish"
    exit 0
fi

# --- Publish ------------------------------------------------------------
step "4. Tagging $TAG"
git tag "$TAG"
ghgit push -q origin "$TAG"
ok "pushed tag"

step "5. GitHub release"
gh release create "$TAG" "$DMG" --repo "$REPO" --title "Utter $VERSION" --notes-file "$SCRIPT_DIR/RELEASE_NOTES.md"
ok "https://github.com/$REPO/releases/tag/$TAG"

# Wait until the download URL serves the exact file Homebrew will check
for i in $(seq 1 12); do
    REMOTE_SHA=$(curl -sL "https://github.com/$REPO/releases/download/$TAG/Utter-$VERSION.dmg" | shasum -a 256 | cut -d' ' -f1)
    [ "$REMOTE_SHA" = "$SHA256" ] && break
    sleep 5
done
[ "$REMOTE_SHA" = "$SHA256" ] || fail "download URL doesn't serve the uploaded dmg yet; tap NOT updated"
ok "download verified"

step "6. Homebrew tap"
TAP_DIR="$SCRIPT_DIR/build/tap"
rm -rf "$TAP_DIR"
ghgit clone -q "https://github.com/$TAP_REPO.git" "$TAP_DIR"
write_cask "$TAP_DIR/Casks"
git -C "$TAP_DIR" config user.name "$(git config user.name)"
git -C "$TAP_DIR" config user.email "$(git config user.email)"
git -C "$TAP_DIR" add Casks/utter.rb
git -C "$TAP_DIR" commit -q -m "Utter $VERSION"
ghgit -C "$TAP_DIR" push -q origin HEAD:main || fail "tap commit made but NOT pushed. It's in $TAP_DIR"
ok "tap updated"

echo ""
echo -e "${GREEN}Done. Utter $TAG released.${NC}"
echo "  Install: brew install --cask $(echo "$TAP_REPO" | tr '[:upper:]' '[:lower:]' | sed 's#/homebrew-#/#')/utter"
