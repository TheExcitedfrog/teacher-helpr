import Foundation

/// Claude API 服务 — 通过 api2.aiport.me 调用
class ClaudeAPIService {

    private let baseURL: String
    private let apiKey: String
    private let model: String

    init(
        baseURL: String = APIConfig.claudeBaseURL,
        apiKey: String = APIConfig.claudeAPIKey,
        model: String = APIConfig.claudeModel
    ) {
        self.baseURL = baseURL
        self.apiKey = apiKey
        self.model = model
    }

    // MARK: - 通用消息请求（OpenAI 兼容格式）
    func sendMessage(systemPrompt: String, userMessage: String) async throws -> String {
        let url = URL(string: "\(baseURL)/v1/chat/completions")!

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 120 // 教案生成可能较慢

        let body: [String: Any] = [
            "model": model,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userMessage]
            ],
            "max_tokens": 8192,
            "temperature": 0.3
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            let errorText = String(data: data, encoding: .utf8) ?? "未知错误"
            throw APIError.serverError(httpResponse.statusCode, errorText)
        }

        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let choices = json?["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw APIError.parseError
        }

        return content
    }

    // MARK: - 教案阶段拆分
    func splitPhases(transcript: String, markers: [MarkerInfo]) async throws -> [PhaseInfo] {
        let markerText = markers.map { "\($0.timestamp): \($0.label)" }.joined(separator: "\n")

        let systemPrompt = """
        你是一位资深教学研究员。将课堂转录文本拆分为3~8个教学阶段。
        用户标记点优先作为阶段边界。输出严格JSON格式。
        """

        let userMessage = """
        标记点：
        \(markerText.isEmpty ? "无" : markerText)

        转录文本：
        \(transcript)

        请输出JSON数组，格式：
        [{"title":"阶段标题","type":"导入/新授/练习/小结","start_time":"00:00","end_time":"15:23","summary":"一句话概括"}]
        """

        let response = try await sendMessage(systemPrompt: systemPrompt, userMessage: userMessage)
        return try parseJSON(response)
    }

    // MARK: - 单阶段教案生成
    func generatePhaseContent(
        phaseTranscript: String,
        phaseTitle: String,
        phaseType: String,
        stage: Stage,
        timeRange: String
    ) async throws -> PhaseContent {
        let systemPrompt = """
        你是一位\(stage.rawValue)教案撰写专家。根据转录片段生成教案内容。
        关键规则：
        1. 教师原话必须从转录中引用，用引号标注，禁止编造
        2. 设计意图由你分析生成
        3. 输出严格JSON格式
        """

        let userMessage = """
        阶段：\(phaseTitle)（\(phaseType)）
        时间：\(timeRange)

        转录文本：
        \(phaseTranscript)

        输出JSON格式：
        {
          "teacher_activities": ["教师活动1", "教师活动2"],
          "student_activities": ["学生活动1"],
          "design_intents": ["设计意图1"]
        }
        """

        let response = try await sendMessage(systemPrompt: systemPrompt, userMessage: userMessage)
        return try parseJSON(response)
    }

    // MARK: - 全局教案内容生成（目标/准备/反思）
    func generateGlobalContent(
        transcript: String,
        stage: Stage,
        subject: String
    ) async throws -> GlobalContent {
        let systemPrompt = """
        你是一位\(stage.rawValue)教案撰写专家。根据课堂转录生成教学目标、教学准备和教学建议。
        教学目标必须从课堂实际内容推断，教学准备必须来自课堂中提到的教具材料。
        输出严格JSON格式。
        """

        let userMessage = """
        学段：\(stage.rawValue)
        科目：\(subject.isEmpty ? "未知" : subject)

        课堂转录摘要（前2000字）：
        \(String(transcript.prefix(2000)))

        输出JSON格式：
        {
          "objectives": ["目标1", "目标2"],
          "preparations": ["准备1"],
          "key_points": ["重点1"],
          "difficulties": ["难点1"],
          "suggestions": ["建议1"],
          "reflection": "教学反思"
        }
        """

        let response = try await sendMessage(systemPrompt: systemPrompt, userMessage: userMessage)
        return try parseJSON(response)
    }

    // MARK: - AI 自动提取上下文（学段/科目/年级/课题）
    func extractContext(transcriptPreview: String) async throws -> LessonContext {
        let systemPrompt = """
        从以下课堂录音转录文本中提取课程信息。输出严格JSON格式。
        """

        let userMessage = """
        \(transcriptPreview)

        请提取并输出JSON：
        {
          "title": "课程名称（如果能识别）",
          "stage": "幼儿园/小学/初中/高中",
          "subject": "科目",
          "grade": "年级",
          "confidence": 0.8
        }
        不确定的字段留空字符串，confidence表示整体置信度(0~1)。
        """

        let response = try await sendMessage(systemPrompt: systemPrompt, userMessage: userMessage)
        return try parseJSON(response)
    }

    // MARK: - JSON 解析
    private func parseJSON<T: Decodable>(_ text: String) throws -> T {
        // 提取 JSON 部分（LLM 可能返回 markdown 代码块包裹的 JSON）
        let jsonString = extractJSONString(from: text)
        guard let data = jsonString.data(using: .utf8) else {
            throw APIError.parseError
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    private func extractJSONString(from text: String) -> String {
        // 去掉 ```json ... ``` 包裹
        var cleaned = text
        if let start = cleaned.range(of: "```json") {
            cleaned = String(cleaned[start.upperBound...])
        } else if let start = cleaned.range(of: "```") {
            cleaned = String(cleaned[start.upperBound...])
        }
        if let end = cleaned.range(of: "```", options: .backwards) {
            cleaned = String(cleaned[..<end.lowerBound])
        }
        return cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - API 配置
struct APIConfig {
    // 从 .env 或 Keychain 读取，不要硬编码
    static let claudeBaseURL = ProcessInfo.processInfo.environment["CLAUDE_API_BASE"] ?? "https://api2.aiport.me"
    static let claudeAPIKey = ProcessInfo.processInfo.environment["CLAUDE_API_KEY"] ?? ""
    static let claudeModel = ProcessInfo.processInfo.environment["CLAUDE_MODEL"] ?? "claude-opus-4-6"
}

// MARK: - API 错误
enum APIError: LocalizedError {
    case invalidResponse
    case serverError(Int, String)
    case parseError

    var errorDescription: String? {
        switch self {
        case .invalidResponse: return "服务器响应无效"
        case .serverError(let code, let msg): return "服务器错误(\(code)): \(msg)"
        case .parseError: return "AI 返回内容解析失败，请重试"
        }
    }
}

// MARK: - 数据传输结构
struct MarkerInfo: Codable {
    let timestamp: String
    let label: String
}

struct PhaseInfo: Codable {
    let title: String
    let type: String
    let start_time: String
    let end_time: String
    let summary: String
}

struct PhaseContent: Codable {
    let teacher_activities: [String]
    let student_activities: [String]
    let design_intents: [String]
}

struct GlobalContent: Codable {
    let objectives: [String]
    let preparations: [String]
    let key_points: [String]?
    let difficulties: [String]?
    let suggestions: [String]?
    let reflection: String?
}

struct LessonContext: Codable {
    let title: String
    let stage: String
    let subject: String
    let grade: String
    let confidence: Double
}
