// AV1.swift — 讀出「已解開的畫面」：一般影片交給 Apple 的解碼器，AV1 影片在沒有 AV1 硬體的 Mac 上交給內建的 dav1d。
//
// 白話說明：
//   AV1 是網站常用的影片格式。M3 以後的 Mac 有 AV1 硬體解碼，M1／M2 沒有，macOS 也沒有提供軟體解碼給 App 用。
//   所以 FrameBooster 內建了開源的 AV1 解碼程式 dav1d（third_party/dav1d，VideoLAN 開發，BSD 授權），
//   透過 C 語言的轉接頭（Sources/CAV1/fb_av1.c）使用它。
//
//   流程（只有「AV1 影片」而且「這台 Mac 沒有 AV1 硬體」時才走這條路）：
//     1. Apple 的 AVAssetReader 從 .mp4／.mov 裡讀出「還沒解開的 AV1 資料」（不需要解碼器）。
//     2. 一筆一筆交給 dav1d 解開。
//     3. 解好的畫面複製成 Apple 影片框架用的格式（8-bit 用 NV12、10-bit 用 P010），標上色彩資訊。
//     4. 之後的補幀、壓縮、輸出都和一般影片完全一樣。
//   M3 以後的 Mac 直接用 Apple 的硬體解碼，比較快。
//
//   dav1d 是安裝時編譯的（scripts/build_dav1d.sh）。編譯失敗時 App 照樣安裝，只是不支援 AV1：
//   這時程式不會定義 FRAMEBOOSTER_AV1，遇到 AV1 影片會顯示白話的說明。

import Foundation
import AVFoundation
import CoreMedia
import CoreVideo
import VideoToolbox
#if FRAMEBOOSTER_AV1
import CAV1
#endif

/// 一張一張給出「已解開的畫面」和它的時間。讀完回傳 nil。
protocol DecodedFrameSource: AnyObject {
    func nextFrame() throws -> (image: CVPixelBuffer, pts: CMTime)?
}

/// 一般影片：Apple 的 AVAssetReader 直接給解好的畫面。
final class SystemFrameSource: DecodedFrameSource {
    private let output: AVAssetReaderTrackOutput
    init(output: AVAssetReaderTrackOutput) { self.output = output }

    func nextFrame() throws -> (image: CVPixelBuffer, pts: CMTime)? {
        while let sb = output.copyNextSampleBuffer() {
            guard let image = CMSampleBufferGetImageBuffer(sb) else { continue }
            let pts = CMSampleBufferGetPresentationTimeStamp(sb)
            guard pts.isValid else { continue }
            return (image, pts)
        }
        return nil
    }
}

/// AV1 相關的判斷與共用設定
enum AV1Support {
    /// AV1 的格式代號 'av01'
    static let codecType: CMVideoCodecType = 0x6176_3031

    /// 這次安裝的 FrameBooster 有沒有內建 dav1d
    static var isBuiltIn: Bool {
        #if FRAMEBOOSTER_AV1
        return true
        #else
        return false
        #endif
    }

    /// 內建 dav1d 的版本（沒有內建時是 nil）
    static var builtInVersion: String? {
        #if FRAMEBOOSTER_AV1
        return String(cString: fb_av1_version())
        #else
        return nil
        #endif
    }

    /// 這台 Mac 有沒有 AV1 硬體解碼（M3 以後才有）
    static var hasHardwareDecoder: Bool { VTIsHardwareDecodeSupported(codecType) }

    static func isAV1(_ fd: CMFormatDescription?) -> Bool {
        guard let fd else { return false }
        return CMFormatDescriptionGetMediaSubType(fd) == codecType
    }

    /// 這支影片要不要用內建的 dav1d 解碼（AV1 而且這台 Mac 沒有 AV1 硬體）
    static func usesBuiltInDecoder(_ fd: CMFormatDescription?) -> Bool {
        isAV1(fd) && !hasHardwareDecoder
    }

    /// 遇到 AV1 影片、但這次安裝沒有內建 dav1d 時的說明
    static let notBuiltInMessage = "這支影片的畫面是 AV1 格式。這台 Mac 沒有 AV1 硬體解碼，而這次安裝的 FrameBooster 沒有內建 AV1 解碼器"
        + "（安裝時編譯失敗，原因寫在安裝紀錄 build/install_log.txt）。可以重新安裝一次；或先用免費的 HandBrake 轉成 H.264／H.265 的 MP4 再拖進來。"

    /// 從 MP4 的 av1C 設定讀出：序列標頭（解碼需要的基本資料）、是不是 10-bit 以上
    static func av1Config(_ fd: CMFormatDescription) -> (obus: Data, highBitDepth: Bool)? {
        guard let ext = CMFormatDescriptionGetExtensions(fd) as? [String: Any],
              let atoms = ext[kCMFormatDescriptionExtension_SampleDescriptionExtensionAtoms as String] as? [String: Any],
              let av1C = atoms["av1C"] as? Data, av1C.count >= 4 else { return nil }
        let bytes = [UInt8](av1C)
        // av1C 第 3 個 byte 的第 2 個 bit 是 high_bitdepth（AV1 in ISOBMFF 規格）
        let highBitDepth = (bytes[2] & 0x40) != 0
        return (Data(bytes[4...]), highBitDepth)
    }

