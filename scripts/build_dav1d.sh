#!/bin/bash
# build_dav1d.sh — 編譯內建的 AV1 解碼器 dav1d（給「讀 AV1 影片」用）。
#
# 白話說明：
#   AV1 是網站常用的影片格式。M3 以後的 Mac 有 AV1 硬體解碼，M1／M2 沒有，macOS 也沒有提供軟體解碼給 App 用，
#   所以 FrameBooster 內建了開源的 AV1 解碼程式 dav1d（VideoLAN 開發，BSD 授權；原始碼在 third_party/dav1d）。
#
#   dav1d 平常要用 meson、ninja 等額外工具編譯，這台 Mac 只有「命令列開發者工具」，
#   所以這個腳本改成直接用 Mac 內建的 C 編譯器，照 dav1d 官方的檔案清單一個一個編譯：
#     1. 先試「Apple 晶片加速版」（含 dav1d 為 Apple 晶片寫的加速程式碼，比較快）。
#     2. 失敗就改編「一般 C 版本」（比較慢，但一樣能用）。
#     3. 都失敗：不會讓安裝失敗，只是這次的 FrameBooster 不支援 AV1（安裝紀錄會寫原因）。
#
#   編好的結果放在 build/dav1d/；下次安裝時，如果 dav1d 版本和編譯方式都沒變，就直接沿用，不會重編。
#
# 用法：bash scripts/build_dav1d.sh
#   成功時最後一行會是「DAV1D_OK <加速版|一般 C 版本>」，失敗時是「DAV1D_FAILED <原因>」（build.sh 會讀這一行）。

set -u
cd "$(dirname "$0")/.."

SRC="third_party/dav1d"
OUT="build/dav1d"
VERSION="1.5.5"      # 改 third_party/dav1d 的版本時，這裡也要改（見 THIRD_PARTY_NOTICES.md）
CC="xcrun clang"
command -v xcrun >/dev/null 2>&1 || CC="cc"      # 不在 Mac 上（開發者測試用）時改用 cc

fail() { echo "DAV1D_FAILED $1"; exit 0; }

[ -f "${SRC}/sources_c.txt" ] || fail "找不到 dav1d 原始碼（${SRC}）"

ARCH="$(uname -m)"
OS="$(uname -s)"
STAMP="${VERSION} ${OS} ${ARCH}"
if [ -f "${OUT}/libdav1d.a" ] && [ -f "${OUT}/stamp.txt" ] && grep -q "^${STAMP} " "${OUT}/stamp.txt"; then
    echo "（dav1d ${VERSION} 已經編譯過，沿用）"
    echo "DAV1D_OK $(cut -d' ' -f4- "${OUT}/stamp.txt")"
    exit 0
fi

JOBS="$(sysctl -n hw.ncpu 2>/dev/null || nproc 2>/dev/null || echo 4)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/dav1d.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

# 用編譯器試編一小段程式，看它支不支援某個功能（和 dav1d 官方的 meson 做的檢查一樣）
probe() {   # probe "C 程式碼"
    printf '%s\n' "$1" > "${TMP}/probe.c"
    $CC -c "${TMP}/probe.c" -o "${TMP}/probe.o" >/dev/null 2>&1
}

