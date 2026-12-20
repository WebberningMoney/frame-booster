#!/bin/bash
# build.sh — 把原始碼編譯成兩個程式，放在 build/ 資料夾：
#   build/frame-booster        命令列版本
#   build/FrameBooster.app     視窗版本（拖放影片用）
#
# 另外會先編譯內建的 AV1 解碼器 dav1d（scripts/build_dav1d.sh）。
# dav1d 或 AV1 相關的部分編譯失敗時，會自動改成「不含 AV1 支援」再編一次，安裝照常完成。
#
# 一般使用者不用直接執行它：雙擊「安裝.command」時會自動呼叫。
# 需要 Apple 的「命令列開發者工具」（裡面有 Swift 編譯器），沒有的話會提示安裝。

set -e
cd "$(dirname "$0")/.."

if ! xcrun --find swiftc >/dev/null 2>&1; then
    echo "❌ 找不到 Swift 編譯器（Apple 的「命令列開發者工具」還沒裝）。"
    echo "   即將跳出安裝視窗，請按「安裝」；裝好（約 5～10 分鐘）後再執行一次安裝。"
    xcode-select --install 2>/dev/null || true
    exit 1
fi

echo "Swift：$(xcrun swiftc --version 2>&1 | head -1)"
echo "SDK：macOS $(xcrun --sdk macosx --show-sdk-version)"

mkdir -p build
FLAGS=(-O -swift-version 5 -target arm64-apple-macos15.4 -sdk "$(xcrun --sdk macosx --show-sdk-path)")

CORE=(Sources/Converter.swift Sources/Motion.swift Sources/AV1.swift)

# ---- AV1 支援：編譯內建的 dav1d 和轉接頭（失敗也照常安裝，只是不支援 AV1） ----
AV1_ARGS=()
DAV1D_LOG="$(bash scripts/build_dav1d.sh 2>&1)" || true
echo "$DAV1D_LOG" | grep -v "^DAV1D_" || true
DAV1D_RESULT="$(echo "$DAV1D_LOG" | grep "^DAV1D_" | tail -1)"
if [[ "$DAV1D_RESULT" == DAV1D_OK* ]]; then
    if xcrun clang -O2 -arch arm64 -mmacosx-version-min=15.4 -I third_party/dav1d/include \
            -c Sources/CAV1/fb_av1.c -o build/dav1d/fb_av1.o 2>build/dav1d/glue_errors.txt; then
        AV1_ARGS=(-D FRAMEBOOSTER_AV1 -I Sources/CAV1 build/dav1d/fb_av1.o -L build/dav1d -ldav1d)
        AV1_TEXT="內建 dav1d（${DAV1D_RESULT#DAV1D_OK }）"
    else
        AV1_TEXT="沒有內建（AV1 轉接頭編譯失敗）"
        head -5 build/dav1d/glue_errors.txt | sed 's/^/    /'
    fi
else
    AV1_TEXT="沒有內建（dav1d ${DAV1D_RESULT#DAV1D_FAILED }）"
fi

echo "▶ 編譯命令列版本 ..."
if [ ${#AV1_ARGS[@]} -gt 0 ]; then
    if ! xcrun swiftc "${FLAGS[@]}" "${AV1_ARGS[@]}" "${CORE[@]}" Sources/CLI/main.swift -o build/frame-booster 2>build/av1_swift_errors.txt; then
        echo "  ⚠️ 加上 AV1 支援編譯失敗，改成不含 AV1 支援再編一次。錯誤訊息（前幾行）："
        grep -m 8 "error" build/av1_swift_errors.txt | sed 's/^/    /'
        AV1_ARGS=()
        AV1_TEXT="沒有內建（AV1 相關程式編譯失敗）"
    fi
fi
if [ ${#AV1_ARGS[@]} -eq 0 ]; then
    xcrun swiftc "${FLAGS[@]}" "${CORE[@]}" Sources/CLI/main.swift -o build/frame-booster
fi
echo "AV1 支援：${AV1_TEXT}"

echo "▶ 編譯視窗版本 ..."
# App 先在系統暫存資料夾組裝、簽章，再搬回 build/。
# 原因：專案放在「桌面」或「文件」且開了 iCloud 同步時，檔案會被加上 Finder 的附加資訊（擴充屬性），
# codesign 會拒絕簽章（錯誤訊息：resource fork, Finder information, or similar detritus not allowed）。
STAGE="$(mktemp -d "${TMPDIR:-/tmp}/framebooster-build.XXXXXX")"
APP_STAGE="$STAGE/FrameBooster.app"
mkdir -p "$APP_STAGE/Contents/MacOS" "$APP_STAGE/Contents/Resources"
cp Resources/Info.plist "$APP_STAGE/Contents/Info.plist"
xcrun swiftc "${FLAGS[@]}" ${AV1_ARGS[@]+"${AV1_ARGS[@]}"} -parse-as-library "${CORE[@]}" Sources/App/*.swift \
    -o "$APP_STAGE/Contents/MacOS/FrameBooster"

# 圖示：把 assets/AppIcon.iconset 裡的圖片組成 macOS 用的 .icns。失敗也不影響使用。
iconutil -c icns assets/AppIcon.iconset -o "$APP_STAGE/Contents/Resources/AppIcon.icns" 2>/dev/null \
    || echo "（圖示建立失敗，App 會使用預設圖示）"

# 簽章：用「本機簽章」（ad-hoc），讓 macOS 願意執行在這台電腦上自己編譯的程式。
# 「replacing existing signature」是正常訊息（編譯器已先簽過一次），不顯示；真的失敗才顯示錯誤。
sign() {
    xattr -cr "$1" 2>/dev/null || true
    local err
    if ! err=$(codesign --force --sign - "$1" 2>&1); then
        echo "$err" | grep -v "replacing existing signature"
        return 1
    fi
}
sign build/frame-booster
sign "$APP_STAGE"

APP="build/FrameBooster.app"
rm -rf "$APP"
ditto --norsrc --noextattr "$APP_STAGE" "$APP"
rm -rf "$STAGE"

echo "✅ 編譯完成"