    /// 建立畫面來源，並把需要的讀取 output 加進 reader（要在 reader.startReading() 之前呼叫）。
    /// pixelFormat：用 Apple 解碼時要的畫面格式；dav1d 會依影片自己決定 8-bit／10-bit，之後再統一轉換。
    static func makeSource(reader: AVAssetReader, track: AVAssetTrack, formatDescription: CMFormatDescription?,
                           pixelFormat: OSType) throws -> DecodedFrameSource {
        if usesBuiltInDecoder(formatDescription) {
            #if FRAMEBOOSTER_AV1
            guard let fd = formatDescription else { throw ConvertError("讀不到這支 AV1 影片的格式資訊。") }
            // outputSettings 給 nil＝不解碼，直接拿到檔案裡原本的 AV1 資料
            let out = AVAssetReaderTrackOutput(track: track, outputSettings: nil)
            out.alwaysCopiesSampleData = false
            guard reader.canAdd(out) else { throw ConvertError("無法讀取這支 AV1 影片的資料。") }
            reader.add(out)
            return try Dav1dFrameSource(output: out, formatDescription: fd)
            #else
            throw ConvertError(notBuiltInMessage)
            #endif
        }
        let out = AVAssetReaderTrackOutput(track: track, outputSettings: [
            kCVPixelBufferPixelFormatTypeKey as String: pixelFormat,
            kCVPixelBufferIOSurfacePropertiesKey as String: [String: Any](),
        ])
        out.alwaysCopiesSampleData = false
        guard reader.canAdd(out) else { throw ConvertError("無法解碼這支影片。") }
        reader.add(out)
        return SystemFrameSource(output: out)
    }
}

#if FRAMEBOOSTER_AV1
/// AV1 影片：用內建的 dav1d 解碼。只在一條工作線上使用。
final class Dav1dFrameSource: DecodedFrameSource {
    private let output: AVAssetReaderTrackOutput
    private let decoder: OpaquePointer
    /// av1C 裡的序列標頭：第一次先送進解碼器（有些檔案的畫面資料裡沒有重複放）
    private var config: Data?
    private var endOfInput = false
    /// 送進解碼器時，時間統一換算成這個刻度（第一筆資料的刻度），解好的畫面再換回 CMTime
    private var timescale: CMTimeScale = 0
    private var pool: CVPixelBufferPool?
    private var poolKey = (width: 0, height: 0, format: OSType(0))

    init(output: AVAssetReaderTrackOutput, formatDescription: CMFormatDescription) throws {
        guard let d = fb_av1_open(0) else { throw ConvertError("無法啟動內建的 AV1 解碼器（dav1d）。") }
        decoder = d
        self.output = output
        if let obus = AV1Support.av1Config(formatDescription)?.obus, !obus.isEmpty { config = obus }
    }

    deinit { fb_av1_close(decoder) }

    func nextFrame() throws -> (image: CVPixelBuffer, pts: CMTime)? {
        while true {
            var frame = FBAV1Frame()
            let r = fb_av1_next(decoder, &frame)
            if r < 0 { throw ConvertError("AV1 解碼失敗（錯誤碼 \(r)），這支影片可能有損壞。") }
            if r == 1 {
                let image = try makePixelBuffer(from: &frame)
                return (image, CMTime(value: frame.timestamp, timescale: timescale))
            }
            // r == 0：解碼器需要更多資料；已經沒有資料可送＝全部解完了
            if endOfInput { return nil }
            try pushNextInput()
        }
    }

