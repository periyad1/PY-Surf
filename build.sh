#!/usr/bin/env bash
# Build PY-Surf.app — tanpa Xcode, cukup macOS Command Line Tools (xcode-select --install)
#   ./build.sh            → build saja
#   ./build.sh --install  → build + pasang di /Applications + jalankan
#   ./build.sh --dmg      → build + buat installer build/PY-Surf-<versi>.dmg
#   ./build.sh --all      → keduanya
#   Tambahkan --arm64-only untuk build cepat khusus Apple Silicon.
#
# Penandatanganan (otomatis dipilih, urut):
#   1. DEV_ID (akun Apple Developer) → bisa di-notarize, terbuka tanpa peringatan di Mac mana pun
#        export DEV_ID="Developer ID Application: Nama Anda (TEAMID)"
#        export NOTARY_PROFILE="nama-profil-notarytool"
#   2. Sertifikat lokal "PY-Sys Local" (dibuat oleh ./make-cert.sh di repo PY-Sys) — dipakai bersama
#   3. Ad-hoc
set -euo pipefail
cd "$(dirname "$0")"

EXE="PYSurf"
APP_NAME="PY-Surf"
BUNDLE_ID="id.pysurf.app"
ENTITLEMENTS="Support/PYSurf.entitlements"

MODE=""
ARCHS=(arm64 x86_64)
for arg in "$@"; do
    case "$arg" in
        --arm64-only) ARCHS=(arm64) ;;
        --install|--dmg|--all) MODE="$arg" ;;
    esac
done

# Universal: compile untuk Apple Silicon (arm64) dan Intel (x86_64), lalu gabungkan dengan lipo.
BINS=()
mkdir -p build
for A in "${ARCHS[@]}"; do
    echo "▶ Compile (release, $A)…"
    swift build -c release --arch "$A"
    # Salin segera: SwiftPM memakai folder output yang sama untuk semua arsitektur.
    cp "$(swift build -c release --arch "$A" --show-bin-path)/$EXE" "build/$EXE-$A"
    BINS+=("build/$EXE-$A")
done
if [[ ${#BINS[@]} -gt 1 ]]; then
    echo "▶ Menggabungkan menjadi Universal binary…"
    lipo -create "${BINS[@]}" -output "build/$EXE-universal"
    lipo -info "build/$EXE-universal"
else
    cp "${BINS[0]}" "build/$EXE-universal"
fi

APP="build/$APP_NAME.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "build/$EXE-universal" "$APP/Contents/MacOS/$EXE"
cp Support/Info.plist "$APP/Contents/Info.plist"
cp Support/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp Support/donasi-qr.png "$APP/Contents/Resources/donasi-qr.png"
cp Support/Readability.js "$APP/Contents/Resources/Readability.js"

# Entitlements (sandbox + jaringan) selalu dipasang, apa pun sertifikatnya.
if [[ -n "${DEV_ID:-}" ]]; then
    echo "▶ Codesign dengan Developer ID (hardened runtime)…"
    codesign --force --options runtime --timestamp --entitlements "$ENTITLEMENTS" \
        --identifier "$BUNDLE_ID" --sign "$DEV_ID" "$APP"
elif security find-identity -v -p codesigning 2>/dev/null | grep '"PY-Sys Local"' >/dev/null; then
    echo "▶ Codesign dengan sertifikat lokal \"PY-Sys Local\"…"
    codesign --force --entitlements "$ENTITLEMENTS" \
        --identifier "$BUNDLE_ID" --sign "PY-Sys Local" "$APP"
else
    echo "▶ Ad-hoc codesign… (sertifikat \"PY-Sys Local\" tidak ditemukan)"
    codesign --force --entitlements "$ENTITLEMENTS" \
        --identifier "$BUNDLE_ID" --sign - "$APP"
fi
echo "✔ Jadi: $APP"

VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Support/Info.plist 2>/dev/null || echo 0.1.0)"

do_install() {
    pkill -x "$EXE" 2>/dev/null && sleep 1 || true
    rm -rf "/Applications/$APP_NAME.app"
    cp -R "$APP" /Applications/
    open "/Applications/$APP_NAME.app"
    echo "✔ Terpasang di /Applications/$APP_NAME.app dan sudah dijalankan."
}

do_dmg() {
    echo "▶ Membuat installer DMG…"
    DMG="build/$APP_NAME-$VERSION.dmg"
    STAGE="build/dmg"
    rm -rf "$STAGE" "$DMG"
    mkdir -p "$STAGE"
    cp -R "$APP" "$STAGE/"
    ln -s /Applications "$STAGE/Applications"
    hdiutil create -volname "$APP_NAME $VERSION" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null 2>&1
    rm -rf "$STAGE"
    if [[ -n "${DEV_ID:-}" && -n "${NOTARY_PROFILE:-}" ]]; then
        echo "▶ Notarize (beberapa menit)…"
        codesign --sign "$DEV_ID" --timestamp "$DMG"
        xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
        xcrun stapler staple "$DMG"
    fi
    echo "✔ Installer siap: $(pwd)/$DMG"
    open build
}

case "$MODE" in
--install) do_install ;;
--dmg) do_dmg ;;
--all) do_install; do_dmg ;;
esac
