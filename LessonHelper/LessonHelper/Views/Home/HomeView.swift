import SwiftUI
import SwiftData

struct HomeView: View {
    @EnvironmentObject var recordingManager: RecordingManager
    @Query(sort: \LessonRecord.createdAt, order: .reverse) private var lessons: [LessonRecord]
    @State private var showEnvironmentWarning = false
    @State private var environmentMessage = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // 录音大按钮
                    recordButton
                    // 最近记录
                    recentRecords
                }
                .padding()
            }
            .navigationTitle("教案助手")
        }
    }

    // MARK: - 录音按钮
    private var recordButton: some View {
        Button {
            if recordingManager.isRecording {
                recordingManager.expand()
            } else {
                startRecording()
            }
        } label: {
            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(recordingManager.isRecording
                              ? Color.gray.opacity(0.3)
                              : Color.red.opacity(0.1))
                        .frame(width: 100, height: 100)

                    Image(systemName: recordingManager.isRecording
                          ? "waveform" : "mic.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(recordingManager.isRecording
                                        ? .gray : .red)
                }

                Text(recordingManager.isRecording ? "录音进行中" : "开始听课录音")
                    .font(.headline)
                    .foregroundStyle(recordingManager.isRecording ? .secondary : .primary)
            }
        }
        .disabled(false)
        .padding(.top, 20)
        .alert("环境提示", isPresented: $showEnvironmentWarning) {
            Button("知道了，继续录音") { performStartRecording() }
            Button("取消", role: .cancel) {}
        } message: {
            Text(environmentMessage)
        }
    }

    // MARK: - 最近记录
    private var recentRecords: some View {
        VStack(alignment: .leading, spacing: 12) {
            if lessons.isEmpty {
                emptyState
            } else {
                HStack {
                    Text("最近记录")
                        .font(.headline)
                    Spacer()
                    NavigationLink("查看全部 →") {
                        RecordsListView()
                    }
                    .font(.subheadline)
                }

                ForEach(lessons.prefix(5)) { lesson in
                    NavigationLink {
                        WorkspaceView(lesson: lesson)
                    } label: {
                        LessonCardView(lesson: lesson)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - 空状态
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)
            Text("还没有听课记录")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text("点击上方按钮，开始第一次听课录音吧 ☝️")
                .font(.subheadline)
                .foregroundStyle(.tertiary)
        }
        .padding(.top, 40)
    }

    // MARK: - 录音启动逻辑
    private func startRecording() {
        let status = recordingManager.checkEnvironment()
        if status.hasIssue {
            environmentMessage = status.issueMessage ?? ""
            showEnvironmentWarning = true
        } else {
            performStartRecording()
        }
    }

    private func performStartRecording() {
        recordingManager.startRecording()
    }
}

// MARK: - 记录卡片
struct LessonCardView: View {
    let lesson: LessonRecord

    var body: some View {
        HStack(spacing: 12) {
            // 状态图标
            statusIcon
                .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 4) {
                Text(lesson.displayTitle)
                    .font(.body)
                    .fontWeight(.medium)
                    .lineLimit(1)

                HStack(spacing: 8) {
                    if !lesson.subject.isEmpty {
                        Text(lesson.subject)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if lesson.duration > 0 {
                        Text("\(Int(lesson.duration / 60))分钟")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                HStack {
                    Text(lesson.date, style: .date)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)

                    statusBadge
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    @ViewBuilder
    private var statusIcon: some View {
        switch lesson.status {
        case .recording, .paused:
            Image(systemName: "waveform.circle.fill")
                .font(.title2).foregroundStyle(.red)
        case .recorded:
            Image(systemName: "clock.circle.fill")
                .font(.title2).foregroundStyle(.orange)
        case .processing:
            Image(systemName: "gearshape.circle.fill")
                .font(.title2).foregroundStyle(.blue)
        case .transcribed:
            Image(systemName: "text.bubble.fill")
                .font(.title2).foregroundStyle(.purple)
        case .completed:
            Image(systemName: "doc.text.fill")
                .font(.title2).foregroundStyle(.green)
        case .failed:
            Image(systemName: "exclamationmark.circle.fill")
                .font(.title2).foregroundStyle(.red)
        }
    }

    private var statusBadge: some View {
        Text(lesson.statusText)
            .font(.caption2)
            .fontWeight(.medium)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(statusColor.opacity(0.15))
            .foregroundStyle(statusColor)
            .clipShape(Capsule())
    }

    private var statusColor: Color {
        switch lesson.status {
        case .recording, .paused: return .red
        case .recorded: return .orange
        case .processing: return .blue
        case .transcribed: return .purple
        case .completed: return .green
        case .failed: return .red
        }
    }
}