# 產生 config.h（dav1d 編譯時需要的設定檔）。$1＝1 表示要用 Apple 晶片加速程式碼
write_config() {
    local asm="$1" gen="${TMP}/gen"
    mkdir -p "$gen"
    {
        echo "/* 由 scripts/build_dav1d.sh 自動產生（取代 dav1d 官方用 meson 產生的設定檔） */"
        echo "#define CONFIG_8BPC 1"
        echo "#define CONFIG_16BPC 1"
        echo "#define HAVE_ASM ${asm}"
        echo "#define CONFIG_ASM_DEBUG 0"
        echo "#define TRIM_DSP_FUNCTIONS 1"
        echo "#define CONFIG_LOG 1"
        echo "#define HAVE_CLOCK_GETTIME 1"
        echo "#define HAVE_SIGACTION 1"
        echo "#define HAVE_POSIX_MEMALIGN 1"
        echo "#define HAVE_MEMALIGN 0"
        echo "#define HAVE_ALIGNED_ALLOC 0"
        echo "#define HAVE_DLSYM 1"
        echo "#define HAVE_SYS_TYPES_H 1"
        echo "#define HAVE_UNISTD_H 1"
        echo "#define HAVE_IO_H 0"
        echo "#define HAVE_PTHREAD_NP_H 0"
        echo "#define HAVE_GETAUXVAL 0"
        echo "#define HAVE_ELF_AUX_INFO 0"
        echo "#define HAVE_PTHREAD_GETAFFINITY_NP 0"
        echo "#define HAVE_PTHREAD_SETAFFINITY_NP 0"
        if [ "$OS" = "Darwin" ]; then echo "#define HAVE_PTHREAD_SETNAME_NP 1"; else echo "#define HAVE_PTHREAD_SETNAME_NP 0"; fi
        echo "#define HAVE_PTHREAD_SET_NAME_NP 0"
        echo "#define HAVE_C11_GENERIC 1"
        echo "#define ENDIANNESS_BIG 0"
        if [ "$ARCH" = "arm64" ] || [ "$ARCH" = "aarch64" ]; then
            echo "#define ARCH_AARCH64 1"; echo "#define ARCH_X86 0"; echo "#define ARCH_X86_64 0"
        else
            # 其他晶片（只有開發者在別的電腦上測試時會用到）：當成「沒有特定晶片」，只編一般 C 版本
            echo "#define ARCH_AARCH64 0"; echo "#define ARCH_X86 0"; echo "#define ARCH_X86_64 0"
        fi
        echo "#define ARCH_ARM 0"
        echo "#define ARCH_X86_32 0"
        echo "#define ARCH_PPC64LE 0"
        echo "#define ARCH_RISCV 0"
        echo "#define ARCH_RV32 0"
        echo "#define ARCH_RV64 0"
        echo "#define ARCH_LOONGARCH 0"
        echo "#define ARCH_LOONGARCH32 0"
        echo "#define ARCH_LOONGARCH64 0"
        echo "#define STACK_ALIGNMENT 16"
        [ "$OS" = "Darwin" ] && echo "#define PREFIX 1"     # macOS 的函式名稱前面要加底線
        if [ "$asm" = "1" ]; then
            # 組合語言相關：和 meson 一樣，實際試編看看組譯器支援哪些寫法
            if probe '__asm__ (".func meson_test\n.endfunc\n");'; then echo "#define HAVE_AS_FUNC 1"; else echo "#define HAVE_AS_FUNC 0"; fi
            probe '#if !(defined(__PIC__) || defined(__pic__))
#error "no pic"
#endif' && echo "#define PIC 3"
            local level="" archstr=""
            if probe '__asm__ (".arch armv8-a\n");'; then
                level="armv8-a"
                for a in armv8.2-a armv8.4-a armv8.6-a; do
                    probe "__asm__ (\".arch ${a}\\n\");" && level="$a"
                done
                probe "__asm__ (\".arch ${level}+crc\\n\");" && level="${level}+crc"
                echo "#define HAVE_AS_ARCH_DIRECTIVE 1"
                echo "#define AS_ARCH_LEVEL ${level}"
                archstr="\".arch ${level}\\n\""
            else
                echo "#define HAVE_AS_ARCH_DIRECTIVE 0"
            fi
            # 各種加速指令：dotprod、i8mm、sve、sve2（Apple 晶片支援前兩種；執行時 dav1d 會再檢查這台 Mac 有沒有）
            for pair in "dotprod|udot v0.4s, v0.16b, v0.16b" "i8mm|usdot v0.4s, v0.16b, v0.16b" \
                        "sve|whilelt p0.s, x0, x1" "sve2|sqrdmulh z0.s, z0.s, z0.s"; do
                local name="${pair%%|*}" instr="${pair#*|}" upper ext=0 ok=0 code
                upper="$(echo "$name" | tr '[:lower:]' '[:upper:]')"
                if probe "__asm__ (${archstr}\".arch_extension ${name}\\n\");"; then ext=1; fi
                code="__asm__ (${archstr}"
                [ "$ext" = "1" ] && code="${code}\".arch_extension ${name}\\n\""
                code="${code}\"${instr}\\n\");"
                probe "$code" && ok=1
                echo "#define HAVE_AS_ARCHEXT_${upper}_DIRECTIVE ${ext}"
                echo "#define HAVE_${upper} ${ok}"
            done
        else
            echo "#define HAVE_AS_FUNC 0"
            echo "#define HAVE_AS_ARCH_DIRECTIVE 0"
            for upper in DOTPROD I8MM SVE SVE2; do
                echo "#define HAVE_AS_ARCHEXT_${upper}_DIRECTIVE 0"
                echo "#define HAVE_${upper} 0"
            done
        fi
    } > "${gen}/config.h"
    echo "#define DAV1D_VERSION \"${VERSION}\"" > "${gen}/vcs_version.h"
}

