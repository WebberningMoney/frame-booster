# FrameBooster 是怎麼組成的

> 給想看懂、修改程式，或想藉這個專案學 Swift／macOS 影片處理的人。一般使用者請看 [README](../README.md)。
> 下面的圖用 [Mermaid](https://mermaid.js.org/) 寫成，GitHub 會直接顯示成圖；改程式時直接改文字即可。

## 目錄

1. [一張圖看懂](#1-一張圖看懂)
2. [用到哪些技術](#2-用到哪些技術)
3. [程式模組與關係](#3-程式模組與關係)
4. [一次轉檔的完整經過（時序圖）](#4-一次轉檔的完整經過時序圖)
5. [補幀怎麼算：時間格線](#5-補幀怎麼算時間格線)
6. [誰在哪條工作線上跑（並行模型）](#6-誰在哪條工作線上跑並行模型)
7. [Apple 的 AI 補幀（VTFrameProcessor）](#7-apple-的-ai-補幀vtframeprocessor)
8. [色彩、HDR、聲音、輸出設定](#8-色彩hdr聲音輸出設定)
9. [安裝與建置流程](#9-安裝與建置流程)
10. [檔案一覽](#10-檔案一覽)
11. [設計決定](#11-設計決定)
12. [想學程式：建議的閱讀順序](#12-想學程式建議的閱讀順序)
13. [只能在真的 Mac 上驗證的事](#13-只能在真的-mac-上驗證的事)

---

## 1. 一張圖看懂

```mermaid
flowchart LR
    U(["使用者<br/>拖放影片／選目標幀率"]) --> UI["視窗版 App<br/>App.swift"]
    U2(["進階使用者<br/>終端機"]) --> CLI["命令列版<br/>CLI/main.swift"]
    UI --> C
    CLI --> C
    subgraph C["FrameRateConverter（Converter.swift）"]
        direction LR
        R["AVAssetReader<br/>讀出影片資料"] --> S{"影片來源<br/>AV1.swift"}
        S -- "一般影片／有 AV1 硬體" --> AD["Apple 解碼器"] --> G["FrameGenerator<br/>排時間格線"]
        S -- "AV1 且沒有 AV1 硬體<br/>（M1／M2）" --> DV["dav1d<br/>內建的開源 AV1 解碼器"] --> G
        G -- "落在格子上" --> W
        G -- "在兩格之間" --> AI["VTFrameProcessor<br/>Apple AI 補幀"]
        G -. "選用：先量動作分數<br/>太大就不補" .-> M["MotionAnalyzer<br/>Apple 動作追蹤（光流）"]
        AI --> W["AVAssetWriter<br/>HEVC 壓縮"]
        R -. "聲音原封不動" .-> W
    end
    IN[("原影片<br/>.mov／.mp4<br/>（只讀，不修改）")] --> R
    W --> OUT[("原檔名_120fps.mov")]
```

除了 AV1 解碼器 **dav1d**（開源、BSD 授權，原始碼放在 `third_party/dav1d`，安裝時編譯）以外，全部用 macOS 內建的框架；**不連網**。

---

## 2. 用到哪些技術

| 技術 | 是什麼 | 在這個專案用來做什麼 | 在哪裡 |
|---|---|---|---|
| **Swift 5**（語言模式） | Apple 的程式語言 | 全部程式 | `Sources/` |
| **SwiftUI** | Apple 用「描述畫面長怎樣」來寫介面的框架 | 視窗、下拉選單、進度條、拖放 | `App.swift` |
| **AppKit** | macOS 傳統的介面框架 | 開檔視窗（`NSOpenPanel`）、在 Finder 中顯示（`NSWorkspace`）、Dock 拖放（`NSApplicationDelegate`） | `App.swift` |
| **AVFoundation** | Apple 的影音框架 | 讀影片（`AVAssetReader`）、寫影片（`AVAssetWriter`）、讀資訊（`AVURLAsset`） | `Converter.swift` |
| **VideoToolbox** | 底層的影片硬體加速框架 | **AI 補幀**（`VTFrameProcessor`）、**動作追蹤**（光流，`VTOpticalFlowConfiguration`，「動作太大時不補幀」用）、畫面格式複製與縮小（`VTPixelTransferSession`）、HEVC 硬體編碼、打開內建的 VP9 解碼器（`VTRegisterSupplementalVideoDecoderIfAvailable`） | `Converter.swift`、`Motion.swift` |
| **CoreVideo**／**CoreMedia** | 畫面記憶體與時間的基本型別 | 畫面記憶體池（`CVPixelBufferPool`、IOSurface）、精確時間（`CMTime`）、讀取原始影片資料（`CMBlockBuffer`） | `Converter.swift`、`AV1.swift` |
| **dav1d**（C 語言） | VideoLAN 開發的開源 AV1 解碼器 | 在沒有 AV1 硬體的 Mac（M1、M2）上解碼 AV1 影片；Apple 晶片用它內建的 NEON 加速組合語言 | `third_party/dav1d`、`scripts/build_dav1d.sh` |
| **C 語言轉接頭**＋**Clang module map** | 讓 Swift 呼叫 C 程式的方法 | `fb_av1.c` 把 dav1d 包成幾個簡單函式，也負責把畫面轉成 NV12／P010；`module.modulemap` 讓 Swift 可以 `import CAV1` | `Sources/CAV1/` |
| **UserDefaults** | macOS 的 App 偏好設定 | 記住使用者選的輸出資料夾 | `App.swift` |
| **Swift Concurrency** | `async`／`await` 非同步寫法 | 讀影片資訊、整個轉檔流程、等寫入完成 | `run()`、`App.swift` |
| **GCD**（Grand Central Dispatch） | 傳統的多工作線工具 | 影像／聲音各自一條工作線、等待 AI 算完（`DispatchSemaphore`）、等全部寫完（`DispatchGroup`） | `run()`、`FrameGenerator` |
| **swiftc**＋**clang**＋**Bash** | 命令列編譯器與腳本 | 不用 Xcode 專案就能編譯（包含不用 meson／ninja 就編譯 dav1d）、自我測試、安裝 | `scripts/`、`安裝.command` |
| **codesign**、**iconutil** | macOS 內建工具 | 本機簽章、產生 App 圖示 | `scripts/build.sh` |
| **git hooks** | commit／push 前自動執行的檢查 | 確認作者、沒有簽章、改程式有改文件 | `scripts/git-hooks/` |
| **Python**＋**Playwright**／**Pillow** | 開發用的小工具 | 產生示意圖、App 圖示（使用者不需要） | `scripts/docs/` |

---

## 3. 程式模組與關係

```mermaid
classDiagram
    direction LR
    class FrameBoosterApp {
        視窗程式進入點 @main
    }
    class ContentView {
        拖放區、目標幀率下拉選單、輸出位置
        進階設定（補幀方式、輸出畫質、動作太大時不補幀）
        開始轉檔（已勾選 N 支）／取消轉檔按鈕
        全選／全不選
        工作清單（勾選框、進度、預估剩餘時間、預估大小、移除）
    }
    class JobQueue {
        jobs: [Job]
        targetFPS / highQuality / outputQuality
        skipBigMotion / motionLevel（不記住）
        outputDirectory（記在偏好設定）
        add：加入影片（等待中、預設勾選，背景讀大小資訊）
        setChecked：勾選／取消（Shift 連選一整段）
        setAllChecked：全選／全不選
        startRound：把勾選的影片套用設定、排隊
        startNext：開始下一支
        cancelRound：取消這一輪
        remove：從清單移除
    }
    class Job {
        input: URL
        isChecked：有沒有勾選
        basics：VideoBasics（算預估大小用）
        settings：JobSettings（按開始時填入）
        status：等待中→排隊中→轉檔中→完成…
        isSelectable：等待中或已結束才能勾
        progress / remaining / output
        skippedPairs：幾處動作太大沒補幀
    }
    class VideoBasics {
        長度、幀率、尺寸、資料量、檔案大小
        wouldSkip：會不會被略過
        estimatedBytes：預估轉好後的大小
    }
    class JobSettings {
        targetFPS / highQuality
        outputQuality / outputDirectory
        motionSkip（nil＝關閉）
    }
    class FPSPreset {
        fps: 60/120/144/240
        shortDevices（選單上）
        fullDevices（滑鼠停留）
    }
    class CLI_main {
        讀參數、顯示進度
        --fps --fast --quality
        --out-dir -o --info
        --skip-motion --motion-threshold
        --mark-skipped --analyze
    }
    class FrameRateConverter {
        run：轉檔，回傳輸出檔（async）
        cancel：取消
        info：讀影片資訊 → VideoInfo
        basics：快速讀大小資訊 → VideoBasics
        videoBitrate：位元率公式（轉檔和預估共用）
    }
    class ConvertOptions {
        targetFPS
        highQuality（補幀方式：精細／快速）
        outputQuality
        outputDirectory
        maxInterpolationGap
        outputURL（命令列 -o）
        motionThreshold（nil＝關閉）
        markSkipped（標記版）
    }
    class MotionSkipLevel {
        less / normal / more
        少跳過／適中／多跳過
        threshold：8／5／3（暫定）
    }
    class MotionAnalyzer {
        縮小畫面（長邊 640）
        score：Apple 光流 → 動作分數
    }
    class MotionReport {
        analyze：只分析、不轉檔
        每 0.5 秒的最大分數、CSV
    }
    class SkipMarker {
        draw：四個角落畫紅色小方塊
    }
    class DecodedFrameSource {
        <<protocol>>
        nextFrame：下一張解好的畫面＋時間
    }
    class SystemFrameSource {
        Apple 解碼（AVAssetReader 直接給畫面）
    }
    class Dav1dFrameSource {
        讀出 AV1 原始資料 → dav1d 解碼
        轉成 NV12／P010、標上色彩
    }
    class AV1Support {
        usesBuiltInDecoder：AV1 且沒有 AV1 硬體？
        makeSource：選 Apple 或 dav1d
        isBuiltIn：這次安裝有沒有內建 dav1d
    }
    class fb_av1_c {
        C 語言轉接頭
        open／push／next／close
        copy_to_biplanar
    }
    class OutputQuality {
        high / standard / compact
        bitrateMultiplier：1.5／1／0.6
        minimumBitrate
    }
    class ConvertError {
        message
        isSkip（略過，不是錯誤）
    }
    class FrameGenerator {
        prime：讀第一張、定時間起點
        next：交出下一張畫面＋時間
        pump：讀一張原始畫面、排格子
        interpolate：請 AI 補幀
        動作太大時重複前一張（選用）
    }
    FrameBoosterApp --> ContentView
    ContentView --> JobQueue
    ContentView ..> FPSPreset : 選項與裝置清單
    JobQueue "1" o-- "*" Job
    Job ..> JobSettings
    Job ..> VideoBasics
    VideoBasics ..> FrameRateConverter : 用同一個 videoBitrate
    JobQueue --> FrameRateConverter : 一次一支
    CLI_main --> FrameRateConverter
    FrameRateConverter ..> ConvertOptions
    ConvertOptions ..> OutputQuality
    FrameRateConverter ..> ConvertError
    FrameRateConverter *-- FrameGenerator
    FrameGenerator o-- MotionAnalyzer : 選用
    FrameGenerator ..> SkipMarker : 標記版
    ConvertOptions ..> MotionSkipLevel
    CLI_main ..> MotionReport : --analyze
    MotionReport --> MotionAnalyzer
    FrameGenerator --> DecodedFrameSource : 讀畫面
    MotionReport --> DecodedFrameSource
    DecodedFrameSource <|.. SystemFrameSource
    DecodedFrameSource <|.. Dav1dFrameSource
    AV1Support ..> DecodedFrameSource : 建立
    Dav1dFrameSource --> fb_av1_c
```

- **畫面層**（`App.swift`、`FPSPresets.swift`、`CLI/main.swift`）只負責「收集設定、排隊、顯示進度」。
- **核心層**（`Converter.swift`、`Motion.swift`、`AV1.swift`）不知道畫面長怎樣，所以視窗版和命令列版共用同一份轉檔程式。
- **讀畫面**統一透過 `DecodedFrameSource`：補幀和動作分析不需要知道畫面是 Apple 解的還是 dav1d 解的。

---

## 4. 一次轉檔的完整經過（時序圖）

```mermaid
sequenceDiagram
    autonumber
    actor 使用者
    participant UI as ContentView／JobQueue
    participant C as FrameRateConverter
    participant R as AVAssetReader
    participant G as FrameGenerator
    participant AI as VTFrameProcessor
    participant W as AVAssetWriter

    使用者->>UI: 拖入影片
    UI->>UI: 建立 Job（等待中、預設勾選）
    UI->>C: basics()（背景讀長度、資料量）
    C-->>UI: VideoBasics → 每列顯示預估大小
    使用者->>UI: 勾選要轉的影片、選好設定，按「開始轉檔」
    UI->>UI: 把當下的設定（幀率、補幀方式、輸出畫質、輸出位置）套用到勾選的 Job（排隊中、自動取消勾選）
    UI->>C: run()（背景執行）
    C->>C: 讀影片資訊（尺寸、幀率、色彩、聲音軌）
    alt 影片已經是目標幀率以上
        C-->>UI: ConvertError(isSkip)
        UI-->>使用者: 顯示「略過」
    end
    C->>AI: startSession（解析度、品質／速度）
    C->>R: startReading
    C->>W: startWriting
    C->>G: prime()：讀第一張，定出時間起點
    C->>W: startSession(第一張的時間)
    loop 寫入器說「還吃得下」
        W->>G: next()
        G->>R: copyNextSampleBuffer（下一張原始畫面）
        G->>G: 算出兩張之間有哪些格子、各自的位置比例
        G->>AI: process（a、b、位置比例）
        AI-->>G: 補出的畫面
        G-->>W: 依時間順序交出畫面
        C-->>UI: 進度 %（畫面算出預估剩餘時間）
    end
    Note over R,W: 聲音在另一條工作線同時複製
    C->>W: endSession、finishWriting
    C-->>UI: 輸出檔 URL
    UI-->>使用者: 完成，「在 Finder 中顯示」
```

失敗或取消時：停止讀取、取消寫入、**只刪除這次做到一半的輸出檔**，原影片不受影響。

---

## 5. 補幀怎麼算：時間格線

![30 FPS 補成 120 FPS 的示意圖](images/frames-30-to-120.png)

輸出影片有一條固定的時間格線：**每 1／目標幀率 秒一格**，第 0 格對齊第一張原始畫面的時間。

每讀到一張新的原始畫面 **b**，就處理「上一張 **a** 到 b 之間」的格子：

```mermaid
flowchart TD
    S["讀到新的原始畫面 b"] --> Q1{"b 和上一張 a<br/>的時間差 ≤ 0？"}
    Q1 -- "是（重複或倒退）" --> SKIP["略過 b"]
    Q1 -- "否" --> FIND["找出落在 [a, b) 之間的格子<br/>位置比例 =（格子時間 − a）÷（b − a）"]
    FIND --> Q2{"a、b 相隔<br/>超過 0.5 秒？"}
    Q2 -- "是（例如螢幕錄影停住）" --> HOLD["所有格子都放 a 的原圖"]
    Q2 -- "否" --> QM{"有打開「動作太大時不補幀」<br/>而且 a→b 動作分數超過門檻？"}
    QM -- "是" --> HOLD2["中間的格子都放 a 的原圖<br/>（標記版：加紅色小方塊）"]
    QM -- "否" --> EACH["每個格子"]
    EACH --> Q3{"位置比例 < 0.002？"}
    Q3 -- "是" --> ORIG["放 a 的原圖"]
    Q3 -- "否" --> AI["一次交給 AI，<br/>補出所有中間格子"]
```

「動作太大時不補幀」預設關閉；打開時才會多量一次動作分數（見[第 7 節](#動作太大時不補幀motionswift)）。

**例 1：30 → 120 FPS**（剛好 4 倍）：每兩張之間有 4 格，位置比例是 0（原圖）、0.25、0.5、0.75（AI 補）。

**例 2：30 → 144 FPS**（4.8 倍，不是整數倍）：格子和原始畫面的時間大多對不齊，所以大部分格子都由 AI 補：

| 輸出第幾格 | 時間（毫秒） | 在哪兩張之間 | 位置比例 | 來源 |
|---|---|---|---|---|
| 0 | 0.00 | 1–2 | 0.000 | 原圖 |
| 1 | 6.94 | 1–2 | 0.208 | AI |
| 2 | 13.89 | 1–2 | 0.417 | AI |
| 3 | 20.83 | 1–2 | 0.625 | AI |
| 4 | 27.78 | 1–2 | 0.833 | AI |
| 5 | 34.72 | 2–3 | 0.042 | AI（非常接近原圖 2） |
| 6 | 41.67 | 2–3 | 0.250 | AI |
| … | … | … | … | … |
| 12 | 83.33 | 3–4 | 0.500 | AI |

每 5 張原始畫面（1/6 秒）才會有一格剛好對齊原圖。用「時間」而不是「第幾張」來算，所以：

- 29.97 FPS、或幀率忽快忽慢（手機在暗處常這樣）的影片，也會對齊到正確的時間。
- 最後一張原始畫面後面沒有下一張可以補，就讓它停留原本的長度。

---

## 6. 誰在哪條工作線上跑（並行模型）

```mermaid
flowchart LR
    subgraph MAIN["主執行緒（@MainActor）"]
        UI["SwiftUI 畫面<br/>JobQueue 狀態"]
    end
    subgraph TASK["背景 Task.detached"]
        RUN["FrameRateConverter.run()<br/>準備、收尾"]
    end
    subgraph VQ["videoQueue（序列）"]
        GEN["FrameGenerator.next()"] --> SEM["process(…) 後用<br/>DispatchSemaphore 等 AI 算完"]
        SEM --> APP["adaptor.append(畫面)"]
    end
    subgraph AQ["audio queue（每個聲音軌一條）"]
        AUD["copyNextSampleBuffer → append"]
    end
    UI -- "加入工作" --> RUN
    RUN -- "requestMediaDataWhenReady" --> VQ
    RUN -- "requestMediaDataWhenReady" --> AQ
    VQ -- "DispatchGroup：影像寫完" --> RUN
    AQ -- "DispatchGroup：聲音寫完（最多等 2 分鐘）" --> RUN
    VQ -. "進度（DispatchQueue.main.async）" .-> UI
```

- `FrameGenerator`（以及「動作太大時不補幀」用的 `MotionAnalyzer`）只在 `videoQueue` 上使用，所以不需要上鎖。
- 影像和聲音**同時**寫入：`AVAssetWriter` 會把兩者交錯存放，如果先寫完影像再寫聲音，寫入器可能會卡住等聲音。
- 錯誤用 `FirstError`（有上鎖）記住第一個發生的錯誤；寫入器出錯時，聲音最多等 5 秒就放棄，避免整個程式卡死。

---

## 7. Apple 的 AI 補幀（VTFrameProcessor）

- macOS 15.4 起提供，在 WWDC25 的〈Enhance your app with machine-learning-based video effects〉介紹。
- 用法：`startSession(configuration:)` 開始 → 每一對畫面呼叫一次 `process(parameters:completionHandler:)` → `endSession()`。
- `VTFrameRateConversionConfiguration`：設定解析度、品質優先（`.quality`）或速度優先（`.normal`）。
- `VTFrameRateConversionParameters`：來源畫面 a、下一張 b、要補的位置比例（`interpolationPhase`）、裝結果的空白畫面。一次可以要很多張（例如 240 FPS 時每兩張之間補 7 張）。
- 連續處理時用 `.sequential` 模式（引擎可以沿用上一輪算好的動作資訊）；中間有跳過時改用 `.random`。
- 引擎對記憶體格式有要求（`sourcePixelBufferAttributes`），所以解碼出來的畫面會先用 `VTPixelTransferSession` 複製到符合要求的記憶體。
- 新舊 SDK 的 Swift 介面略有不同（例如 `isSupported`／`processorSupported`），程式用 `#if compiler(>=6.2)` 兩邊都支援。

### 動作太大時不補幀（Motion.swift）

進階設定的選用功能，預設關閉。使用說明和調整方法見 [`MOTION_TUNING.md`](MOTION_TUNING.md)。

- **為什麼需要**：AI 在「某個東西自己動得很猛」的地方容易猜錯，輪廓周圍出現波紋。這是 Apple 引擎的限制，引擎本身沒有可以調的參數，所以改成「先量，太猛就不讓它猜」。
- **怎麼量**：同一套 `VTFrameProcessor`，換成 `VTOpticalFlowConfiguration`／`VTOpticalFlowParameters`（光流），在**另一個**工作階段執行。為了快，先用 `VTPixelTransferSession` 把畫面縮小到長邊 640 像素。
- **動作分數**：
  1. 往前光流每隔一格取樣。
  2. x、y 各取中位數，當成「整個畫面一起移動」（手持晃動、平移），先扣掉。
  3. 剩下的移動距離取第 99 百分位。
  4. 換算成「畫面長邊的百分之幾」，和解析度無關。
- **門檻**：`MotionSkipLevel` 的三段（少跳過 8／適中 5／多跳過 3）是暫定值，要用真的影片調整，修改紀錄在 `MOTION_TUNING.md`。命令列可以用 `--motion-threshold` 直接指定數字試轉。
- **輔助工具**（命令列）：
  - `--analyze`（`MotionReport`）：只分析、不轉檔，每 0.5 秒列出最大分數，存成 CSV。
  - `--mark-skipped`（`SkipMarker`）：在被跳過的畫面四個角落畫紅色小方塊。直拍影片播放時會旋轉，所以四個角都畫。
- **沒有共用光流**：補幀仍用 `usePrecomputedFlow: false`，等於動作算了兩次，但分析用的是縮小的畫面。之後若太慢，再評估把光流直接交給補幀引擎。

---

## 8. 色彩、HDR、聲音、輸出設定

**可以讀哪些影片**

- 由 AVFoundation 讀取：`.mov`、`.mp4`、`.m4v` 裡的 H.264、HEVC 等 Apple 支援的格式。
- **VP9**（網站下載的 .mp4 常見）：macOS 有內建 VP9 解碼器，但預設沒有啟用，要先呼叫 `VTRegisterSupplementalVideoDecoderIfAvailable(kCMVideoCodecType_VP9)`（Safari、Firefox、FFmpeg 也是這樣做）。程式在讀影片前都會先呼叫一次。打開後 `AVAssetReader` 就能直接讀 VP9 的 .mp4（已在 M2 Pro、macOS 27 上確認）。
- **AV1**：M3 以後的 Mac 有 AV1 硬體解碼，直接用 Apple 的。M1／M2 沒有，macOS 也沒有提供 AV1 軟體解碼給 App 用，所以改用內建的 dav1d（`AV1.swift`）：
  1. `AVAssetReaderTrackOutput(outputSettings: nil)`：不解碼，只從 .mp4／.mov 讀出原本的 AV1 資料。
  2. 先把 MP4 `av1C` 設定裡的序列標頭送進 dav1d，再一個 sample 一個 sample 送。
  3. 解好的畫面由 `fb_av1.c` 複製成 NV12（8-bit）或 P010（10-bit，數值放在 16-bit 的高 10 位）。
  4. 依 AV1 序列標頭的色彩代號標上 Apple 的色彩標記（BT.709／BT.2020、PQ／HLG…）。
  - 10-bit AV1 會維持 10-bit 輸出，判斷依據是 `av1C` 的 high_bitdepth。
- 讀不了時（例如 VP8，或這次安裝沒有內建 dav1d 的 AV1），用 `webCodecName`／`AV1Support.notBuiltInMessage` 顯示白話的錯誤訊息和處理方法。

**色彩與 HDR**

- 讀取原始影片的色彩標記（色域、轉換曲線、矩陣）。
- 是 HDR（HLG 或 PQ）或 10-bit 影片 → 用 10-bit 處理，輸出 HEVC Main10，並標上原本的色彩標記，iPhone 會當 HDR 播放。
- 一般影片 → 8-bit。色彩標記如果寫入器不接受，就不標（避免整個轉檔失敗）。

**聲音**

- 能原封不動複製就直接複製（不重新壓縮，音質不變）。
- 格式放不進 `.mov` 時，才重新壓成 AAC 立體聲（48 kHz、256 kbps）。

**輸出設定**

| 項目 | 設定 | 原因 |
|---|---|---|
| 容器 | `.mov` | Apple 裝置原生支援，可以裝的聲音格式比 `.mp4` 多 |
| 影像編碼 | HEVC（H.265），硬體編碼 | 檔案小、Apple 裝置都能硬體解碼 |
| 位元率（`videoBitrate`） | 原檔 ×（畫面倍數 ÷ 2，最少 1.5）× 輸出畫質倍數（高 1.5／標準 1／省空間 0.6）；最低 8／6／3 Mbps、最高 300 Mbps | 補出來的畫面和前後很像，很好壓縮，不需要跟畫面數等比例增加。倍數還沒有在實機上調校過。畫面上的「預估大小」也用同一個公式：（影像位元率＋聲音位元率）× 長度 ÷ 8 |
| 關鍵畫面間隔 | 每 2 秒一張 | 拖動進度條時反應比較快 |
| 播放標記 | QuickTime 影片資訊 `com.apple.quicktime.full-frame-rate-playback-intent` = 1（`AVMetadataKey.quickTimeMetadataKeyFullFrameRatePlaybackIntent`，iOS 18／macOS 15 起） | 沒有這個標記時，iPhone「照片」和 QuickTime Player 會把 120 FPS 以上的影片當慢動作、中間放慢播放。已在 iPhone 17 Pro 上確認加了標記後會用正常速度播放 |
| 方向 | 沿用原檔的旋轉設定 | 直拍的手機影片不會變橫的 |
| 位置與檔名 | 原影片旁邊或選定的資料夾；`原檔名_<幀率>fps.mov`，重複時加「 2」「 3」… | 絕不覆蓋任何檔案；輸出檔和原影片是同一個檔案時直接拒絕 |

---

## 9. 安裝與建置流程

```mermaid
flowchart TD
    A["雙擊 安裝.command"] --> B{"Apple 晶片？<br/>macOS ≥ 15.4？"}
    B -- "否" --> X1["說明原因並停止"]
    B -- "是" --> C["scripts/build.sh"]
    C --> C1{"有 Swift 編譯器？"}
    C1 -- "否" --> X2["跳出「命令列開發者工具」安裝視窗<br/>裝好後再雙擊一次"]
    C1 -- "是" --> CD["scripts/build_dav1d.sh<br/>編譯內建的 AV1 解碼器 dav1d<br/>（加速版 → 失敗改一般 C 版本；編過就沿用）"]
    CD --> CDQ{"dav1d 和 AV1 程式<br/>編譯成功？"}
    CDQ -- "是（含 AV1）" --> C2["swiftc 編譯命令列版<br/>build/frame-booster"]
    CDQ -- "否" --> C2N["改編不含 AV1 的版本<br/>（安裝照常繼續）"] --> C2
    C2 --> C3["swiftc 編譯視窗版<br/>（在系統暫存資料夾組裝）"]
    C3 --> C4["iconutil 產生圖示<br/>清掉擴充屬性、codesign 本機簽章<br/>再搬回 build/FrameBooster.app"]
    C4 --> D["scripts/selftest.sh<br/>測試影片轉成 60、120、144 FPS<br/>以及 120 FPS 快速，印出各花幾秒<br/>（再試轉 VP9、AV1 影片，只報告結果）"]
    D --> D1{"畫面數、幀率、聲音、<br/>播放標記都正確？"}
    D1 -- "否" --> X3["不安裝，<br/>保留 build/install_log.txt"]
    D1 -- "是" --> E["複製到「應用程式」並打開"]
```

---

## 10. 檔案一覽

| 檔案 | 負責什麼 |
|---|---|
| `Sources/Converter.swift` | 核心。`FrameRateConverter` 負責整個轉檔流程；`FrameGenerator` 決定每一格放什麼畫面；`VideoInfo` 讀影片資訊；`VideoBasics` 算預估大小；`ConvertError` 區分「錯誤」和「略過」 |
| `Sources/Motion.swift` | 「動作太大時不補幀」：`MotionSkipLevel`（三段門檻）、`MotionAnalyzer`（光流→動作分數）、`MotionReport`（分析報告、CSV）、`SkipMarker`（標記版的紅色小方塊） |
| `Sources/AV1.swift` | 讀畫面：`DecodedFrameSource`（共同介面）、`SystemFrameSource`（Apple 解碼）、`Dav1dFrameSource`（內建 dav1d）、`AV1Support`（判斷要用哪一個、`av1C` 設定、說明文字） |
| `Sources/CAV1/fb_av1.c`／`.h`／`module.modulemap` | C 語言轉接頭：包裝 dav1d 的送資料、取畫面，以及轉成 NV12／P010；讓 Swift 可以 `import CAV1` |
| `third_party/dav1d/` | dav1d 1.5.5 原始碼（只保留 Apple 晶片需要的部分，程式碼未修改；BSD 授權）。來源與更新方法見裡面的 `FRAMEBOOSTER.md` |
| `THIRD_PARTY_NOTICES.md` | 第三方元件（dav1d）的授權聲明 |
| `Sources/App/App.swift` | 視窗版（SwiftUI）：拖放、勾選（Shift 連選、全選）、排隊、目標幀率下拉選單、輸出位置、進階設定、進度條、預估剩餘時間與大小 |
| `Sources/App/FPSPresets.swift` | 目標幀率選項（60／120／144／240）與各自適合的裝置清單（選單文字、滑鼠停留說明） |
| `Sources/CLI/main.swift` | 命令列版：讀參數、顯示進度、`--info`、`--analyze`（動作分析報告）、`--version`（AV1 支援狀態） |
| `Resources/Info.plist` | App 的名稱、版本、最低系統版本（15.4）、圖示、可以接受拖放影片 |
| `assets/AppIcon.iconset` | 圖示原始圖片，編譯時用 `iconutil` 組成 `.icns` |
| `scripts/build.sh` | 先呼叫 `build_dav1d.sh`、編譯 C 轉接頭；再用 `swiftc` 編譯兩個程式到 `build/`（AV1 部分失敗時自動改編不含 AV1 的版本），並做本機簽章（ad-hoc）；App 先在系統暫存資料夾組裝、簽章再搬回來 |
| `scripts/build_dav1d.sh` | 不用 meson／ninja，直接用 clang 照 dav1d 官方檔案清單編譯成 `build/dav1d/libdav1d.a`：先做和 meson 一樣的編譯器功能檢查、產生 `config.h`，先試 Apple 晶片加速版，失敗改一般 C 版本；版本沒變就沿用 |
| `scripts/selftest.sh` | 轉換 `test/sample_30fps.mp4` 成 60、120、144 FPS（以及 120 FPS 快速），檢查畫面數、幀率、聲音、「正常速度播放」標記，最後印出各花幾秒；再試轉 `test/sample_vp9.mp4`、`test/sample_av1.mp4`，並試用「動作太大時不補幀」、標記版、分析報告，只報告結果（不影響安裝） |
| `docs/MOTION_TUNING.md` | 「動作太大時不補幀」使用與調整指南、門檻修改紀錄 |
| `scripts/docs/make_mockups.py` | 產生 README 的示意圖（`docs/images/`） |
| `scripts/docs/make_icon.py` | 產生 App 圖示原始圖片（符合 macOS 26 的圓角方形規格） |
| `scripts/git-hooks/` | commit／push 前的自動檢查 |
| `安裝.command` | 檢查電腦 → 編譯 → 自我測試 → 複製到「應用程式」 |
| `解除安裝.command` | 確認後從「應用程式」移除 App |

為什麼不用 Xcode 專案：用 `swiftc` 直接編譯，只需要免費的「命令列開發者工具」，不用安裝好幾 GB 的 Xcode，專案檔也比較單純。

---

## 11. 設計決定

| 決定 | 原因 |
|---|---|
| 用 Apple 內建 AI，不用 RIFE 等開源模型 | 不用下載模型、不用 Python 環境，直接用 Apple 晶片的神經網路引擎；Apple 也在 Compressor 用機器學習做 60／90／120 fps 的影格重定時 |
| 目標幀率只放 60／120／144／240 | 涵蓋一般螢幕、Apple 與 Android 旗艦、電競裝置；165、185 等少見的數字用 144 就很順，選單保持簡單。命令列版仍可指定任意數字 |
| 要按「開始轉檔」才開始 | 擁有者回饋：拖進來就馬上轉，來不及改設定或拿掉拖錯的影片 |
| 設定在「按開始時」套用到整輪 | 拖完再調設定也來得及，最直覺；轉檔中改設定會用在下一輪。同一支影片要兩種版本就分兩輪 |
| 轉檔中新加入的影片要再按一次開始 | 擁有者的選擇：避免不小心用了不對的設定。新加入的會停在「等待中」，畫面上會提示 |
| 用勾選框決定這一輪轉哪些 | 擁有者回饋：想從清單挑第 1～5 支或第 1、2、4 支，用同一組設定轉。新加入的預設勾選（最常見是全部都要轉）；Shift 連選和全選／全不選讓多支影片也好操作。用勾選框而不是 macOS 清單的選取（反白），是因為勾選狀態看得清楚、點別的地方也不會不見 |
| 按開始後自動取消勾選 | 勾選框代表「下一輪要轉的」，這樣轉完後清單上不會殘留勾選，下一輪只要勾新的就好 |
| 已結束的影片可以再勾起來重轉 | 方便同一支影片再轉一個不同幀率或畫質的版本；輸出檔名重複時自動加編號，不會蓋掉之前的 |
| 每列顯示預估大小，且和實際壓縮共用 `videoBitrate` | 讓使用者先知道要準備多少空間；共用同一個公式，改了壓縮設定時預估也會一起改，不會兩邊對不上。硬體編碼器大致會照設定的位元率壓，實測一支 720p 影片實際比預估多約 2%（可能是檔案格式本身的資料），所以畫面上寫「實際大小可能略有出入」 |
| 圖示：圓角方形內完全不透明、沒有陰影、沒有超出邊界 | macOS 26 起，系統會把不合規格的圖示（有超出圓角方形的像素、半透明的地方）放進灰色的框裡。正式做法是用 Xcode 的 Icon Composer，但擁有者沒有完整 Xcode，所以改用符合規格的 PNG 組成 `.icns` |
| 「補幀方式」和「輸出畫質」分開 | Apple 引擎只有「品質／效能優先」一個開關，管的是補出來的畫面；檔案大小由我們自己的位元率決定。分開才說得清楚，也都收進「進階設定」讓主畫面保持簡單 |
| 不提供 CPU／GPU／記憶體用量設定 | 解碼、補幀、壓縮大多由 Mac 的專用硬體做，Apple 的 API 沒有「用幾條執行緒、多少 GPU」這類設定；改成顯示預估剩餘時間 |
| 只記住「輸出位置」 | 其他設定（幀率、補幀方式、畫質、動作太大時不補幀）每次打開都回到預設，避免忘記改過而轉出不預期的結果；輸出資料夾則是常常固定的，記住比較方便 |
| 已達目標幀率就「略過」 | 降幀率不是這個工具的目的，也避免不小心產生比原檔差的檔案 |
| 一次只轉一支 | 補幀和 HEVC 編碼都很吃硬體，同時轉多支不會比較快 |
| 安裝時一定跑自我測試 | 這個專案無法在雲端沙盒測試，用測試影片在使用者的 Mac 上確認「真的轉得出來、幀率正確」才安裝。測 144 是為了檢查非整數倍的時間格線 |
| 不用 SwiftUI 的巨集（`@State`、`@Observable`、`#Preview` 等） | 新版 SDK 裡這些是「巨集」，編譯時需要只有完整 Xcode 才有的 SwiftUIMacros 外掛；只裝「命令列開發者工具」會編譯失敗。改用 `ObservableObject`＋`@Published`＋`@StateObject`／`@EnvironmentObject` |
| App 在系統暫存資料夾組裝、簽章 | 專案放在開了 iCloud 同步的「桌面」或「文件」時，檔案會被加上 Finder 附加資訊，`codesign` 會拒絕簽章 |
| 跨工作線的物件標成 `@unchecked Sendable` | AVFoundation 的讀寫物件沒有標成可跨工作線（Sendable），但程式保證每個物件只在固定的一條工作線上使用；包進 `VideoPipe`／`AudioPipe` 再交給工作線，避免大量警告 |
| 一律標記「用原本的幀率正常播放」，不提供慢動作選項 | 這個工具的目的是讓影片看起來更順，不是做慢動作；真的想要慢動作時，iPhone「照片」仍然可以手動調速度 |
| 「動作太大時不補幀」做成選用、預設關閉、放在進階設定 | 擁有者回饋：有些影片在快速動作的輪廓周圍出現波紋。跳過補幀會讓那幾瞬間變回 30 FPS 的感覺，也會讓轉檔變慢，不是每支影片都需要，所以由使用者決定。不記住設定，避免忘記它開著 |
| 用光流量動作，而不是單純比較兩張畫面差多少 | 單純比較會把「整個畫面平移」也當成動作大，但 AI 很擅長處理平移；光流可以扣掉整體移動，只看「某個東西自己動得多猛」，比較接近波紋出現的情況 |
| 跳過的地方重複前一張原始畫面，不做淡入淡出 | 兩張疊在一起淡入淡出會產生另一種重影；重複原圖最乾淨，只是那一瞬間比較不順 |
| App 只有三段、門檻數字由命令列調整 | 主畫面保持簡單；調整門檻是偶爾才做的事，用命令列的分析報告和標記版影片，配合 `MOTION_TUNING.md` 的步驟。調整時使用者只需要提供數字和時間點，影片不用離開使用者的電腦 |
| AV1 用內建的 dav1d，原始碼直接放進專案 | 擁有者想直接支援 AV1（網站下載的影片常見），而 M1／M2 沒有 AV1 硬體、macOS 也沒有軟體解碼。dav1d 是業界標準的 AV1 解碼器（Safari、Firefox、VLC 都用），BSD 授權可以和 MIT 專案一起散布。原始碼放進專案，安裝時不用連網，也不怕對方網站變動 |
| 不用 meson／ninja 編譯 dav1d | 擁有者的 Mac 只有命令列開發者工具。`build_dav1d.sh` 照 meson 的檢查方式自己產生 `config.h`，再用 clang 逐檔編譯；已在開發環境確認編出來的解碼器輸出和 FFmpeg 逐 byte 相同 |
| dav1d 失敗不擋安裝 | 擁有者的選擇：AV1 是額外功能，不應該讓整個 App 裝不起來。`build.sh` 會自動改編不含 AV1 的版本，安裝紀錄寫明原因 |
| C 轉接頭（`fb_av1.c`）而不是在 Swift 直接呼叫 dav1d | dav1d 的結構很多是 C 的陣列、聯合體，在 Swift 裡寫容易出錯；包成幾個簡單函式後，解碼和格式轉換可以在開發環境（沒有 Swift 的 Linux）先用 C 測試 |
| 有 AV1 硬體就用 Apple 的 | M3 以後的硬體解碼比 CPU 快、省電；dav1d 只在沒有硬體時使用 |
| 這次只支援 .mp4／.mov 裡的 AV1 | 讀檔案用 Apple 的 AVAssetReader；.webm／.mkv 是 macOS 本身不支援的外包裝，要另外寫讀檔程式，之後有需要再做 |
| 不做剪接點偵測（目前） | 120 FPS 下剪接點的殘影只有約 1/40 秒；之後若有需要再加 |

---

## 12. 想學程式：建議的閱讀順序

| 順序 | 看什麼 | 可以學到 |
|---|---|---|
| 1 | `Sources/App/FPSPresets.swift` | Swift 的 `struct`、`static let`、多行字串，最好懂 |
| 2 | `Sources/CLI/main.swift` | 讀命令列參數、`async`／`await`、錯誤處理（`do`／`catch`） |
| 3 | `Converter.swift` 的 `FrameGenerator` | 時間格線的算法、`CMTime`、怎麼呼叫 Apple 的 AI |
| 3.5 | `Motion.swift` | 光流（動作追蹤）、讀 `CVPixelBuffer` 裡的數字、統計（中位數、百分位）、寫 CSV |
| 3.7 | `AV1.swift`、`CAV1/fb_av1.c` | 用 protocol 讓兩種解碼方式共用一個介面、Swift 呼叫 C、YUV 畫面格式（4:2:0、NV12／P010） |
| 4 | `Converter.swift` 的 `run()` | `AVAssetReader`／`AVAssetWriter` 讀寫影片、色彩與 HDR、影像和聲音同時寫入 |
| 5 | `Sources/App/App.swift` | SwiftUI 畫面、`ObservableObject` 狀態管理、拖放、`@MainActor` |
| 6 | `scripts/build.sh`、`selftest.sh`、`安裝.command` | 不用 Xcode 怎麼編譯、自動化測試、安裝腳本 |

---

## 13. 只能在真的 Mac 上驗證的事

雲端沙盒（Linux）沒有 macOS 的框架，下面這些都要在 Mac 上確認：

- 能不能編譯（Swift 版本、SDK 版本差異）
- AI 補幀的品質與速度（尤其 144、240 FPS）
- HDR 影片轉完是否仍是 HDR、在 iPhone 上播放是否正常
- 聲音是否同步
- 直拍影片方向是否正確
- 「動作太大時不補幀」：已在 M2 Pro 上確認可以編譯、執行，跳過補幀正常；4 秒 1080p 測試影片轉 120 FPS 從 6.5 秒變 11.3 秒。還沒確認的：Apple 光流的單位是否如預期（測試影片的分數都在 1 以下，要用真的影片看分數是否合理）、三段門檻是否合適、標記版的紅色小方塊（第一版沒有畫上，已改寫）
- AV1（內建 dav1d）：dav1d 和 Swift 部分能不能在 Mac 上編譯（開發環境已確認：C 版本能編、Apple 晶片的組合語言能組譯、解碼結果和 FFmpeg 逐 byte 相同）；Apple 的 AVAssetReader 能不能讀出 AV1 原始資料；轉檔速度，尤其 4K／8K
- 預估大小和實際檔案差多少（目前只量過一支 720p 影片，多約 2%）
- 下拉選單的滑鼠停留說明（每個選項各自的說明能不能顯示）
- 拖放、Dock 圖示拖放、「在 Finder 中顯示」
- macOS 的檔案存取詢問（桌面、下載項目、文件）
- README 目前用示意圖（擁有者的真實截圖含個人檔名，不放上來）