    /// 送一筆資料進解碼器：第一次送序列標頭，之後一次送一個 MP4 sample；讀完就標記結束。
    private func pushNextInput() throws {
        if let c = config {
            config = nil
            let r = c.withUnsafeBytes { raw -> Int32 in
                fb_av1_push(decoder, raw.bindMemory(to: UInt8.self).baseAddress, raw.count, Int64.min)
            }
            if r < 0 { throw ConvertError("AV1 設定資料送不進解碼器（錯誤碼 \(r)）。") }
            return
        }
        while let sb = output.copyNextSampleBuffer() {
            let pts = CMSampleBufferGetPresentationTimeStamp(sb)
            guard pts.isValid, let block = CMSampleBufferGetDataBuffer(sb) else { continue }
            let length = CMBlockBufferGetDataLength(block)
            guard length > 0 else { continue }
            if timescale == 0 { timescale = pts.timescale }
            let stamp = CMTimeConvertScale(pts, timescale: timescale, method: .roundHalfAwayFromZero).value
            var bytes = [UInt8](repeating: 0, count: length)
            let status = CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: length, destination: &bytes)
            guard status == kCMBlockBufferNoErr else { throw ConvertError("讀取 AV1 資料失敗（\(status)）。") }
            let r = fb_av1_push(decoder, bytes, length, stamp)
            if r < 0 { throw ConvertError("AV1 資料送不進解碼器（錯誤碼 \(r)）。") }
            return
        }
        endOfInput = true
    }

    /// 把 dav1d 解好的畫面複製成 Apple 的影片框架用的格式，並標上色彩資訊。
    private func makePixelBuffer(from frame: inout FBAV1Frame) throws -> CVPixelBuffer {
        let w = Int(frame.width), h = Int(frame.height)
        let tenBit = frame.bitDepth > 8
        let fullRange = frame.fullRange != 0
        let format: OSType
        if tenBit {
            format = fullRange ? kCVPixelFormatType_420YpCbCr10BiPlanarFullRange : kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange
        } else {
            format = fullRange ? kCVPixelFormatType_420YpCbCr8BiPlanarFullRange : kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
        }
        if pool == nil || poolKey.width != w || poolKey.height != h || poolKey.format != format {
            let attrs: [String: Any] = [
                kCVPixelBufferPixelFormatTypeKey as String: format,
                kCVPixelBufferWidthKey as String: w,
                kCVPixelBufferHeightKey as String: h,
                kCVPixelBufferIOSurfacePropertiesKey as String: [String: Any](),
            ]
            var newPool: CVPixelBufferPool?
            guard CVPixelBufferPoolCreate(nil, nil, attrs as CFDictionary, &newPool) == kCVReturnSuccess, let p = newPool else {
                throw ConvertError("無法配置 AV1 畫面的記憶體。")
            }
            pool = p
            poolKey = (w, h, format)
        }
        var out: CVPixelBuffer?
        guard let currentPool = pool, CVPixelBufferPoolCreatePixelBuffer(nil, currentPool, &out) == kCVReturnSuccess, let buf = out else {
            throw ConvertError("無法配置 AV1 畫面的記憶體。")
        }
        CVPixelBufferLockBaseAddress(buf, [])
        defer { CVPixelBufferUnlockBaseAddress(buf, []) }
        guard let y = CVPixelBufferGetBaseAddressOfPlane(buf, 0), let uv = CVPixelBufferGetBaseAddressOfPlane(buf, 1) else {
            throw ConvertError("無法寫入 AV1 畫面的記憶體。")
        }
        fb_av1_copy_to_biplanar(&frame, tenBit ? 1 : 0,
                                y, CVPixelBufferGetBytesPerRowOfPlane(buf, 0),
                                uv, CVPixelBufferGetBytesPerRowOfPlane(buf, 1),
                                Int32(w), Int32(h))
        Self.attachColor(to: buf, primaries: Int(frame.primaries), transfer: Int(frame.transfer),
                         matrix: Int(frame.matrix), height: h)
        return buf
    }

    /// AV1 的色彩代號 → Apple 的色彩標記（沒標或不認得時，依解析度用常見的預設值）
    private static func attachColor(to buf: CVPixelBuffer, primaries: Int, transfer: Int, matrix: Int, height: Int) {
        let hd = height >= 720
        let p: CFString
        switch primaries {
        case 9: p = kCVImageBufferColorPrimaries_ITU_R_2020
        case 12: p = kCVImageBufferColorPrimaries_P3_D65
        case 5: p = kCVImageBufferColorPrimaries_EBU_3213
        case 6, 7: p = kCVImageBufferColorPrimaries_SMPTE_C
        case 1: p = kCVImageBufferColorPrimaries_ITU_R_709_2
        default: p = hd ? kCVImageBufferColorPrimaries_ITU_R_709_2 : kCVImageBufferColorPrimaries_SMPTE_C
        }
        let t: CFString
        switch transfer {
        case 16: t = kCVImageBufferTransferFunction_SMPTE_ST_2084_PQ
        case 18: t = kCVImageBufferTransferFunction_ITU_R_2100_HLG
        default: t = kCVImageBufferTransferFunction_ITU_R_709_2
        }
        let m: CFString
        switch matrix {
        case 9, 10: m = kCVImageBufferYCbCrMatrix_ITU_R_2020
        case 5, 6: m = kCVImageBufferYCbCrMatrix_ITU_R_601_4
        case 1: m = kCVImageBufferYCbCrMatrix_ITU_R_709_2
        default: m = hd ? kCVImageBufferYCbCrMatrix_ITU_R_709_2 : kCVImageBufferYCbCrMatrix_ITU_R_601_4
        }
        CVBufferSetAttachment(buf, kCVImageBufferColorPrimariesKey, p, .shouldPropagate)
        CVBufferSetAttachment(buf, kCVImageBufferTransferFunctionKey, t, .shouldPropagate)
        CVBufferSetAttachment(buf, kCVImageBufferYCbCrMatrixKey, m, .shouldPropagate)
    }
}
#endif
