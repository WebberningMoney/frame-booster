# 第三方元件與授權聲明（Third-party notices）

FrameBooster 本身採用 [MIT 授權](LICENSE)。這裡列出 FrameBooster 內含的其他人的程式，以及它們的授權聲明。
這些授權都允許自由使用與再散布，但規定要附上原作者的版權與授權文字，所以放在這裡。

---

## dav1d（AV1 影片解碼器）

- **用途**：讓沒有 AV1 硬體解碼的 Mac（M1、M2）也能讀 AV1 格式的影片（網站下載的影片常見）。
- **作者**：VideoLAN 與 dav1d 的貢獻者
- **網址**：<https://code.videolan.org/videolan/dav1d>（GitHub 鏡像：<https://github.com/videolan/dav1d>）
- **版本**：1.5.5（git tag `1.5.5`，commit `6c7bee685677fd997a431302be4fea8ea4017606`）
- **放在**：`third_party/dav1d/`。只保留 Apple 晶片需要的原始碼，程式碼本身沒有修改，說明見 `third_party/dav1d/FRAMEBOOSTER.md`。
- **授權**：BSD 2-Clause（全文如下，也在 `third_party/dav1d/COPYING`）

```
Copyright © 2018-2025, VideoLAN and dav1d authors
All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

1. Redistributions of source code must retain the above copyright notice, this
   list of conditions and the following disclaimer.

2. Redistributions in binary form must reproduce the above copyright notice,
   this list of conditions and the following disclaimer in the documentation
   and/or other materials provided with the distribution.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE LIABLE FOR
ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
(INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
```
