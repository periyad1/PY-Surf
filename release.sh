#!/usr/bin/env bash
# Rilis PY-Surf ke GitHub (alurnya sama dengan PY-Sys).
#   ./release.sh --simpan "catatan"   → catat di CATATAN-RILIS.md ("Belum dirilis"), commit & push kode saja
#   ./release.sh ["catatan tambahan"] → build universal + DMG → commit & push → GitHub Release
#                                       berisi semua catatan "Belum dirilis"
#   ./release.sh --timpa              → TIMPA rilis versi yang sama (tanpa menaikkan versi):
#                                       build ulang DMG, commit & push, tag dipindah ke commit terbaru,
#                                       DMG di GitHub Release diganti, catatan rilis diperbarui
# Pengguna PY-Surf (0.2.0+) akan melihat banner "PY-Surf <versi> tersedia" paling lambat dalam sehari.
#
# Sebelum rilis baru: naikkan versi di Support/Info.plist
#   /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString 0.3.0" -c "Set :CFBundleVersion 3" Support/Info.plist
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="PY-Surf"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Support/Info.plist)"
LOG="CATATAN-RILIS.md"
[[ -f "$LOG" ]] || printf '# Catatan Rilis PY-Surf\n\n## Belum dirilis\n\n' > "$LOG"
grep -q '^## Belum dirilis' "$LOG" || { echo "✖ $LOG tidak punya judul \"## Belum dirilis\"."; exit 1; }

pending() { awk '/^## Belum dirilis/{f=1;next} /^## /{f=0} f && /^- /' "$LOG"; }
# Sisipkan teks tepat di bawah judul "## Belum dirilis" (awk bawaan macOS).
under_pending() {
    awk -v txt="$1" 'skip && /^$/ {skip=0; next} {skip=0; print} /^## Belum dirilis/{print ""; n=split(txt, a, "\n"); for (i=1;i<=n;i++) print a[i]; skip=1}' "$LOG" > "$LOG.tmp"
    mv "$LOG.tmp" "$LOG"
}

# ---- Mode simpan: kode masuk GitHub (dicek Actions), pengguna belum diberi notifikasi ----
if [[ "${1:-}" == "--simpan" ]]; then
    MSG="${2:-}"
    [[ -n "$MSG" ]] || { echo "✖ Tulis catatannya: ./release.sh --simpan \"Perbaiki ...\""; exit 1; }
    under_pending "- ${MSG}"
    git add -A
    git commit -qm "$MSG" || echo "  (tidak ada perubahan kode untuk di-commit)"
    git push -q
    echo "✔ Disimpan ke GitHub (belum dirilis). Catatan yang menunggu rilis:"
    pending
    echo "  Rilis semuanya nanti dengan: ./release.sh"
    exit 0
fi

# Catatan satu versi: baris "- …" di bawah judul "## <versi>".
version_notes() { awk -v v="## $1" 'index($0, v)==1{f=1;next} /^## /{f=0} f' "$LOG" | sed -e '/./,$!d'; }

# ---- Mode timpa: ganti rilis versi yang sama ----
if [[ "${1:-}" == "--timpa" ]]; then
    TAG="v$VERSION"
    DMG="build/${APP_NAME}-${VERSION}.dmg"
    command -v gh >/dev/null || { echo "✖ GitHub CLI belum terpasang: brew install gh"; exit 1; }
    gh auth status >/dev/null 2>&1 || { echo "✖ Belum login GitHub: gh auth login"; exit 1; }
    gh release view "$TAG" >/dev/null 2>&1 || { echo "✖ Rilis ${TAG} belum ada. Pakai ./release.sh biasa."; exit 1; }

    # Catatan "Belum dirilis" (jika ada) dipindah ke bagian versi ini.
    PEND="$(pending)"
    if [[ -n "$PEND" ]]; then
        awk -v v="## $VERSION" -v add="$PEND" '
            /^## Belum dirilis/ {print; print ""; skip=1; next}
            skip && /^- / {next}
            skip && /^$/ {next}
            {skip=0}
            index($0, v)==1 {print; inv=1; next}
            inv && /^## / {print add; print ""; inv=0}
            {print}
            END {if (inv) print add}' "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
    fi

    echo "▶ Build ulang ${APP_NAME} ${VERSION}…"
    ./build.sh --dmg
    [[ -f "$DMG" ]] || { echo "✖ ${DMG} tidak ditemukan"; exit 1; }
    SIG="$(codesign -dvv "build/${APP_NAME}.app" 2>&1 || true)"
    if [[ "${SIG}" != *"Authority=PY-Sys Local"* ]]; then
        echo "✖ build/${APP_NAME}.app tidak ditandatangani sertifikat \"PY-Sys Local\"."; exit 1
    fi

    git add -A
    git commit -qm "${APP_NAME} $VERSION (diperbarui)" || echo "  (tidak ada perubahan kode untuk di-commit)"
    git push -q
    echo "▶ Memindahkan tag ${TAG} ke commit terbaru…"
    git tag -f "$TAG" >/dev/null
    git push -q -f origin "refs/tags/$TAG"

    SHA="$(shasum -a 256 "$DMG" | awk '{print $1}')"
    NOTES="$(version_notes "$VERSION")"
    FULL_NOTES="${NOTES}

