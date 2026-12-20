# 給 AI 助理（Claude 等）的協作守則

> 這份檔案是寫給「幫忙改這個專案的 AI 助理」看的。每次開始工作前請先讀完並照做。
> 一般使用者不需要看這份，請看 [README](README.md)。

## 1. 開始工作前：先設定 git

在這個專案資料夾執行：

```bash
git config core.hooksPath scripts/git-hooks      # 啟用專案內建的自動檢查
git config commit.gpgsign false                  # 不要自動簽章
git config user.name  "$(git log -1 --format=%an origin/main)"   # 作者＝專案擁有者（Webber Huang）
git config user.email "$(git log -1 --format=%ae origin/main)"
git config framebooster.owneremail "$(git log -1 --format=%ae origin/main)"
git config core.quotepath false                  # 讓中文檔名正常顯示
```

為什麼：

- **作者必須是專案擁有者**，AI 助理只放在 commit 訊息最後的 `Co-Authored-By:`。
  雲端沙盒的預設 git 身分是 Claude，在擁有者的其他專案曾讓一整串 commit 的作者都變成 Claude，事後得改寫歷史。
- **不要簽章**。沙盒會用它自己的金鑰簽 commit，那把金鑰沒有登記在擁有者的 GitHub 帳號，GitHub 會標成 **Unverified**。
- `scripts/git-hooks/` 的檢查會在 commit 和 push 前擋下上面兩種情況；推送後請再用
  `gh api repos/WebberningMoney/frame-booster/commits --jq '.[0] | .author.login, .commit.verification.reason'` 確認（應為擁有者、`unsigned`）。
- 需要改寫歷史或強制推送時，**一定要先問擁有者**。

## 2. 每次改了程式或畫面：一定要重新檢查文件與註解

**每一次**變更程式碼或畫面，都要 review 並更新相關說明。請照這個順序做：

1. **程式註解**：改到的檔案，開頭那段白話說明還正確嗎？改到的函式，註解有沒有過時？
2. **畫面文字**：新增的選項有沒有用 `.help(...)` 加上滑鼠停留說明？提示文字是不是白話？
3. **README.md**：每天怎麼用、FPS 選項與裝置對照、名詞小辭典、效果與限制、隱私、常見問題、檔案列表。
   - 畫面有變時，示意圖也要更新：改 `scripts/docs/make_mockups.py` 後重新產生 `docs/images/`。
     **擁有者決定先繼續用示意圖**：真的截圖會露出擁有者電腦裡的檔名等個人資料，不要拿擁有者傳來的截圖放進 README。
     只有擁有者明確提供「用測試影片拍的截圖」並同意放上去時，才換成真的截圖（同檔名），並拿掉 README 裡「示意圖」的說明。
4. **docs/ARCHITECTURE.md**：Mermaid 架構圖／時序圖／流程圖、時間格線怎麼算、用到哪些技術、檔案一覽、設計決定。
   改完圖請確認 GitHub 上能正常顯示（語法錯誤時 GitHub 會顯示錯誤訊息）。
5. **CHANGELOG.md**：在 `[Unreleased]` 記下這次改了什麼（用使用者看得懂的話）。
6. **測試**：在 Mac 上執行 `bash scripts/build.sh && bash scripts/selftest.sh`（安裝時也會自動跑）。

commit 時如果改了程式卻沒有動到任何文件，`pre-commit` 會擋下來。

## 3. 寫作風格

- 所有文件、註解、畫面文字都用**繁體中文**，而且要**最白話**：讓沒有程式或影片背景的人也能輕鬆看懂。
- 專業名詞第一次出現要解釋，或改用白話說法（例：frame interpolation →「補幀」、bitrate →「位元率（每秒用多少資料量記錄畫面）」）。
- 判斷與建議一律寫成「可能」「可以試試」，不要把推測寫成定論。
  **沒有在真的 Mac 上量過的數字（速度、檔案大小）不要寫成事實。**
- 畫面要簡單乾淨：細節收進說明文字或 README。

## 4. 工作方式

- 需求有疑問時，**先跟擁有者釐清再動手寫程式**。
- 這個專案只能在 Mac（Apple 晶片、macOS 15.4 以上）上編譯和執行：AI 補幀、HEVC 壓縮都是 macOS 內建功能，
  雲端沙盒（Linux）**沒辦法編譯也沒辦法測試**。修改後要誠實說明「哪些已在 Mac 上驗證、哪些還沒有」，
  並請擁有者雙擊 `安裝.command`（會自動編譯＋自我測試），或讀取 `build/install_log.txt` 確認結果。
