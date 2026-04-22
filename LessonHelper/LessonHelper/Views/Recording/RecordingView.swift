import SwiftUI

/// 录音界面 — 全屏 Modal，三层交互
struct RecordingView: View {
    @ObservedObject var manager: RecordingManager
    @State private var showMarkerPanel = false
    @State private var showToolbar = false
    @State private var dimScreen = false
    @State private var lastInteraction = Date()

    var body: some View {
        ZStack {
            // 背景
            Color.black.opacity(dimScreen ? 0.95 : 0.85)
                .ignoresSafeArea()
                .onTapGesture { resetDimTimer() }

            VStack(spacing: 40) {
                // 最小化手柄
                minimizeHandle

                Spacer()

                // 录音状态指示
                recordingIndicator

                // 时间
                Text(manager.formatDuration(manager.currentDuration))
                    .font(.system(size: 64, weight: .light, design: .monospaced))
                    .foregroundStyle(.white)

                // 波形（极简）
                WaveformView(level: manager.audioLevel)
                    .frame(height: 40)
                    .padding(.horizontal, 40)
                    .opacity(dimScreen ? 0 : 1)

                Spacer()

                // 主操作按钮
                controlButtons

                // 上滑工具栏（第二层）
                if showToolbar {
                    toolbarView
                        .transition(.move(edge: .bottom))
                }
            }
            .padding()

            // 标记面板（第三层）
            if showMarkerPanel {
                markerPanelOverlay
            }
        }
        .onAppear { startDimTimer() }
        .onLongPressGesture(minimumDuration: 0.5) {
            // 长按 0.5 秒 → 快速标记
            addQuickMarker()
        }
    }

    // MARK: - 最小化手柄
    private var minimizeHandle: some View {
        Button {
            manager.minimize()
        } label: {
            VStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(.white.opacity(0.4))
                    .frame(width: 40, height: 5)
                Text("下滑最小化")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
    }

    // MARK: - 录音指示灯
    private var recordingIndicator: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(manager.isPaused ? .yellow : .red)
                .frame(width: 12, height: 12)
                .shadow(color: manager.isPaused ? .yellow : .red, radius: 4)

            Text(manager.isPaused ? "已暂停" : "正在录音")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.8))
        }
    }

    // MARK: - 控制按钮（暂停/标记/结束）
    private var controlButtons: some View {
        HStack(spacing: 50) {
            // 暂停/恢复
            Button {
                resetDimTimer()
                if manager.isPaused {
                    manager.resumeRecording()
                } else {
                    manager.pauseRecording()
                }
            } label: {
                VStack(spacing: 6) {
                    Image(systemName: manager.isPaused ? "play.fill" : "pause.fill")
                        .font(.title2)
                    Text(manager.isPaused ? "继续" : "暂停")
                        .font(.caption)
                }
                .foregroundStyle(.white)
                .frame(width: 70, height: 70)
            }

            // 标记
            Button {
                resetDimTimer()
                withAnimation(.spring()) {
                    showMarkerPanel.toggle()
                }
            } label: {
                VStack(spacing: 6) {
                    Image(systemName: "bookmark.fill")
                        .font(.title2)
                    Text("标记")
                        .font(.caption)
                }
                .foregroundStyle(.yellow)
                .frame(width: 70, height: 70)
            }

            // 结束
            Button {
                resetDimTimer()
                let _ = manager.stopRecording()
            } label: {
                VStack(spacing: 6) {
                    Image(systemName: "stop.fill")
                        .font(.title2)
                    Text("结束")
                        .font(.caption)
                }
                .foregroundStyle(.white)
                .frame(width: 70, height: 70)
                .background(Circle().fill(.red.opacity(0.3)))
            }
        }
        .padding(.bottom, 20)

        // 上滑展开工具栏提示
        Button {
            withAnimation { showToolbar.toggle() }
        } label: {
            Image(systemName: showToolbar ? "chevron.down" : "chevron.up")
                .foregroundStyle(.white.opacity(0.4))
                .padding(8)
        }
    }

    // MARK: - 工具栏（第二层）
    private var toolbarView: some View {
        HStack(spacing: 20) {
            toolbarButton(icon: "camera.fill", label: "拍照") {
                // TODO: 拍照功能 MVP-β
            }
            toolbarButton(icon: "note.text", label: "笔记") {
                // TODO: 快速笔记 MVP-β
            }
            toolbarButton(icon: "battery.25", label: "省电") {
                dimScreen.toggle()
            }
            toolbarButton(icon: "waveform", label: "音质") {
                // TODO: 音质切换
            }
        }
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func toolbarButton(icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.title3)
                Text(label)
                    .font(.caption2)
            }
            .foregroundStyle(.white)
            .frame(width: 60, height: 50)
        }
    }

    // MARK: - 标记面板（第三层）
    private var markerPanelOverlay: some View {
        VStack {
            Spacer()
            HStack(spacing: 12) {
                ForEach(Marker.presetLabels, id: \.self) { label in
                    Button {
                        addMarker(label: label)
                        withAnimation { showMarkerPanel = false }
                    } label: {
                        Text(label)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(.yellow.opacity(0.2))
                            .foregroundStyle(.yellow)
                            .clipShape(Capsule())
                    }
                }
            }
            .padding()
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .padding(.bottom, 160)
        }
        .transition(.opacity)
    }

    // MARK: - 标记操作
    private func addMarker(label: String) {
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.impactOccurred()
        // TODO: 保存标记到 SwiftData
        print("🏷 标记: \(label) @ \(manager.formatDuration(manager.currentDuration))")
    }

    private func addQuickMarker() {
        let impact = UIImpactFeedbackGenerator(style: .heavy)
        impact.impactOccurred()
        addMarker(label: "⭐ 关键时刻")
    }

    // MARK: - 自动降低亮度
    private func startDimTimer() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) {
            if Date().timeIntervalSince(lastInteraction) >= 30 {
                withAnimation { dimScreen = true }
            }
        }
    }

    private func resetDimTimer() {
        lastInteraction = Date()
        if dimScreen { withAnimation { dimScreen = false } }
        startDimTimer()
    }
}

