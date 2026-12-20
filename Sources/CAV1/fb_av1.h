// fb_av1.h — FrameBooster 和內建 AV1 解碼器 dav1d 之間的「轉接頭」（C 語言）。
//
// 白話說明：
//   dav1d 是 C 語言寫的，直接從 Swift 呼叫它的介面比較繁瑣、也容易出錯，
//   所以用這幾個簡單的函式包起來：開啟解碼器 → 一筆一筆送進 AV1 資料 → 一張一張取出解好的畫面
//   → 把畫面複製成 Apple 的影片框架用的格式（NV12／P010：亮度一層、顏色兩兩交錯一層）。
//   Swift 那邊（Sources/AV1.swift）只需要呼叫這些函式。
//
//   這個檔案是 FrameBooster 自己寫的（MIT 授權）；dav1d 本身在 third_party/dav1d（BSD 授權）。

#ifndef FB_AV1_H
#define FB_AV1_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/// 解碼器（內容不公開，只能透過下面的函式使用）
typedef struct FBAV1Decoder FBAV1Decoder;

/// 一張解好的畫面。plane 指標在下一次呼叫 fb_av1_next 或 fb_av1_close 之前有效。
typedef struct FBAV1Frame {
    int width, height;
    int bitDepth;            ///< 8、10 或 12
    int layout;              ///< 0＝黑白、1＝4:2:0、2＝4:2:2、3＝4:4:4
    const void *planes[3];   ///< Y、U、V（8-bit 時每個點 1 byte，其他 2 bytes）
    ptrdiff_t strides[2];    ///< Y 一列幾 bytes、U/V 一列幾 bytes
    int primaries;           ///< 色域代號（AV1 規格：1＝BT.709、9＝BT.2020…）
    int transfer;            ///< 亮度曲線代號（1＝BT.709、16＝PQ、18＝HLG…）
    int matrix;              ///< 顏色轉換矩陣代號（1＝BT.709、6＝BT.601、9＝BT.2020…）
    int fullRange;           ///< 1＝完整亮度範圍（0～255），0＝影片範圍（16～235）
    int64_t timestamp;       ///< 送進資料時給的時間（原封不動傳回來）
} FBAV1Frame;

/// 開啟解碼器。threads＝0 代表用全部 CPU 核心。失敗回傳 NULL。
FBAV1Decoder *fb_av1_open(int threads);

/// 送進一筆 AV1 資料（MP4 裡的一個 sample；或 av1C 裡的序列標頭）。資料會被複製，呼叫後可以釋放。
/// 回傳 0 成功；負數＝錯誤（例如上一筆還沒處理完就送下一筆）。
int fb_av1_push(FBAV1Decoder *d, const uint8_t *data, size_t size, int64_t timestamp);

/// 取下一張解好的畫面。
/// 回傳 1＝拿到畫面（填在 out）；0＝需要再送資料（如果已經沒有資料可送，代表全部解完了）；負數＝解碼錯誤。
int fb_av1_next(FBAV1Decoder *d, FBAV1Frame *out);

/// 把畫面複製到 NV12（8-bit）或 P010（10-bit，數值放在 16-bit 的高 10 位）格式的兩層記憶體。
/// tenBitOut＝1 時寫 P010。4:2:2／4:4:4 會縮成 4:2:0；黑白畫面的顏色層填中間值。
/// outWidth／outHeight 是目的地的大小（通常和畫面相同；不同時只複製重疊的部分）。
void fb_av1_copy_to_biplanar(const FBAV1Frame *f, int tenBitOut,
                             void *dstY, ptrdiff_t dstYStride,
                             void *dstUV, ptrdiff_t dstUVStride,
                             int outWidth, int outHeight);

/// 關閉解碼器、釋放記憶體。
void fb_av1_close(FBAV1Decoder *d);

/// dav1d 的版本，例如 "1.5.5"
const char *fb_av1_version(void);

#ifdef __cplusplus
}
#endif

#endif
