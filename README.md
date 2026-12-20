# 🎞️ FrameBooster（幀數加速器）

> 把 30 FPS 的影片「補幀」成 60／120／144／240 FPS 的 Mac 小工具，讓影片在高更新率的螢幕（iPhone 17、MacBook Pro、電競螢幕…）上看起來更順。
> 把影片拖進視窗、按「開始轉檔」就好；用的是 Apple 內建在 macOS 裡的 AI，完全離線、不上傳。
> 網站下載的 **AV1** 影片也能直接轉：沒有 AV1 硬體的 M1／M2 Mac 會用內建的開源解碼器 [dav1d](https://code.videolan.org/videolan/dav1d)。
> *A macOS app that makes videos silky-smooth (60/120/144/240 FPS) with Apple's built-in AI frame interpolation.*

![platform](https://img.shields.io/badge/platform-macOS%2015.4%2B-blue) ![chip](https://img.shields.io/badge/chip-Apple%20silicon-black) ![swift](https://img.shields.io/badge/swift-5-orange) ![license](https://img.shields.io/badge/license-MIT-lightgrey) ![AV1](https://img.shields.io/badge/AV1-built--in%20dav1d-brightgreen)

> ⚠️ **目前是 0.2 版（試用中）**：已在作者的 Mac（M2 Pro、macOS 27）上編譯、通過自我測試，並實際轉過手機影片、傳到 iPhone 17 Pro 播放，還在累積更多使用經驗。各版改了什麼見 [CHANGELOG](CHANGELOG.md)。
> 安裝時會自動用測試影片轉換四次（60、120、144 FPS，以及 120 FPS 快速），結果不對就不會安裝；另外會試轉 VP9、AV1 影片、試用「動作太大時不補幀」，只報告結果。遇到問題歡迎回報。
> 下面的畫面圖都是**示意圖**（右上角有橘色標籤），等實機測試完成後會換成真的截圖。

<p align="center"><img src="docs/images/main.png" width="560" alt="FrameBooster 主畫面（示意圖）"></p>

---

## 📌 目錄

1. [這是什麼？能幫我什麼？](#1-這是什麼能幫我什麼)
2. [安裝（第一次，約 5 分鐘）](#2-安裝第一次約-5-分鐘)
3. [每天怎麼用](#3-每天怎麼用)
4. [FPS 選項與裝置對照](#4-fps-選項與裝置對照)
5. [傳到 iPhone 或其他裝置播放](#5-傳到-iphone-或其他裝置播放)
6. [效果與限制](#6-效果與限制)
7. [名詞小辭典](#7-名詞小辭典)
8. [更新到新版](#8-更新到新版)
9. [移除](#9-移除)
10. [隱私：它會連到哪些地方？](#10-隱私它會連到哪些地方)
11. [常見問題](#11-常見問題)
12. [進階：命令列版本](#12-進階命令列版本)
13. [專案裡有哪些檔案](#13-專案裡有哪些檔案)
14. [授權與致謝](#14-授權與致謝)

---

## 1. 這是什麼？能幫我什麼？

影片其實是一張一張的照片快速播放。**30 FPS** 就是每秒 30 張。

新的 iPhone 17、MacBook Pro 螢幕每秒可以更新 **120 次**（120Hz），電競螢幕甚至到 144、240 次，但手機錄影、網路上的影片大多只有每秒 30 張，螢幕的能力沒用上。

**FrameBooster 在每兩張畫面之間「猜」出中間的畫面**。以 120 FPS 為例，每兩張之間補 3 張，30 張就變成 120 張，動作看起來更滑順。這個「猜畫面」的技術叫**補幀**，由 macOS 內建的 AI 負責。

<p align="center"><img src="docs/images/frames-30-to-120.png" width="760" alt="30 FPS 補成 120 FPS 的示意圖"></p>

| | 原本 | 轉換後 |
|---|---|---|
| 每秒幾張畫面 | 30 | 60／**120**（預設）／144／240，依你的螢幕挑（見[第 4 節](#4-fps-選項與裝置對照)） |
| 在高更新率螢幕上 | 走路、轉鏡頭時有一點一格一格的感覺 | 比較滑順 |
| 聲音 | — | 原封不動保留 |
| iPhone 拍的 HDR 影片 | — | 保留 HDR |
| 原始影片 | — | **不會被修改**，轉好的是另一個新檔 |

| 你的情況 | 適合嗎 |
|---|---|
| 手機拍的 30 FPS 影片，想在 iPhone 17、iPad Pro 上看得更順 | ✅ |
| 想在電競螢幕、電競手機（144Hz、240Hz）上播 | ✅ |
| 網路上下載的 .mp4 影片 | ✅ 大多可以，包含 **VP9** 和 **AV1** 格式（.webm、.mkv 要先轉換，見[常見問題](#11-常見問題)） |
| 想做慢動作 | ⚠️ 目前只做「速度不變、變順」，還沒有慢動作功能 |
| 使用 Intel Mac、Windows | ❌ 需要 Apple 晶片（M1 以後）的 Mac |

---

## 2. 安裝（第一次，約 5 分鐘）

**需要**：Apple 晶片（M1、M2、M3…）的 Mac，macOS 15.4 以上。
（查看方式：左上角  →「關於這台 Mac」。）

### ① 下載 FrameBooster

**方法 A（最簡單）：下載 ZIP**
到 [GitHub 專案頁](https://github.com/WebberningMoney/frame-booster)，按綠色的 **Code → Download ZIP**，下載後雙擊解壓縮，把資料夾放在你找得到的地方（例如桌面）。

**方法 B（之後更新比較方便）：用 git 下載**
按 `⌘ + 空白鍵`，輸入 `終端機`（或 `Terminal`）按 Enter，在跳出的視窗輸入：
```bash
cd ~/Desktop
git clone https://github.com/WebberningMoney/frame-booster.git
```
桌面就會多一個 `frame-booster` 資料夾。

> 💡 終端機就是「用打字下指令」的視窗。安裝完成後，日常使用**不需要**再打開它。

### ② 雙擊安裝

打開 `frame-booster` 資料夾，**雙擊 `安裝.command`**。

會跳出一個視窗自動跑安裝：

1. 檢查你的 Mac 能不能用。
2. 把程式「編譯」出來（把原始碼變成可以執行的程式）。
   - 第一次可能會跳出「**命令列開發者工具**」的安裝視窗，這是 Apple 官方提供的免費工具，按「安裝」，裝好（約 5～10 分鐘）後**再雙擊一次 `安裝.command`**。
   - 同時會編譯內建的 AV1 解碼器 **dav1d**（讀網站下載的 AV1 影片用）。第一次會多花一點時間，之後更新時會沿用，不會重編。萬一 dav1d 編譯失敗，安裝照常完成，只是不支援 AV1 影片；安裝紀錄會寫「AV1 支援：……」。
3. 用附帶的 4 秒測試影片實際轉成 60、120、144 FPS（以及用「快速」補幀方式轉 120），確認畫面數、幀率、聲音都正確，最後印出各花了幾秒。**沒通過就不會安裝**。另外也會試轉 VP9、AV1 格式的測試影片，只報告讀不讀得了，不影響安裝。
4. 把 **FrameBooster** 放進「應用程式」資料夾並打開它。

裝好之後，「應用程式」和 Launchpad 裡會多一個 FrameBooster 圖示，也可以把它拖到 Dock。

> ⚠️ **如果 Mac 說「無法打開」或「無法確認開發者」**：
> 這是因為這個檔案不是從 App Store 來的，macOS 會先擋下來（用 ZIP 下載時比較常遇到）。請：
> 1. 在 `安裝.command` 上**按右鍵 → 打開**，再按「打開」。
> 2. 如果還是不行：打開「系統設定 → 隱私權與安全性」，往下捲，會看到被擋下的檔案，按「**仍要打開**」。

---

## 3. 每天怎麼用

1. **打開 FrameBooster**（「應用程式」、Launchpad 或 Dock）。
2. **選「目標幀率」**：預設 120 FPS。不確定選哪個？看選項旁邊列的裝置，或見[第 4 節](#4-fps-選項與裝置對照)。
3. **（可以不改）選「輸出位置」**：預設放在原影片旁邊；按「選擇資料夾…」可以統一放到某個資料夾。選過的資料夾會記住，下次打開還在；按「改回原影片旁邊」就恢復。
4. **把影片拖進視窗**，或按「選擇影片…」。可以一次拖好幾支，也可以拖整個資料夾。
   - 也可以直接把影片拖到 Dock 上的 FrameBooster 圖示。
   - 影片會先列在下面、顯示「**等待中**」，**還不會開始轉**。拖錯了可以按該列右邊的 ✕ 拿掉（不會刪除檔案）。
5. **勾選要轉的影片**：每一列最左邊有一個勾選框，新加進來的影片**預設是勾起來的**。只想轉其中幾支，就把不要的取消勾選。
   - 「**全選**」「**全不選**」：一次勾起或取消全部。
   - **一次勾一整段**：先勾第 1 支，再**按住 Shift** 勾第 5 支，第 1～5 支就會一起勾起來（取消勾選也一樣）。
   - 想挑第 1、2、4 支這種不連續的：一支一支點就好。
6. **按「開始轉檔（已勾選 N 支）」**（或按鍵盤 Enter）。勾起來的影片會用同一組設定一支一支轉，進度旁邊會顯示**預估剩餘時間**。轉好的影片檔名多了 `_120fps`（選 60 就是 `_60fps`，以此類推）：

```
旅行.mov          ← 原本的（不會被改動）
旅行_120fps.mov   ← 轉好的
```

按該列的「**在 Finder 中顯示**」可以直接找到它。

<p align="center"><img src="docs/images/converting.png" width="560" alt="轉檔中的畫面（示意圖）"></p>

- 「目標幀率」「輸出位置」和進階設定，是在**按下「開始轉檔」那一刻**套用的：這一輪勾選的每支影片都用同一組設定。轉檔中改設定，會用在下一輪。
- 按下開始後，這一輪要轉的影片會變成「排隊中」，勾選框會**自動取消**並變灰（轉檔中不能改）；轉檔中「開始轉檔」按鈕也會暫時不能按。
- **轉檔中又拖進來的影片**會停在「等待中」（預設已勾選）。等這一輪轉完，確認勾選、調好設定，再按一次「開始轉檔」就會開始。
- **已經轉過（或略過、失敗、取消）的影片可以再勾起來重轉**：例如想要同一支影片的 120 和 60 兩種版本，先用 120 轉完，再把它勾起來、改成 60、按「開始轉檔」。新檔會另外存，不會蓋掉之前轉好的（檔名重複時自動加上編號，例如 `旅行_120fps 2.mov`）。
- 影片原本就已經是目標幀率以上（例如拿 120 FPS 的遊戲錄影選 60），會顯示「**略過**」，不會轉。

### 預估轉好後的大小

每一列的灰色小字會顯示「**原檔 85.2 MB → 預估約 171 MB**」這樣的估計，讓你先知道大概要準備多少空間。

- 估計是用「影片長度 × 這次要用的資料量（位元率，每秒用多少資料量記錄畫面）」算出來的，和轉檔時設定給壓縮器的數字是同一個。
- 改「目標幀率」或「輸出畫質」時，還沒開始的影片會**馬上跟著重算**；排隊中、轉檔中的影片則顯示按下開始時那組設定的估計。
- 實際大小可能比預估多一點或少一點。作者實測一支 1 分 55 秒的直式 720p 手機影片（120 FPS・高畫質）：預估約 126.3 MB，實際 128.3 MB，多了約 2%（多出來的可能是影片檔本身的格式資料）。目前只量過這一支，其他影片的誤差可能不一樣。
- 會被略過的影片，這一行會直接寫「略過：這支影片已經是 … FPS」。

### 進階設定（點「進階設定」展開）

<p align="center"><img src="docs/images/advanced.png" width="560" alt="進階設定（示意圖）"></p>

| 設定 | 選項 | 差別 |
|---|---|---|
| **補幀方式** | **精細**（預設）／快速 | 這是 Apple 補幀引擎本身唯一的開關：精細＝引擎以「畫面品質」為優先，補出來的畫面通常比較自然，但比較慢；快速＝以「速度」為優先。Apple 沒有公開兩者內部差在哪，也沒有其他參數可以調 |
| **輸出畫質** | 高／**標準**（預設）／省空間 | 存檔時用多少資料量記錄畫面（＝檔案大小）。高：約為標準的 1.5 倍，細節最多；省空間：約為標準的 0.6 倍，畫面可能比較糊 |
| **動作太大時不補幀** | **關閉**（預設）；打開後選 少跳過／**適中**／多跳過 | 減少快速動作周圍的波紋：動作太大的那一瞬間不補幀、直接重複原始畫面（那一瞬間回到原本 30 FPS 的感覺），其他地方照常補幀。轉檔會比較慢。詳見下方說明 |

「補幀方式」決定**補出來的畫面像不像**，「輸出畫質」決定**存檔時壓得多狠**，「動作太大時不補幀」決定**哪些地方乾脆不要讓 AI 猜**。

進階設定**不會被記住**：每次打開 App 都回到預設（「動作太大時不補幀」是關閉的）。

#### 動作太大時不補幀（減少波紋）

AI 補幀遇到**動得很猛**的地方（離鏡頭很近又快的手、甩動的頭髮、互相遮住的東西），容易猜錯，在輪廓周圍產生像水波一樣的扭曲。打開這個選項後，程式會先量每兩張原始畫面之間的「**動作分數**」，超過門檻的地方就不補幀。

| 選項 | 意思 |
|---|---|
| 少跳過 | 只跳過動作最猛的地方：最順，但可能留一些波紋 |
| **適中**（預設） | 先從這個開始試 |
| 多跳過 | 波紋最少，但比較多瞬間回到 30 FPS 的感覺 |

轉完後，那一列會顯示「有 N 處動作太大，未補幀」。

- 三段的門檻數字是開發者先估的，**還沒用真的影片驗證過**。
- 想找出最適合自己影片的設定，可以用命令列的「動作分析報告」和「標記版影片」（被跳過的畫面會在角落出現紅色小方塊）。完整步驟、App 三段對應的數字、需要協助時要提供什麼（**只需要數字和時間點，不需要影片或截圖**），見 **[動作太大時不補幀：使用與調整指南](docs/MOTION_TUNING.md)**。

### 要等多久？

和影片長度、解析度（1080p／4K）、目標幀率、補幀方式有關。目標幀率越高，要補的畫面越多（240 FPS 要補的是 120 FPS 的兩倍多），通常也越久。轉檔時畫面上會顯示預估剩餘時間。

作者的 Mac 實測（M2 Pro、macOS 27、安裝時的 4 秒 1080p 測試影片）：

| 轉成 | 補幀方式 | 花了 |
|---|---|---|
| 60 FPS | 精細 | 約 6.2 秒 |
| 120 FPS | 精細 | 約 6.4 秒 |
| 144 FPS | 精細 | 約 7.1 秒 |
| 120 FPS | 快速 | 約 5.9 秒 |

從這次測試看：

- 目標幀率高低對時間的影響不大（60 和 120 只差一點），可能是因為讀檔、解碼、壓縮本身就要花一段固定時間。
- 「快速」只比「精細」快約 8%，所以一般用預設的「精細」就好。
- **第一次使用時可能會比較久**：第一次安裝時，同樣的 120 FPS 測試花了約 19.5 秒，第二次只要 6.4 秒。可能是 AI 引擎第一次使用要先準備，之後系統會留著。

一支真的手機影片（同一台 Mac）：1 分 55 秒、直式 720p，轉成 120 FPS（精細・高畫質）花了約 **213 秒**，大約是影片長度的 1.9 倍。1080p 或 4K 的影片要補的像素多很多，可能會更久。

只是參考，實際速度依你的 Mac 和影片而定。安裝時的自我測試會在最後印出「這台 Mac」轉每一種各花了幾秒（包含「快速」模式），可以用它比較。

- 一次只轉一支，其他的會排隊，避免好幾支同時搶用硬體。
- 轉檔中 Mac 不會自動睡眠；可以照常做別的事。
- 按「**取消轉檔**」會停止這一輪：正在轉的那支會停下（做到一半的檔案會被刪掉），排隊中的不轉了（之後想轉，再勾起來按開始就好）。還沒按開始的「等待中」影片不受影響。
- 按「**清除已完成**」會把已完成、略過、失敗、取消的影片從清單拿掉（不會刪除任何檔案）。

---

## 4. FPS 選項與裝置對照

**原則：影片的 FPS 超過螢幕的更新率（Hz）就沒有好處**，只會讓檔案變大、轉更久。例如在 60Hz 的螢幕上播 120 FPS，看起來和 60 FPS 一樣。所以請依「要在哪個螢幕上看」來選。

下拉選單每一項後面列了代表裝置；**滑鼠停在選單上會顯示完整清單**：

<p align="center"><img src="docs/images/fps-menu.png" width="560" alt="目標幀率下拉選單與裝置說明（示意圖）"></p>

### 怎麼選？

| 你要在哪裡看 | 建議 |
|---|---|
| iPhone 17／Air／17 Pro、iPad Pro、MacBook Pro | **120**（預設） |
| 一般電腦螢幕、電視、iPad Air、MacBook Air、iPhone 17e | **60** |
| 要上傳 YouTube、社群網站 | **60**（平台多半最高 60，見下方） |
| 電競手機、144Hz／165Hz 電競螢幕或電視 | **144** |
| 240Hz 以上的高階電競螢幕 | **240** |
| 不知道 | **120**：120Hz 是目前高階手機、平板、筆電的主流，在 60Hz 螢幕上也能正常播放（只是看不出差別） |

### 完整對照表（2026 年 11 月整理）

| FPS | Apple | 其他品牌 |
|---|---|---|
| **60** | iPhone 17e、iPad Air（M4）、iPad、iPad mini、MacBook Air、iMac、Studio Display（一般版）、Apple TV 4K | 大多數電視與一般辦公／家用螢幕；YouTube、TikTok 等影音平台 |
| **120** | iPhone 17、iPhone Air、iPhone 17 Pro／Pro Max、iPad Pro（M5）、MacBook Pro、Studio Display XDR、Apple Vision Pro | **手機**：Samsung Galaxy S26 系列、Google Pixel 10 Pro／Pro XL 等多數 Android 旗艦機<br>**遊戲機**：Nintendo Switch 2、ROG Xbox Ally X<br>**電視**：Sony Bravia 8 II、LG C5 等 120Hz 電視 |
| **144** | （目前沒有） | **手機**：RedMagic 11 Pro（144Hz）；OnePlus 15（遊戲時最高 165Hz）、ROG Phone 9 Pro（185Hz）播 144 也很順<br>**螢幕**：AOC 24G51F、Samsung Odyssey G5、Dell SE2426HS 等入門電競螢幕<br>**電視**：LG C5（接電腦時 144Hz）、TCL QM8K；165Hz 的 LG G5、Samsung S95F |
| **240** | （目前沒有） | **螢幕**：ASUS ROG Swift OLED PG32UCDM、MSI MPG 321URX、Samsung Odyssey G8（4K 240Hz）、LG UltraGear 32GX870B、Dell SE2426HGS |

補充說明：

- **Apple TV 4K** 只會切換到 60、50、30、25、24 這幾種幀率，所以用 Apple TV 在電視上看，選 60 就好。
- **Apple Vision Pro** 支援 90／96／100／120Hz，並能以 24、30 FPS 的整數倍播放，所以 120 FPS 很適合。
- **YouTube** 官方建議的上傳幀率是 24、25、30、48、50、60；**TikTok、Facebook** 等社群平台多半是 30～60。上傳後平台通常會重新壓縮。
- **Steam Deck OLED** 是 90Hz：選 120 可以播，但不會比 60 順很多。
- 電視要真的顯示 120Hz 以上，通常要用電腦或遊戲機透過 HDMI 2.1 連接；電視內建的播放器不一定支援。
- 更新率超過 144Hz 的裝置（165Hz、185Hz、240Hz…）播 144 FPS 也很順；FrameBooster 沒有放 165、185 這些選項，是為了讓選單保持簡單。

<details>
<summary>資料來源（點開）</summary>

- iPhone 17 全系列 ProMotion：[MacRumors](https://www.macrumors.com/2025/10/01/iphone-17-models-launch-sept-19-new-features/)；iPhone 17e 為 60Hz：[Android Authority](https://androidauthority.com/iphone-17e-ruin-budget-android-phones-3657797/)
- iPad Air（M4）60Hz、iPad Pro 120Hz：[Android Authority](https://www.androidauthority.com/apple-ipad-air-m4-3645695/)
- Studio Display XDR 120Hz、Studio Display 60Hz：[MacRumors](https://www.macrumors.com/2026/03/03/apple-introduces-all-new-studio-display-xdr/)
- Apple Vision Pro 更新率：[Apple 規格頁](https://www.apple.com/apple-vision-pro/specs/)
- Apple TV 4K 相符幀率：[Apple 支援](https://support.apple.com/102277)
- YouTube 建議上傳設定：[YouTube 說明](https://support.google.com/youtube/answer/1722171)
- Galaxy S26 Ultra、Pixel 10 Pro XL：[PhoneArena](https://www.phonearena.com/reviews/samsung-galaxy-s26-ultra-vs-google-pixel-10-pro-xl_id7705)
- RedMagic 11 Pro 144Hz：[TechRadar](https://www.techradar.com/phones/redmagic-11-pro-review)；OnePlus 15 165Hz：[GSMArena](https://m.gsmarena.com/nubia_redmagic_11_pro-review-2902p6.php)；ROG Phone 9 Pro 185Hz：[Pocket Tactics](https://www.pockettactics.com/asus-rog-phone-9-pro-vs-redmagic-10-pro)
- Nintendo Switch 2 120Hz、Steam Deck OLED 90Hz：[Windows Central](https://www.windowscentral.com/gaming/switch-2-vs-steam-deck)；ROG Xbox Ally X 120Hz：[Tech Insider](https://tech-insider.org/ca/?p=507)
- LG C5／G5 更新率：[RTINGS](https://www.rtings.com/tv/learn/2025-lineup)；Bravia 8 II、S95F、TCL QM8K：[gagadget](https://gagadget.com/en/717133-gaming-tv-for-ps5-amp/)
- 240Hz 螢幕：[RTINGS](https://www.rtings.com/monitor/reviews/best/240hz)、[Tech Insider](https://tech-insider.org/asus-pg32ucdm-vs-msi-321urx-vs-gigabyte-mo27u2-2026/)、[DropReference](https://dropreference.com/en/blog/guide/best-oled-gaming-screens-2026-comparison-buying-guide)
- 144Hz／240Hz 平價螢幕：[iTechGuides](https://itechguides.com/best-cheap-144hz-gaming-monitor-in-2026-top-picks-and-reviews)

新機種推出時，這張表和 App 裡的清單（`Sources/App/FPSPresets.swift`）需要一起更新。
</details>

---

## 5. 傳到 iPhone 或其他裝置播放

1. 在 Finder 對著 `_120fps.mov` 按右鍵 →「分享」→「**AirDrop**」，選你的 iPhone。
2. iPhone 收到後會存進「**照片**」，直接播放就好。

> 💡 想確認是不是 120 FPS：在「照片」裡打開影片，往上滑看資訊，通常會顯示影片的幀率。
> 💡 iPhone 開著**低耗電模式**時，螢幕可能會限制在 60Hz，就看不出 120 FPS 的差別。

**為什麼不會變成慢動作？** iPhone 的「照片」看到 120 FPS 以上的影片，預設會當成「慢動作」：頭尾正常、中間放慢（Mac 的 QuickTime Player 也一樣）。
FrameBooster 轉出來的影片會加上一個 Apple 定義的標記「用原本的幀率正常播放」（iPhone 自己拍的一般影片也有這個標記），作者已在 iPhone 17 Pro 上確認：用 AirDrop 傳過去後，「照片」會直接用正常速度播放。
如果還是變慢動作（例如是舊版 FrameBooster 轉的影片）：在「照片」按「編輯」→ 右上角的速度圖示 → 選「**100%**」，或用新版重新轉一次。

**Android 手機**：用 USB 線、Google 雲端硬碟或 Quick Share 等方式傳過去。大多數新款 Android 手機都能播 HEVC（H.265）的 `.mov`；如果播不了，可能是那支手機的播放器不支援，可以試試 VLC。

**電腦螢幕／電視**：接在電腦上，用 QuickTime Player、IINA、VLC 等播放器全螢幕播放。電腦的螢幕更新率要設成最高（Mac：「系統設定 → 顯示器 → 更新頻率」）。

**上傳到社群或影音網站**：很多平台會把影片重新壓縮成 30 或 60 FPS，所以上傳後不一定還是原本的幀率。

---

## 6. 效果與限制

補幀是「用前後兩張畫面去猜中間」，所以：

| 情況 | 效果 |
|---|---|
| 平移、轉鏡頭、走路、車子開過 | 👍 通常最明顯、最自然 |
| 動作很快、東西突然出現或被擋住 | ⚠️ 邊緣可能有一點變形、殘影或波紋（可以試試進階設定「動作太大時不補幀」） |
| 剪接點（畫面突然切換到另一個場景） | ⚠️ 切換的那一瞬間可能有很短的殘影（約 1/40 秒） |
| 畫面停住很久（例如螢幕錄影） | 超過 0.5 秒沒有新畫面的地方不補，直接延續原畫面 |
| 原本就已經是目標幀率以上的影片 | 不需要轉，顯示「略過」 |
| 目標幀率越高（144、240） | 每兩張之間要補的畫面越多，猜錯的機會也比較多；轉得也比較久 |

**檔案大小**：轉好的檔案通常會比原檔大。程式依「畫面變成幾倍」調整位元率（每秒用多少資料量記錄畫面）：

| 30 FPS 轉成 | 位元率約為原檔的 |
|---|---|
| 60 | 1.5 倍 |
| 120 | 2 倍 |
| 144 | 2.4 倍 |
| 240 | 4 倍 |

最低每秒 6 Mb，所以原本壓得很小的網路影片，可能會大好幾倍。這些倍數還沒在實機上調校過，之後可能會調整。

**格式**：輸出一律是 `.mov`（HEVC），Mac、iPhone、iPad 都能直接播放。

---

## 7. 名詞小辭典

| 名詞 | 白話解釋 |
|---|---|
| **FPS**（每秒影格數） | 影片每秒有幾張畫面。電影 24、手機錄影多半 30、遊戲常見 60 |
| **補幀**（影格插補） | 在兩張畫面之間，算出中間應該長什麼樣子，插進去讓動作更順 |
| **光流**（動作追蹤，optical flow） | 算出畫面裡每一小塊從上一張到下一張往哪裡移動、移動多遠。「動作太大時不補幀」用它來量動作分數 |
| **動作分數** | 畫面裡動得最猛的那一小塊，在兩張畫面之間移動了「畫面長邊的百分之幾」（扣掉整個畫面一起移動的部分）。分數越高，AI 補幀越容易猜錯 |
| **Hz**（螢幕更新率） | 螢幕每秒換幾次畫面。一般螢幕 60Hz；iPhone 17、MacBook Pro 最高 120Hz（Apple 稱為 ProMotion）；電競螢幕 144～240Hz 以上 |
| **電競螢幕**／**電競手機** | 為了打遊戲設計、更新率特別高（144Hz 以上）的螢幕和手機 |
| **編碼格式**（codec） | 影片畫面是用哪種方法壓縮的。同樣是 `.mp4`，裡面可能是 H.264、H.265、VP9 或 AV1；Mac 讀不讀得了，看的是這個，不是副檔名 |
| **HEVC**（H.265） | 一種影片壓縮方式，同樣畫質下檔案比舊的 H.264 小。Apple 裝置都支援 |
| **VP9**／**AV1** | Google 等公司推出的影片壓縮方式，網站下載的影片常見。FrameBooster 兩種都能讀：VP9 用 macOS 內建的解碼器，AV1 在沒有 AV1 硬體的 Mac（M1、M2）上用內建的 dav1d |
| **dav1d** | VideoLAN（做 VLC 播放器的團隊）開發的開源 AV1 解碼程式，Safari、Firefox、VLC 都在用。FrameBooster 把它放在 `third_party/dav1d`，安裝時編譯 |
| **位元率** | 每秒用多少資料量記錄畫面。越高越清楚，檔案也越大 |
| **HDR** | 亮的地方更亮、暗的地方細節更多的影片。iPhone 預設錄的就是 HDR（HLG 格式） |
| **10-bit** | 每個顏色能分得更細（約 10 億種顏色，一般影片約 1600 萬種），HDR 需要它 |
| **.mov** | Apple 的影片檔格式，Mac、iPhone 都能直接播放 |
| **編譯** | 把人寫的程式原始碼，轉換成電腦可以執行的程式 |

---

## 8. 更新到新版

**用 ZIP 下載的**：重新下載 ZIP、解壓縮，再雙擊新資料夾裡的 `安裝.command`。

**用 git 下載的**：在終端機輸入：
```bash
cd ~/Desktop/frame-booster
git pull
```
然後雙擊 `安裝.command`。

> 只更新資料夾還不夠，一定要**再雙擊一次 `安裝.command`**，「應用程式」裡的 FrameBooster 才會換成新版。

---

## 9. 移除

雙擊資料夾裡的 `解除安裝.command`，輸入 `y` 確認，就會從「應用程式」移除 FrameBooster。

- FrameBooster 只在電腦裡存一個小小的偏好設定（你選的輸出資料夾位置），會一起刪除。
- **你轉好的影片不會被刪除**。
- 最後把 `frame-booster` 資料夾丟到垃圾桶即可。

---

## 10. 隱私：它會連到哪些地方？

**哪裡都不連。** FrameBooster 完全離線運作：

- 影片只在你的 Mac 上處理，不會上傳到任何地方。
- 補幀用的是 macOS 內建的 AI，不需要下載模型，也不需要帳號。
- AV1 解碼器 dav1d 的原始碼已經放在專案裡，安裝時在你的 Mac 上編譯，不需要另外下載。
- 不收集任何使用資料。
- 電腦裡只存一個偏好設定：你選的「輸出位置」資料夾路徑（存在 macOS 的 App 偏好設定裡，解除安裝時會一起刪除）。

> 💡 第一次轉「下載項目」「桌面」「文件」資料夾裡的影片時，macOS 可能會問「FrameBooster 想要取用…資料夾中的檔案」。這是 macOS 的保護機制，按「允許」才能把轉好的影片存在原影片旁邊。

---

## 11. 常見問題

**Q：拖進去之後出現「無法讀取這個檔案」？**
A：macOS 只能直接讀 `.mov`、`.mp4`、`.m4v` 等格式。網路上下載的 `.webm`、`.mkv` 需要先轉成 `.mp4`（例如用免費的 HandBrake），再拖進 FrameBooster。

**Q：一樣是 .mp4，為什麼有的可以、有的出現「這支影片的畫面是 … 格式，這台 Mac 沒辦法讀取」？**
A：`.mp4` 只是「外包裝」，裡面的畫面可以用不同的格式（編碼）存。手機拍的通常是 H.264 或 H.265（HEVC），Mac 都讀得了；從網站下載的影片有時候是 Google 的 **VP9** 或新一代的 **AV1**。
- **VP9**：FrameBooster 會打開 macOS 內建、但預設沒有啟用的 VP9 解碼器，作者的 Mac（M2 Pro、macOS 27）已確認讀得了，網站下載的 VP9 影片也轉成功。其他 Apple 晶片的 Mac 可能也可以：安裝時的自我測試會試轉一支 VP9 測試影片，結果寫在安裝紀錄裡（讀不了也不影響安裝）。
- **AV1**：M3 以後的 Mac 有 AV1 硬體解碼，直接用 Apple 的；M1、M2 沒有，macOS 也沒有提供軟體解碼，所以 FrameBooster 內建了開源的 AV1 解碼程式 **dav1d**，會自動改用它。安裝時的自我測試會試轉一支 AV1 測試影片；安裝紀錄裡的「AV1 支援：內建 dav1d（加速版）」表示這台 Mac 可以用。作者的 Mac（M2 Pro、macOS 27.3）已確認可以編譯並轉檔。
  - dav1d 是用 CPU 解碼，解析度很高的影片（例如 8K）可能會比較慢。
  - 安裝時 dav1d 如果編譯失敗，App 照常安裝，只是遇到 AV1 影片時會顯示說明。可以重新安裝一次，或把安裝紀錄提供給開發者。
- **VP8**：比較舊的格式，Mac 可能讀不了。
- 讀不了的影片，可以先用免費的 HandBrake 轉成 H.264 或 H.265 的 MP4 再拖進來。
- 想知道影片是哪種格式：在 Finder 對影片按右鍵 →「取得資訊」，看「更多資訊」裡的「編解碼器」（`vp09`＝VP9、`av01`＝AV1、`avc1`＝H.264、`hvc1`／`hev1`＝H.265）。

**Q：要選哪個 FPS？**
A：看你要在哪個螢幕上看，見[第 4 節](#4-fps-選項與裝置對照)的「怎麼選？」。不確定就用預設的 120。

**Q：選了比螢幕更高的 FPS（例如在 60Hz 螢幕上播 120 FPS）會怎樣？**
A：可以正常播放，只是螢幕每秒最多換 60 次畫面，多出來的畫面看不到，看起來和 60 FPS 差不多，檔案卻比較大。

**Q：出現「略過：這支影片已經是 xx FPS，不需要轉成 xx FPS」？**
A：影片本來就已經是目標幀率以上，不用再轉。想要更高的幀率，可以在下拉選單選更高的數字，把那一列再勾起來，按「開始轉檔」。

**Q：一次拖了 10 支，只想先轉其中幾支？**
A：按「全不選」，再勾你要的那幾支（連續的一段可以先勾第一支、按住 Shift 勾最後一支），然後按「開始轉檔」。沒勾的會留在清單上，之後再轉。

**Q：預估大小和實際轉好的檔案差很多？**
A：預估是用「這次設定的資料量 × 影片長度」算的。作者實測的那支只差約 2%，但影片內容不同，誤差可能也不同。若差很多（例如超過 1 成），可以到 GitHub 開 Issue 告訴我們（附上影片長度、解析度、輸出畫質和兩個數字）。

**Q：App 圖示外面多了一圈灰色的框？**
A：macOS 26 起，系統會把不符合新規格（圓角方形內不能有陰影、半透明或超出邊界的地方）的圖示放進一個灰色的框裡。新版已經改成符合規格的圖示（已在 macOS 27 上確認滿版）。更新後如果 Dock 上還是舊圖示，可以把 FrameBooster 從 Dock 移除再重新放上去；或重新開機一次，讓 macOS 重新讀取圖示。

**Q：轉好的影片在 iPhone 上看起來沒有比較順？**
A：可以試試：① 確認播放的是 `_120fps.mov` 那個檔案；② 確認手機的螢幕真的是 120Hz（iPhone 17e 是 60Hz）；③ 關掉「低耗電模式」；④ 用動作比較多的片段比較（靜態畫面本來就看不出差別）。

**Q：傳到 iPhone 後，影片中間一段變成慢動作？**
A：這是 iPhone「照片」把 120 FPS 影片當成慢動作的預設行為。新版轉出來的影片已經加上「正常速度播放」的標記；舊版轉的影片可以重新轉一次，或在「照片」按「編輯」→ 速度圖示 → 選「100%」。詳見[第 5 節](#5-傳到-iphone-或其他裝置播放)。

**Q：某些畫面有奇怪的殘影、變形或波紋？有的影片會、有的不會？**
A：補幀是用「猜」的，這是所有補幀工具共同的限制。同樣的設定，影片內容不同，結果就不同。可以先看波紋出現在哪裡：
- **在動得很快的東西輪廓周圍**（手、頭髮、互相遮住的東西）：AI 猜錯了。可以試試進階設定的「**動作太大時不補幀**」，那幾瞬間就不讓 AI 猜。詳見[使用與調整指南](docs/MOTION_TUNING.md)。
- **在細密的花紋上**（條紋衣服、百葉窗、LED 螢幕）：規律的圖案容易讓 AI 搞混，目前沒有好的解法。
- **一圈一圈的色帶，出現在平滑的大面積上**（天空、牆壁），連靜止的地方也有：比較可能是壓縮造成的，不是補幀的問題。可以試試把「輸出畫質」改成「高」。
- 補幀方式維持「精細」（預設）通常比「快速」好一些。

**Q：轉好的影片太大？**
A：在「進階設定」把「輸出畫質」改成「省空間」，檔案約為標準的 0.6 倍。或選比較低的目標幀率（例如 60）。

**Q：可以把轉好的影片統一放到一個資料夾嗎？**
A：可以，按「輸出位置」旁的「選擇資料夾…」。選過的資料夾會記住；如果那個資料夾後來被刪掉或改名，下次打開會自動改回「原影片旁邊」。

**Q：安裝時說找不到 Swift 編譯器／跳出「命令列開發者工具」？**
A：照畫面按「安裝」，裝好後再雙擊一次 `安裝.command`。

**Q：安裝失敗或自我測試沒有通過？**
A：資料夾裡的 `build/install_log.txt` 有完整紀錄，請提供給開發者（或在 GitHub 開 Issue）。

**Q：說「需要 Apple 晶片」或「需要 macOS 15.4 以上」？**
A：補幀用的是 Apple 從 macOS 15.4 開始內建的 AI，只能在 Apple 晶片的 Mac 上執行。請先到「系統設定 → 一般 → 軟體更新」更新 macOS。

**Q：可以轉成清單以外的 FPS（例如 90、165）嗎？**
A：視窗版只提供 60、120、144、240；命令列版本可以指定 1～240 的任何數字，見下一節。

---

## 12. 進階：命令列版本

安裝後，資料夾裡的 `build/frame-booster` 是命令列版本，適合批次處理或寫腳本。在 `frame-booster` 資料夾裡打開終端機：

```bash
build/frame-booster 影片.mp4                 # 轉成 120 FPS（放在原影片旁邊）
build/frame-booster --fast *.mov             # 補幀方式「快速」、一次轉很多支
build/frame-booster --quality compact 影片.mp4   # 輸出畫質「省空間」（high／standard／compact）
build/frame-booster --out-dir ~/Movies/120fps *.mov   # 轉好的影片放到指定資料夾
build/frame-booster --fps 60 影片.mp4        # 轉成 60 FPS（也可以 144、240，或 1～240 的任何數字）
build/frame-booster 影片.mp4 -o 輸出.mov     # 指定輸出檔名
build/frame-booster --info 影片.mov          # 只看影片資訊（解析度、幀率、畫面數）
build/frame-booster --version                # AV1 支援狀態（有沒有內建 dav1d、這台 Mac 有沒有 AV1 硬體）

# 動作太大時不補幀（和 App 進階設定一樣；詳細說明見 docs/MOTION_TUNING.md）
build/frame-booster --skip-motion normal 影片.mp4        # 打開，less／normal／more＝少跳過／適中／多跳過
build/frame-booster --analyze 影片.mp4                    # 動作分析報告：只分析、不轉檔，另存「原檔名_動作分析.csv」
build/frame-booster --fps 60 --motion-threshold 5 --mark-skipped 影片.mp4   # 自訂門檻＋標記版（被跳過的畫面有紅色小方塊）
```

**自己編譯與測試**（改了程式之後）：
```bash
bash scripts/build.sh      # 編譯到 build/
bash scripts/selftest.sh   # 用測試影片轉成 60、120、144 FPS（以及 120 快速）並檢查結果、印出各花幾秒；再試轉 VP9、AV1 影片、試用「動作太大時不補幀」
```

程式怎麼運作見 [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)。

---

## 13. 專案裡有哪些檔案

```text
frame-booster/
├── 安裝.command          ← 雙擊安裝（編譯＋自我測試＋放進「應用程式」）
├── 解除安裝.command      ← 雙擊移除
├── Sources/
│   ├── Converter.swift   ← 核心：讀影片、請 AI 補幀、寫出新影片（開頭有白話說明）
│   ├── Motion.swift      ← 「動作太大時不補幀」：量動作分數、分析報告、標記版的紅色小方塊
│   ├── AV1.swift         ← 讀出一張張畫面：一般影片用 Apple 解碼，AV1 在 M1／M2 上用內建的 dav1d
│   ├── CAV1/             ← 和 dav1d 之間的 C 語言轉接頭（fb_av1.c）
│   ├── App/App.swift     ← 視窗版：拖放、排隊、進度條
│   ├── App/FPSPresets.swift ← 目標幀率選項（60／120／144／240）與各自適合的裝置清單
│   └── CLI/main.swift    ← 命令列版
├── Resources/Info.plist  ← App 的基本資料（名稱、版本、可以接受拖放影片）
├── assets/AppIcon.iconset ← App 圖示
├── scripts/
│   ├── build.sh          ← 編譯（安裝檔會呼叫它）
│   ├── build_dav1d.sh    ← 編譯內建的 AV1 解碼器 dav1d（build.sh 會呼叫它）
│   ├── selftest.sh       ← 自我測試（安裝檔會呼叫它）
│   ├── git-hooks/        ← 開發用：commit／push 前的自動檢查
│   └── docs/             ← 開發用：產生示意圖（make_mockups.py）和 App 圖示（make_icon.py）
├── test/sample_30fps.mp4 ← 自我測試用的 4 秒測試影片（電腦產生的測試畫面＋嗶聲）
├── test/sample_vp9.mp4   ← 自我測試用的 2 秒 VP9 格式測試影片（確認讀不讀得了 VP9）
├── test/sample_av1.mp4   ← 自我測試用的 2 秒 AV1 格式測試影片（確認讀不讀得了 AV1）
├── third_party/dav1d/    ← 開源的 AV1 解碼器 dav1d 1.5.5 的原始碼（BSD 授權，不是 FrameBooster 寫的）
├── THIRD_PARTY_NOTICES.md ← 第三方元件的授權聲明
├── docs/
│   ├── ARCHITECTURE.md   ← 給想學程式的人：架構圖、流程圖、補幀怎麼算、用到哪些技術
│   ├── MOTION_TUNING.md  ← 「動作太大時不補幀」使用與調整指南（怎麼和 App 設定搭配）
│   ├── RESOURCES.md      ← 相關工具與參考資料
│   └── images/           ← README 用的圖（目前都是示意圖）
├── CHANGELOG.md          ← 每次更新改了什麼
├── CLAUDE.md             ← 給 AI 助理的協作守則
└── LICENSE               ← 授權條款
```

安裝後還會多一個 `build/` 資料夾（編譯出來的程式、安裝紀錄），不會上傳到 GitHub。

**想學程式？** 先看 [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) 的架構圖，再從 `Sources/Converter.swift` 開頭的說明和 `FrameGenerator`（決定每一格放什麼畫面）開始看。

---

## 14. 授權與致謝

- 授權：[MIT License](LICENSE)。可以自由使用、修改、散布，請保留版權聲明。
- 補幀技術：Apple macOS 內建的 VideoToolbox「影格率轉換」（VTFrameProcessor）。
- AV1 解碼：[dav1d](https://code.videolan.org/videolan/dav1d)（© VideoLAN and dav1d authors，BSD 2-Clause 授權），授權全文見 [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)。
- FrameBooster 程式與文件：Webber Huang × Claude（2026）。
- 相關工具與延伸閱讀：[`docs/RESOURCES.md`](docs/RESOURCES.md)。
