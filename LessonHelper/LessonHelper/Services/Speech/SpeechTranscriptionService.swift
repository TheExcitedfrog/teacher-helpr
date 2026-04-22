import Foundation
import Speech
import AVFoundation

/// Apple Speech 本地转录服务（免费，无角色分离）
class SpeechTranscriptionService: ObservableObject {

    @Published var progress: Double = 0
    @Published var isTranscribing = false
    @Published var error: String?

    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))

    // MARK: - 请求权限
    static func requestPermission(completion: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { status in
            DispatchQueue.main.async {
                completion(status == .authorized)
            }
        }
    }

    // MARK: - 转录音频文件
    func transcribe(audioURL: URL, lessonId: UUID) async throws -> [TranscriptSegment] {
        guard let recognizer = speechRecognizer, recognizer.isAvailable else {
            throw TranscriptionError.recognizerUnavailable
        }

        await MainActor.run {
            isTranscribing = true
            progress = 0
            error = nil
        }

        let request = SFSpeechURLRecognitionRequest(url: audioURL)
        request.shouldReportPartialResults = false
        request.taskHint = .dictation

        // Apple Speech 支持添加自定义词汇（iOS 17+）
        if #available(iOS 17, *) {
            request.addsPunctuation = true
        }

        return try await withCheckedThrowingContinuation { continuation in
            recognizer.recognitionTask(with: request) { [weak self] result, error in
                if let error = error {
                    Task { @MainActor in
                        self?.isTranscribing = false
                        self?.error = error.localizedDescription
                    }
                    continuation.resume(throwing: TranscriptionError.recognitionFailed(error.localizedDescription))
                    return
                }

                guard let result = result, result.isFinal else { return }

                let segments = self?.parseResult(result, lessonId: lessonId) ?? []

                Task { @MainActor in
                    self?.isTranscribing = false
                    self?.progress = 1.0
                }

                continuation.resume(returning: segments)
            }
        }
    }

    // MARK: - 解析转录结果
    private func parseResult(_ result: SFSpeechRecognitionResult, lessonId: UUID) -> [TranscriptSegment] {
        var segments: [TranscriptSegment] = []

        for transcription in result.transcriptions.prefix(1) {
            var currentText = ""
            var segmentStart: TimeInterval = 0
            var segmentEnd: TimeInterval = 0

            for (index, seg) in transcription.segments.enumerated() {
                let gapThreshold: TimeInterval = 2.0 // 2 秒停顿视为新段落

                if index > 0 {
                    let gap = seg.timestamp - segmentEnd
                    if gap > gapThreshold && !currentText.isEmpty {
                        // 保存当前段落
                        let segment = TranscriptSegment(
                            lessonId: lessonId,
                            text: currentText.trimmingCharacters(in: .whitespaces),
                            speaker: .unknown, // Apple Speech 不支持角色分离
                            startTime: segmentStart,
                            endTime: segmentEnd,
                            confidence: Double(seg.confidence)
                        )
                        segments.append(segment)
                        currentText = ""
                        segmentStart = seg.timestamp
                    }
                }

                if currentText.isEmpty {
                    segmentStart = seg.timestamp
                }
                currentText += seg.substring
                segmentEnd = seg.timestamp + seg.duration
            }

            // 最后一段
            if !currentText.isEmpty {
                let segment = TranscriptSegment(
                    lessonId: lessonId,
                    text: currentText.trimmingCharacters(in: .whitespaces),
                    speaker: .unknown,
                    startTime: segmentStart,
                    endTime: segmentEnd
                )
                segments.append(segment)
            }
        }

        // 基于发言时长推断教师（发言最多的说话模式标记为教师）
        assignSpeakersByDuration(&segments)

        return segments
    }

    // MARK: - 基于时长推断角色（简易版）
    private func assignSpeakersByDuration(_ segments: inout [TranscriptSegment]) {
        // Apple Speech 不提供说话人分离
        // 简易策略：长段落（>5秒）标记为教师，短段落（<3秒）标记为学生
        // 用户后续可在逐字稿中手动调整
        for i in segments.indices {
            let duration = segments[i].endTime - segments[i].startTime
            if duration > 5 {
                segments[i].speaker = .teacher
            } else if duration < 3 {
                segments[i].speaker = .student
            } else {
                segments[i].speaker = .teacher // 默认教师
            }
        }
    }
}

// MARK: - 错误类型
enum TranscriptionError: LocalizedError {
    case recognizerUnavailable
    case recognitionFailed(String)
    case audioFileNotFound

    var errorDescription: String? {
        switch self {
        case .recognizerUnavailable: return "语音识别服务不可用"
        case .recognitionFailed(let msg): return "识别失败：\(msg)"
        case .audioFileNotFound: return "找不到音频文件"
        }
    }
}
