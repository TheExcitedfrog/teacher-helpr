import Foundation
import SwiftData

// MARK: - 枚举

enum Stage: String, Codable, CaseIterable {
    case kindergarten = "幼儿园"
    case primary = "小学"
    case middle = "初中"
    case high = "高中"
}

enum RecordStatus: String, Codable {
    case recording
    case paused
    case recorded       // 录音完成，待处理
    case processing     // 处理中
    case transcribed    // 转录完成，待选学段生成教案
    case completed      // 全部完成
    case failed         // 处理失败
}

enum Speaker: String, Codable {
    case teacher = "教师"
    case student = "学生"
    case unknown = "未知"
}

enum AudioQuality: String, Codable, CaseIterable {
    case high = "高质量"       // ~5MB/min
    case standard = "标准"     // ~2MB/min
    case compact = "省空间"    // ~1MB/min

    var sampleRate: Double {
        switch self {
        case .high: return 44100
        case .standard: return 22050
        case .compact: return 16000
        }
    }

    var bitRate: Int {
        switch self {
        case .high: return 128000
        case .standard: return 64000
        case .compact: return 32000
        }
    }
}

// MARK: - 核心模型

@Model
final class LessonRecord {
    var id: UUID
    var title: String
    var subject: String
    var grade: String
    var stage: Stage?
    var teacherName: String
    var date: Date
    var duration: TimeInterval
    var status: RecordStatus
    var audioQuality: AudioQuality
    var audioFilePath: String?
    var tags: [String]
    var createdAt: Date
    var updatedAt: Date

    // 关联
    @Relationship(deleteRule: .cascade) var markers: [Marker]?
    @Relationship(deleteRule: .cascade) var notes: [QuickNote]?
    @Relationship(deleteRule: .cascade) var photos: [LessonPhoto]?
    @Relationship(deleteRule: .cascade) var segments: [TranscriptSegment]?
    @Relationship(deleteRule: .cascade) var phases: [TeachingPhase]?

    init(
        title: String = "",
        audioQuality: AudioQuality = .standard
    ) {
        self.id = UUID()
        self.title = title
        self.subject = ""
        self.grade = ""
        self.stage = nil
        self.teacherName = ""
        self.date = Date()
        self.duration = 0
        self.status = .recording
        self.audioQuality = audioQuality
        self.audioFilePath = nil
        self.tags = []
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    /// 默认标题（用户不填时）
    var displayTitle: String {
        if title.isEmpty {
            let formatter = DateFormatter()
            formatter.dateFormat = "MM-dd HH:mm"
            return "听课记录 \(formatter.string(from: date))"
        }
        return title
    }

    /// 状态显示文字
    var statusText: String {
        switch status {
        case .recording: return "录音中"
        case .paused: return "已暂停"
        case .recorded: return "待处理"
        case .processing: return "处理中"
        case .transcribed: return "待生成教案"
        case .completed: return "已完成"
        case .failed: return "处理失败"
        }
    }
}

@Model
final class AudioSegment {
    var id: UUID
    var filePath: String
    var order: Int
    var startTime: TimeInterval
    var duration: TimeInterval

    init(filePath: String, order: Int, startTime: TimeInterval, duration: TimeInterval) {
        self.id = UUID()
        self.filePath = filePath
        self.order = order
        self.startTime = startTime
        self.duration = duration
    }
}

@Model
final class Marker {
    var id: UUID
    var lessonId: UUID
    var timestamp: TimeInterval
    var label: String
    var isPhaseMarker: Bool
    var createdAt: Date

    init(lessonId: UUID, timestamp: TimeInterval, label: String, isPhaseMarker: Bool = true) {
        self.id = UUID()
        self.lessonId = lessonId
        self.timestamp = timestamp
        self.label = label
        self.isPhaseMarker = isPhaseMarker
        self.createdAt = Date()
    }

    /// 预设标记标签
    static let presetLabels = ["导入", "新授", "练习", "小结", "讨论", "总结"]
}

@Model
final class QuickNote {
    var id: UUID
    var lessonId: UUID
    var timestamp: TimeInterval
    var content: String
    var createdAt: Date

    init(lessonId: UUID, timestamp: TimeInterval, content: String) {
        self.id = UUID()
        self.lessonId = lessonId
        self.timestamp = timestamp
        self.content = content
        self.createdAt = Date()
    }
}

@Model
final class LessonPhoto {
    var id: UUID
    var lessonId: UUID
    var filePath: String
    var thumbnailPath: String?
    var timestamp: TimeInterval
    var annotation: String?
    var createdAt: Date

    init(lessonId: UUID, filePath: String, timestamp: TimeInterval) {
        self.id = UUID()
        self.lessonId = lessonId
        self.filePath = filePath
        self.timestamp = timestamp
        self.createdAt = Date()
    }
}

@Model
final class TranscriptSegment {
    var id: UUID
    var lessonId: UUID
    var text: String
    var speaker: Speaker
    var startTime: TimeInterval
    var endTime: TimeInterval
    var confidence: Double
    var isManuallyEdited: Bool
    var speakerLabel: String?  // 原始 speaker 标签（如 "Speaker 1"）

    init(
        lessonId: UUID,
        text: String,
        speaker: Speaker = .unknown,
        startTime: TimeInterval,
        endTime: TimeInterval,
        confidence: Double = 1.0
    ) {
        self.id = UUID()
        self.lessonId = lessonId
        self.text = text
        self.speaker = speaker
        self.startTime = startTime
        self.endTime = endTime
        self.confidence = confidence
        self.isManuallyEdited = false
    }
}

@Model
final class LessonPlan {
    var id: UUID
    var lessonId: UUID
    var title: String
    var stage: Stage
    var objectives: [String]
    var preparations: [String]
    var keyPoints: [String]
    var difficulties: [String]
    var teachingMethods: [String]
    var suggestions: [String]
    var reflection: String?
    var boardDesign: String?
    var version: Int
    var createdAt: Date

    init(lessonId: UUID, title: String, stage: Stage) {
        self.id = UUID()
        self.lessonId = lessonId
        self.title = title
        self.stage = stage
        self.objectives = []
        self.preparations = []
        self.keyPoints = []
        self.difficulties = []
        self.teachingMethods = []
        self.suggestions = []
        self.version = 1
        self.createdAt = Date()
    }
}

@Model
final class TeachingPhase {
    var id: UUID
    var lessonId: UUID
    var order: Int
    var title: String
    var phaseType: String           // 导入/新授/练习/探究/小结/作业
    var startTime: TimeInterval
    var endTime: TimeInterval
    var teacherActivities: [String]
    var studentActivities: [String]
    var designIntents: [String]
    var photoIds: [UUID]

    init(
        lessonId: UUID,
        order: Int,
        title: String,
        phaseType: String,
        startTime: TimeInterval,
        endTime: TimeInterval
    ) {
        self.id = UUID()
        self.lessonId = lessonId
        self.order = order
        self.title = title
        self.phaseType = phaseType
        self.startTime = startTime
        self.endTime = endTime
        self.teacherActivities = []
        self.studentActivities = []
        self.designIntents = []
        self.photoIds = []
    }
}
