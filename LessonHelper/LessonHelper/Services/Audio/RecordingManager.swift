import Foundation
import AVFoundation
import Combine

/// 录音管理器 — 核心引擎
@MainActor
class RecordingManager: ObservableObject {

    // MARK: - 状态
    @Published var isRecording = false
    @Published var isPaused = false
    @Published var isFullScreenPresented = false
    @Published var currentDuration: TimeInterval = 0
    @Published var audioLevel: Float = 0   // 音频电平（波形显示用）
    @Published var currentLessonId: UUID?

    // MARK: - 私有属性
    private var audioRecorder: AVAudioRecorder?
    private var timer: Timer?
    private var segmentIndex = 0
    private var segmentStartTime: TimeInterval = 0
    private let segmentDuration: TimeInterval = 300 // 5 分钟分段保存
    private var audioFilePaths: [String] = []

    // MARK: - 录音目录
    private var recordingsDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("Recordings", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    // MARK: - 音频会话配置
    func setupAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(
                .playAndRecord,
                mode: .default,
                options: [.defaultToSpeaker, .allowBluetooth, .allowBluetoothA2DP]
            )
            try session.setActive(true)
        } catch {
            print("❌ 音频会话配置失败: \(error)")
        }
    }

    // MARK: - 开始录音（0 秒启动）
    func startRecording(quality: AudioQuality = .standard) {
        setupAudioSession()

        let lessonId = UUID()
        currentLessonId = lessonId

        let fileName = "\(lessonId.uuidString)_\(segmentIndex).m4a"
        let fileURL = recordingsDirectory.appendingPathComponent(fileName)

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: quality.sampleRate,
            AVNumberOfChannelsKey: 1,
            AVEncoderBitRateKey: quality.bitRate,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        do {
            audioRecorder = try AVAudioRecorder(url: fileURL, settings: settings)
            audioRecorder?.isMeteringEnabled = true
            audioRecorder?.record()

            audioFilePaths = [fileURL.path]
            isRecording = true
            isPaused = false
            isFullScreenPresented = true
            currentDuration = 0
            segmentStartTime = 0

            startTimer()
            print("✅ 录音开始: \(fileURL.lastPathComponent)")
        } catch {
            print("❌ 录音启动失败: \(error)")
        }
    }

    // MARK: - 暂停 / 恢复
    func pauseRecording() {
        audioRecorder?.pause()
        isPaused = true
        timer?.invalidate()
    }

    func resumeRecording() {
        audioRecorder?.record()
        isPaused = false
        startTimer()
    }

    // MARK: - 停止录音
    func stopRecording() -> (URL?, TimeInterval) {
        timer?.invalidate()
        audioRecorder?.stop()

        let duration = currentDuration
        let filePath = audioRecorder?.url

        isRecording = false
        isPaused = false
        isFullScreenPresented = false

        print("✅ 录音结束: \(formatDuration(duration))")
        return (filePath, duration)
    }

    // MARK: - 最小化 / 展开
    func minimize() {
        isFullScreenPresented = false
    }

    func expand() {
        isFullScreenPresented = true
    }

    // MARK: - 分段保存
    private func saveSegmentIfNeeded() {
        guard currentDuration - segmentStartTime >= segmentDuration else { return }

        // 停止当前段
        audioRecorder?.stop()
        segmentIndex += 1
        segmentStartTime = currentDuration

        // 开始新段
        guard let lessonId = currentLessonId else { return }
        let fileName = "\(lessonId.uuidString)_\(segmentIndex).m4a"
        let fileURL = recordingsDirectory.appendingPathComponent(fileName)

        let settings = audioRecorder?.settings ?? [:]
        do {
            audioRecorder = try AVAudioRecorder(url: fileURL, settings: settings)
            audioRecorder?.isMeteringEnabled = true
            audioRecorder?.record()
            audioFilePaths.append(fileURL.path)
            print("💾 分段保存 #\(segmentIndex)")
        } catch {
            print("❌ 分段保存失败: \(error)")
        }
    }

    // MARK: - 计时器
    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self = self, self.isRecording, !self.isPaused else { return }
                self.currentDuration += 0.5
                self.audioRecorder?.updateMeters()
                self.audioLevel = self.audioRecorder?.averagePower(forChannel: 0) ?? -160
                self.saveSegmentIfNeeded()
            }
        }
    }

    // MARK: - 环境检测
    func checkEnvironment() -> EnvironmentStatus {
        var status = EnvironmentStatus()

        // 存储空间
        if let freeSpace = try? FileManager.default.attributesOfFileSystem(
            forPath: NSHomeDirectory()
        )[.systemFreeSize] as? Int64 {
            status.freeStorageMB = Int(freeSpace / 1_000_000)
            status.isStorageLow = status.freeStorageMB < 500
        }

        // 电量
        UIDevice.current.isBatteryMonitoringEnabled = true
        status.batteryLevel = UIDevice.current.batteryLevel
        status.isBatteryLow = status.batteryLevel < 0.2 && status.batteryLevel >= 0

        return status
    }

    // MARK: - 工具方法
    func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    /// 获取所有录音文件路径
    func getAudioFiles() -> [String] {
        return audioFilePaths
    }
}

// MARK: - 环境状态

struct EnvironmentStatus {
    var freeStorageMB: Int = 0
    var isStorageLow: Bool = false
    var batteryLevel: Float = 1.0
    var isBatteryLow: Bool = false

    var hasIssue: Bool { isStorageLow || isBatteryLow }

    var issueMessage: String? {
        if isStorageLow { return "存储空间不足（剩余 \(freeStorageMB)MB），建议清理后再录音" }
        if isBatteryLow { return "电量较低（\(Int(batteryLevel * 100))%），建议连接充电器" }
        return nil
    }
}