// MARK: - 极简波形
struct WaveformView: View {
    let level: Float // -160 ~ 0

    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 3) {
                ForEach(0..<20, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(.white.opacity(0.6))
                        .frame(width: 3, height: barHeight(index: i, totalWidth: geo.size.height))
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func barHeight(index: Int, totalWidth: CGFloat) -> CGFloat {
        let normalized = CGFloat((level + 160) / 160) // 0~1
        let base = totalWidth * 0.15
        let variation = totalWidth * 0.85 * normalized
        let randomFactor = CGFloat.random(in: 0.3...1.0)
        return max(base, base + variation * randomFactor)
    }
}

// MARK: - 迷你录音条
struct MiniRecordingBar: View {
    @ObservedObject var manager: RecordingManager

    var body: some View {
        HStack(spacing: 12) {
            // 录音指示
            Circle()
                .fill(.red)
                .frame(width: 8, height: 8)

            Text("录音中")
                .font(.subheadline)
                .fontWeight(.medium)

            Text(manager.formatDuration(manager.currentDuration))
                .font(.subheadline.monospaced())
                .foregroundStyle(.secondary)

            Spacer()

            // 快捷操作
            Button {
                let impact = UIImpactFeedbackGenerator(style: .medium)
                impact.impactOccurred()
                // TODO: 添加标记
            } label: {
                Image(systemName: "bookmark.fill")
                    .foregroundStyle(.yellow)
            }

            Button {
                let _ = manager.stopRecording()
            } label: {
                Image(systemName: "stop.fill")
                    .foregroundStyle(.red)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(radius: 4)
        .padding(.horizontal)
        .onTapGesture {
            manager.expand()
        }
    }
}