---
**Cara pasang:** buka DMG, seret PY-Surf ke Applications. Cara membuka pertama kali (macOS 14 dan 15+): lihat [Panduan bagian 3.2](https://github.com/periyad1/PY-Surf/blob/main/PANDUAN.md#32-membuka-pertama-kali-penting).

**SHA-256** \`${APP_NAME}-${VERSION}.dmg\`: \`${SHA}\`
Cek keaslian setelah mengunduh: \`shasum -a 256 ~/Downloads/${APP_NAME}-${VERSION}.dmg\` (hasilnya harus sama persis)."
    echo "▶ Mengganti DMG dan catatan di GitHub Release ${TAG}…"
    gh release upload "$TAG" "$DMG" --clobber
    gh release edit "$TAG" --notes "$FULL_NOTES"
    REPO="$(gh repo view --json nameWithOwner -q .nameWithOwner)"
    echo "✔ Rilis ${TAG} ditimpa: https://github.com/${REPO}/releases/tag/$TAG"
    echo "  Catatan: pengguna yang sudah memasang ${VERSION} tidak mendapat notifikasi pembaruan (versinya sama)."
    exit 0
fi

PEND="$(pending)"
NOTES="${PEND}"
if [[ -n "${1:-}" ]]; then NOTES="${NOTES:+${NOTES}
}- ${1}"; fi
[[ -n "$NOTES" ]] || NOTES="${APP_NAME} ${VERSION}"
TAG="v$VERSION"
DMG="build/${APP_NAME}-${VERSION}.dmg"

command -v gh >/dev/null || { echo "✖ GitHub CLI belum terpasang: brew install gh"; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "✖ Belum login GitHub: gh auth login"; exit 1; }
# File .github/workflows hanya bisa di-push bila token gh punya izin "workflow".
if [[ -d .github/workflows ]]; then
    SCOPES="$(gh auth status 2>&1 || true)"
    if [[ "${SCOPES}" != *workflow* ]]; then
        echo "→ Menambah izin 'workflow' ke login GitHub (sekali saja, browser akan terbuka)…"
        gh auth refresh -h github.com -s workflow
    fi
fi

if gh release view "$TAG" >/dev/null 2>&1; then
    echo "✖ Rilis ${TAG} sudah ada di GitHub. Naikkan versi di Support/Info.plist dulu."
    exit 1
fi

echo "▶ Build ${APP_NAME} ${VERSION}…"
./build.sh --dmg
[[ -f "$DMG" ]] || { echo "✖ ${DMG} tidak ditemukan"; exit 1; }

# Rilis wajib bertanda tangan "PY-Sys Local" (sertifikat keluarga aplikasi PY),
# supaya setiap versi dikenali macOS sebagai aplikasi yang sama.
SIG="$(codesign -dvv "build/${APP_NAME}.app" 2>&1 || true)"
if [[ "${SIG}" != *"Authority=PY-Sys Local"* ]]; then
    echo "✖ build/${APP_NAME}.app tidak ditandatangani sertifikat \"PY-Sys Local\"."
    echo "  Jalankan ./make-cert.sh di repo PY-Sys (atau impor cadangan sertifikat), lalu ulangi ./release.sh."
    exit 1
fi

# Catatan "Belum dirilis" menjadi bagian versi ini.
if [[ -n "${1:-}" ]]; then
    under_pending "- ${1}"
fi
under_pending "## ${VERSION} — $(date +%Y-%m-%d)\n"

git add -A
git commit -qm "${APP_NAME} $VERSION" || echo "  (tidak ada perubahan kode untuk di-commit)"
git push -q

echo "▶ Membuat GitHub Release ${TAG}…"
SHA="$(shasum -a 256 "$DMG" | awk '{print $1}')"
FULL_NOTES="${NOTES}

---
**Cara pasang:** buka DMG, seret PY-Surf ke Applications. Cara membuka pertama kali (macOS 14 dan 15+): lihat [Panduan bagian 3.2](https://github.com/periyad1/PY-Surf/blob/main/PANDUAN.md#32-membuka-pertama-kali-penting).

**SHA-256** \`${APP_NAME}-${VERSION}.dmg\`: \`${SHA}\`
Cek keaslian setelah mengunduh: \`shasum -a 256 ~/Downloads/${APP_NAME}-${VERSION}.dmg\` (hasilnya harus sama persis)."
gh release create "$TAG" "$DMG" --title "${APP_NAME} $VERSION" --notes "$FULL_NOTES"

REPO="$(gh repo view --json nameWithOwner -q .nameWithOwner)"
echo "✔ Rilis selesai: https://github.com/${REPO}/releases/tag/$TAG"