- 擁有者的 Mac **只有「命令列開發者工具」，沒有完整 Xcode**：不要用需要 Xcode 外掛的 Swift 巨集
  （SwiftUI 的 `@State`、`@Observable`、`@Bindable`、`#Preview` 等）。狀態請用 `ObservableObject`＋`@Published`＋`@StateObject`。
  （0.1 版第一次實機編譯就是因為 `@State` 失敗。）
- 因為沙盒不能編譯，改 Swift 時要自己多檢查一次：**新加的函式有沒有放在對的型別（class／struct）裡**、呼叫的地方能不能找得到。
  （曾經發生：用文字比對插入新函式，結果插進了 `VideoInfo` 而不是 `FrameRateConverter`，實機編譯才發現。）
- **絕不修改、覆蓋或刪除原始影片**。輸出一律寫成新檔（`原檔名_120fps.mov`），檔名重複時自動加上編號。
  轉檔失敗或取消時，只刪除這次做到一半的輸出檔。
- **裝置清單有兩份要同步**：`Sources/App/FPSPresets.swift`（App 裡的選單與說明）和 README「FPS 選項與裝置對照」（含資料來源）。
  裝置的更新率要查到可靠來源再寫，並更新表格上的整理日期。
- **App 圖示要符合 macOS 26 的規格**：圖案全部在圓角方形裡、圓角方形內完全不透明、不要陰影、不要有超出邊界的像素，
  否則 macOS 會把圖示放進灰色的框裡（0.1 版發生過）。改圖示請改 `scripts/docs/make_icon.py` 再重新產生 `assets/AppIcon.iconset/`。
- **預估大小和實際壓縮要共用 `FrameRateConverter.videoBitrate`**：改位元率規則時只改這一個地方，README「預估轉好後的大小」的說明也要跟著檢查。
- **輸出檔要保留「用原本的幀率正常播放」標記**（`fullFrameRatePlaybackItem()`）：拿掉的話，iPhone「照片」會把 120 FPS 影片當成慢動作。自我測試會檢查。
- **「動作太大時不補幀」的門檻有兩處要同步**：`Sources/Motion.swift` 的 `MotionSkipLevel.threshold`，和 `docs/MOTION_TUNING.md` 第 3 節的對照表、第 7 節的修改紀錄（寫上日期和依據）。
- **調整門檻時，擁有者提供的分析數字、時間點、截圖、影片內容都不要寫進專案、GitHub、commit 訊息或任何紀錄**；專案裡只記「門檻改成多少、依據是幾支影片的實測」這類不含內容的結論。擁有者明確說過截圖「請勿放入專案任一地方」。
- **內建的 AV1 解碼器 dav1d（`third_party/dav1d`）是別人的程式，不要修改裡面的程式碼**。要改行為就改我們自己的 `Sources/CAV1/fb_av1.c`、`Sources/AV1.swift`、`scripts/build_dav1d.sh`。
  更新 dav1d 版本時照 `third_party/dav1d/FRAMEBOOSTER.md` 的步驟做，並同步三處版本號：`scripts/build_dav1d.sh` 的 `VERSION`、`FRAMEBOOSTER.md`、`THIRD_PARTY_NOTICES.md`。
  BSD 授權規定散布時要附上授權聲明：`THIRD_PARTY_NOTICES.md` 和 README 的致謝都不能拿掉。
- **AV1 相關的任何失敗都不能讓安裝失敗**：`build.sh` 在 dav1d 或 AV1 程式編譯失敗時，要自動改編不含 AV1 的版本（不定義 `FRAMEBOOSTER_AV1`）；自我測試的 AV1 那一項只報告、不擋安裝。
- `fb_av1.c` 可以在雲端沙盒（Linux）用 C 編譯器測試：用 `scripts/build_dav1d.sh` 編出一般 C 版本，再拿 FFmpeg 產生的 AV1 測試檔比對解碼結果。改了轉接頭請先這樣測過。
- 這個工具**完全不連網**。若要新增任何對外連線，先問擁有者，並寫進 README 的「隱私」一節。
- 不可復原的動作（例如解除安裝）在腳本裡都要有確認步驟。