# 編譯全部檔案、打包成 libdav1d.a。$1＝1 表示要用 Apple 晶片加速程式碼
build() {
    local asm="$1" obj="${TMP}/obj" gen="${TMP}/gen"
    rm -rf "$obj" "$gen"; mkdir -p "$obj"
    write_config "$asm"
    local cflags="-O2 -std=c99 -fvisibility=hidden -fomit-frame-pointer -ffast-math -w"
    [ "$OS" = "Darwin" ] && cflags="${cflags} -arch arm64 -mmacosx-version-min=15.4 -fno-align-functions"
    [ "$OS" = "Linux" ] && cflags="${cflags} -D_GNU_SOURCE"
    local inc="-I ${gen} -I ${SRC} -I ${SRC}/include -I ${SRC}/include/dav1d"

    # 把每個檔案要怎麼編寫成一行一行的指令，再用 xargs 同時跑好幾個（用滿 CPU，比較快）
    local list="${TMP}/commands.txt"; : > "$list"
    local f
    for f in $(cat "${SRC}/sources_c.txt"); do
        echo "$CC $cflags $inc -c ${SRC}/src/${f} -o ${obj}/$(echo "$f" | tr '/' '_' | sed 's/\.c$//').o" >> "$list"
    done
    for b in 8 16; do
        for f in $(cat "${SRC}/sources_tmpl.txt"); do
            echo "$CC $cflags $inc -DBITDEPTH=${b} -c ${SRC}/src/${f} -o ${obj}/$(basename "$f" .c)_${b}.o" >> "$list"
        done
    done
    if [ "$asm" = "1" ]; then
        for f in $(cat "${SRC}/sources_arm64_c.txt"); do
            echo "$CC $cflags $inc -c ${SRC}/src/${f} -o ${obj}/$(echo "$f" | tr '/' '_' | sed 's/\.c$//').o" >> "$list"
        done
        for f in $(cat "${SRC}/sources_arm64.txt"); do
            echo "$CC $cflags $inc -c ${SRC}/src/${f} -o ${obj}/$(echo "$f" | tr '/' '_' | sed 's/\.S$//')_S.o" >> "$list"
        done
    fi
    if ! tr '\n' '\0' < "$list" | xargs -0 -P "$JOBS" -n 1 sh -c '$0 2>>"'"${TMP}"'/errors.txt" || exit 255'; then
        return 1
    fi
    rm -f "${TMP}/libdav1d.a"
    ar rcs "${TMP}/libdav1d.a" "$obj"/*.o 2>>"${TMP}/errors.txt" || return 1
    mkdir -p "$OUT"
    cp "${TMP}/libdav1d.a" "${OUT}/libdav1d.a"
    cp "${gen}/config.h" "${OUT}/config.h"
    return 0
}

echo "▶ 編譯內建的 AV1 解碼器 dav1d ${VERSION}（第一次比較久，之後會沿用）..."
start=$(date +%s)
MODE=""
if [ "$ARCH" = "arm64" ] || [ "$ARCH" = "aarch64" ]; then
    if build 1; then MODE="加速版"; else
        echo "  （Apple 晶片加速版編譯失敗，改編一般 C 版本）"
        head -5 "${TMP}/errors.txt" 2>/dev/null | sed 's/^/    /'
        rm -f "${TMP}/errors.txt"
    fi
fi
if [ -z "$MODE" ]; then
    if build 0; then MODE="一般 C 版本"; else
        echo "  dav1d 編譯失敗，錯誤訊息（前幾行）："
        head -10 "${TMP}/errors.txt" 2>/dev/null | sed 's/^/    /'
        fail "編譯錯誤"
    fi
fi
echo "${STAMP} ${MODE}" > "${OUT}/stamp.txt"
echo "  完成（${MODE}，花了 $(( $(date +%s) - start )) 秒）"
echo "DAV1D_OK ${MODE}"
