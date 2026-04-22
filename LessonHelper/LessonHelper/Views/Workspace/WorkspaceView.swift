import SwiftUI

/// 工作空间 — Tab 式浏览编辑（逐字稿/教案/评课/录音）
struct WorkspaceView: View {
    let lesson: LessonRecord
    @State private var selectedTab: WorkspaceTab = .transcript

    var body: some View {
        VStack(spacing: 0) {
            // Tab 栏
            tabBar

            // 内容区
            TabView(selection: $selectedTab) {
                TranscriptTabView(lesson: lesson)
                    .tag(WorkspaceTab.transcript)

                LessonPlanTabView(lesson: lesson)
                    .tag(WorkspaceTab.lessonPlan)

                AudioPlayerTabView(lesson: lesson)
                    .tag(WorkspaceTab.audio)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        }
        .navigationTitle(lesson.displayTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    // TODO: 导出
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
            }
        }
        .onAppear {
            // 首次进入：如果角色未确认，默认显示逐字稿
            // 再次进入：如果教案已生成，默认显示教案
            if lesson.status == .completed {
                selectedTab = .lessonPlan
            }
        }
    }

    // MARK: - Tab 栏
    private var tabBar: some View {
        HStack(spacing: 0) {
            tabButton(.transcript, icon: "doc.text", label: "逐字稿")

            if lesson.status == .completed || lesson.status == .transcribed {
                tabButton(.lessonPlan, icon: "doc.richtext", label: "教案")
            }

            tabButton(.audio, icon: "waveform", label: "录音")
        }
        .padding(.horizontal)
        .padding(.top, 8)
    }

    private func tabButton(_ tab: WorkspaceTab, icon: String, label: String) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { selectedTab = tab }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.subheadline)
                Text(label)
                    .font(.caption)
            }
            .foregroundStyle(selectedTab == tab ? .blue : .secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                selectedTab == tab
                ? Color.blue.opacity(0.1)
                : Color.clear
            )
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }
}

enum WorkspaceTab {
    case transcript, lessonPlan, evaluation, audio
}

// MARK: - 逐字稿 Tab
struct TranscriptTabView: View {
    let lesson: LessonRecord

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                if let segments = lesson.segments, !segments.isEmpty {
                    ForEach(segments) { segment in
                        TranscriptSegmentRow(segment: segment)
                    }
                } else {
                    VStack(spacing: 16) {
                        Image(systemName: "text.bubble")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("暂无转录内容")
                            .foregroundStyle(.secondary)
                        if lesson.status == .recorded {
                            Button("开始处理") {
                                // TODO: 触发处理流程
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 60)
                }
            }
            .padding()
        }
    }
}

struct TranscriptSegmentRow: View {
    let segment: TranscriptSegment

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            // 角色标签
            Text(segment.speaker.rawValue)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(segment.speaker == .teacher ? .blue : .orange)
                .frame(width: 36)

            VStack(alignment: .leading, spacing: 4) {
                Text(segment.text)
                    .font(.body)

                Text(formatTime(segment.startTime))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        // 右滑操作（iOS 惯例）
        .swipeActions(edge: .trailing) {
            Button("切换角色") {
                // TODO: 切换 teacher ↔ student
            }
            .tint(.purple)

            Button("删除", role: .destructive) {
                // TODO: 删除段落
            }
        }
    }

    private func formatTime(_ time: TimeInterval) -> String {
        let min = Int(time) / 60
        let sec = Int(time) % 60
        return String(format: "%02d:%02d", min, sec)
    }
}

// MARK: - 教案 Tab
struct LessonPlanTabView: View {
    let lesson: LessonRecord

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if lesson.status == .transcribed {
                    // 待选学段生成教案
                    stageSelectionCard
                } else if lesson.status == .completed {
                    // 显示教案内容
                    Text("教案内容加载中...")
                        .foregroundStyle(.secondary)
                    // TODO: 渲染完整教案
                } else {
                    Text("请先完成转录")
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
        }
    }

    private var stageSelectionCard: some View {
        VStack(spacing: 16) {
            Text("🤖 AI 已完成转录")
                .font(.headline)
            Text("选择学段以生成教案")
                .foregroundStyle(.secondary)

            HStack(spacing: 12) {
                ForEach(Stage.allCases, id: \.self) { stage in
                    Button {
                        // TODO: 选择学段 → 生成教案
                    } label: {
                        Text(stage.rawValue)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(.blue.opacity(0.1))
                            .foregroundStyle(.blue)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - 录音播放 Tab
struct AudioPlayerTabView: View {
    let lesson: LessonRecord

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "waveform.circle")
                .font(.system(size: 80))
                .foregroundStyle(.secondary)
            Text("录音播放器")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text("\(Int(lesson.duration / 60)) 分钟")
                .foregroundStyle(.tertiary)
            // TODO: 播放控件 + 时间轴 + 标记点
            Spacer()
        }
    }
}
