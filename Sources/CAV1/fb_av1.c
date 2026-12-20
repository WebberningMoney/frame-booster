// fb_av1.c — FrameBooster 和 dav1d 之間的轉接頭（說明見 fb_av1.h）。

#include "fb_av1.h"

#include <errno.h>
#include <stdlib.h>
#include <string.h>

#include "dav1d/dav1d.h"

struct FBAV1Decoder {
    Dav1dContext *ctx;
    Dav1dData pending;   // 送進去、但解碼器還沒收完的資料
    Dav1dPicture pic;    // 目前交給呼叫者的畫面（下次取畫面前釋放）
    int holding;
};

FBAV1Decoder *fb_av1_open(int threads) {
    FBAV1Decoder *d = calloc(1, sizeof(*d));
    if (!d) return NULL;
    Dav1dSettings s;
    dav1d_default_settings(&s);
    s.n_threads = threads;
    s.logger.callback = NULL;          // 不要在終端機印 dav1d 自己的訊息
    if (dav1d_open(&d->ctx, &s) < 0) { free(d); return NULL; }
    return d;
}

int fb_av1_push(FBAV1Decoder *d, const uint8_t *data, size_t size, int64_t timestamp) {
    if (!d || !data || size == 0) return DAV1D_ERR(EINVAL);
    if (d->pending.sz > 0) return DAV1D_ERR(EBUSY);   // 上一筆還沒送完
    uint8_t *buf = dav1d_data_create(&d->pending, size);
    if (!buf) return DAV1D_ERR(ENOMEM);
    memcpy(buf, data, size);
    d->pending.m.timestamp = timestamp;
    return 0;
}

static void release_picture(FBAV1Decoder *d) {
    if (d->holding) { dav1d_picture_unref(&d->pic); d->holding = 0; }
}

int fb_av1_next(FBAV1Decoder *d, FBAV1Frame *out) {
    if (!d || !out) return DAV1D_ERR(EINVAL);
    release_picture(d);
    for (;;) {
        // 1. 有還沒送完的資料就先送（解碼器忙不過來時會回 EAGAIN，資料留著下次再送）
        if (d->pending.sz > 0) {
            int r = dav1d_send_data(d->ctx, &d->pending);
            if (r < 0 && r != DAV1D_ERR(EAGAIN)) {
                dav1d_data_unref(&d->pending);
                return r;
            }
        }
        // 2. 看看有沒有解好的畫面
        memset(&d->pic, 0, sizeof(d->pic));
        int g = dav1d_get_picture(d->ctx, &d->pic);
        if (g == 0) {
            d->holding = 1;
            const Dav1dPicture *p = &d->pic;
            memset(out, 0, sizeof(*out));
            out->width = p->p.w;
            out->height = p->p.h;
            out->bitDepth = p->p.bpc;
            out->layout = (int)p->p.layout;
            for (int i = 0; i < 3; i++) out->planes[i] = p->data[i];
            out->strides[0] = p->stride[0];
            out->strides[1] = p->stride[1];
            if (p->seq_hdr) {
                out->primaries = (int)p->seq_hdr->pri;
                out->transfer = (int)p->seq_hdr->trc;
                out->matrix = (int)p->seq_hdr->mtrx;
                out->fullRange = p->seq_hdr->color_range ? 1 : 0;
            }
            out->timestamp = p->m.timestamp;
            return 1;
        }
        if (g != DAV1D_ERR(EAGAIN)) return g;
        // 3. 沒有畫面：資料還沒送完就再試一次（dav1d 保證這時一定能收下或吐出畫面）；送完了就要新資料
        if (d->pending.sz > 0) continue;
        return 0;
    }
}

// 讀一個點的值，換算成 8-bit 或 10-bit
static inline unsigned sample_at(const void *row, int x, int srcBits, int outBits) {
    unsigned v = (srcBits == 8) ? ((const uint8_t *)row)[x] : ((const uint16_t *)row)[x];
    if (srcBits > outBits) v >>= (srcBits - outBits);
    else if (srcBits < outBits) v <<= (outBits - srcBits);
    return v;
}

void fb_av1_copy_to_biplanar(const FBAV1Frame *f, int tenBitOut,
                             void *dstY, ptrdiff_t dstYStride,
                             void *dstUV, ptrdiff_t dstUVStride,
                             int outWidth, int outHeight) {
    const int outBits = tenBitOut ? 10 : 8;
    const int w = f->width < outWidth ? f->width : outWidth;
    const int h = f->height < outHeight ? f->height : outHeight;

    // 亮度（Y）
    for (int y = 0; y < h; y++) {
        const uint8_t *src = (const uint8_t *)f->planes[0] + (ptrdiff_t)y * f->strides[0];
        uint8_t *dst = (uint8_t *)dstY + (ptrdiff_t)y * dstYStride;
        if (!tenBitOut && f->bitDepth == 8) {
            memcpy(dst, src, (size_t)w);
        } else if (tenBitOut) {
            uint16_t *d16 = (uint16_t *)dst;
            for (int x = 0; x < w; x++) d16[x] = (uint16_t)(sample_at(src, x, f->bitDepth, 10) << 6);
        } else {
            for (int x = 0; x < w; x++) dst[x] = (uint8_t)sample_at(src, x, f->bitDepth, 8);
        }
    }

    // 顏色（U、V 兩兩交錯成一層，大小是亮度的一半）
    const int cw = (w + 1) / 2, ch = (h + 1) / 2;
    // 顏色層在原始畫面裡的位置：4:2:0 一對一；4:2:2 顏色層和亮度一樣高 → 每兩列取一列；
    // 4:4:4 顏色層和亮度一樣大 → 每兩列取一列、每兩點取一點
    const int rowStep = (f->layout == 2 || f->layout == 3) ? 2 : 1;
    const int colStep = (f->layout == 3) ? 2 : 1;
    const unsigned mid = 1u << (outBits - 1);                            // 黑白畫面的顏色中間值
    for (int y = 0; y < ch; y++) {
        uint8_t *dst = (uint8_t *)dstUV + (ptrdiff_t)y * dstUVStride;
        if (f->layout == 0) {   // 黑白
            for (int x = 0; x < cw; x++) {
                if (tenBitOut) { ((uint16_t *)dst)[2 * x] = (uint16_t)(mid << 6); ((uint16_t *)dst)[2 * x + 1] = (uint16_t)(mid << 6); }
                else { dst[2 * x] = (uint8_t)mid; dst[2 * x + 1] = (uint8_t)mid; }
            }
            continue;
        }
        const int sy = y * rowStep;
        const uint8_t *su = (const uint8_t *)f->planes[1] + (ptrdiff_t)sy * f->strides[1];
        const uint8_t *sv = (const uint8_t *)f->planes[2] + (ptrdiff_t)sy * f->strides[1];
        for (int x = 0; x < cw; x++) {
            const int sx = x * colStep;
            unsigned u = sample_at(su, sx, f->bitDepth, outBits);
            unsigned v = sample_at(sv, sx, f->bitDepth, outBits);
            if (tenBitOut) { ((uint16_t *)dst)[2 * x] = (uint16_t)(u << 6); ((uint16_t *)dst)[2 * x + 1] = (uint16_t)(v << 6); }
            else { dst[2 * x] = (uint8_t)u; dst[2 * x + 1] = (uint8_t)v; }
        }
    }
}

void fb_av1_close(FBAV1Decoder *d) {
    if (!d) return;
    release_picture(d);
    if (d->pending.sz > 0) dav1d_data_unref(&d->pending);
    dav1d_close(&d->ctx);
    free(d);
}

const char *fb_av1_version(void) { return dav1d_version(); }
