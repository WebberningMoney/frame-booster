# 這個資料夾：dav1d 1.5.5（FrameBooster 內建的 AV1 解碼器）

> 這是 VideoLAN 的開源 AV1 解碼器 dav1d 的原始碼，**不是** FrameBooster 自己寫的程式。授權是 BSD 2-Clause（見 `COPYING`、專案根目錄的 `THIRD_PARTY_NOTICES.md`）。

## 來源

- 官方：<https://code.videolan.org/videolan/dav1d>（GitHub 鏡像：<https://github.com/videolan/dav1d>）
- 版本：git tag `1.5.5`，commit `6c7bee685677fd997a431302be4fea8ea4017606`

## 放了哪些、拿掉哪些

- **保留**：`COPYING`、`README.md`、`include/dav1d`、`include/common`、`src/*.c`、`src/*.h`，以及 Apple 晶片用的加速程式碼 `src/arm/*`、`src/arm/64/*`。
- **拿掉**（FrameBooster 用不到，讓專案小一點）：x86、32-bit ARM、PowerPC、RISC-V、LoongArch 的加速程式碼，測試、範例、工具、文件、meson 編譯設定、`src/arm/64/asm_debug.c`。
- **程式碼本身沒有任何修改。**
- `sources_*.txt` 是 FrameBooster 加的檔案清單，從 dav1d 官方的 `src/meson.build` 照抄出來，給 `scripts/build_dav1d.sh` 使用：
  - `sources_c.txt`：一般 C 檔
  - `sources_tmpl.txt`：要分別編 8-bit、16-bit 兩次的檔案
  - `sources_arm64.txt`：Apple 晶片的組合語言
  - `sources_arm64_c.txt`：Apple 晶片專用的 C 檔

## 怎麼編譯

不用 meson、ninja，由 `scripts/build_dav1d.sh` 直接用 Mac 內建的 C 編譯器編譯（安裝時自動執行）：

1. 先試 Apple 晶片加速版。
2. 失敗就改編一般 C 版本。
3. 都失敗就不支援 AV1，但不影響安裝。

## 更新到新版 dav1d 時

1. 從官方下載新版的 tag，照上面的規則複製檔案。
2. 從新版的 `src/meson.build` 重新整理 `sources_*.txt`。
3. 如果新版的 `meson.build` 多了新的設定項目，`scripts/build_dav1d.sh` 產生 config.h 的地方也要跟著加。
4. 同步修改這幾個地方的版本號：`scripts/build_dav1d.sh` 的 `VERSION`、這份文件、`THIRD_PARTY_NOTICES.md`。
5. 雙擊 `安裝.command`，確認安裝紀錄裡的「AV1 支援：內建 dav1d（加速版）」和自我測試的 AV1 那一行。
