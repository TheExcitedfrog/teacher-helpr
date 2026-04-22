import SwiftUI

struct SettingsView: View {
    @AppStorage("defaultAudioQuality") private var audioQuality = "标准"
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = true

    var body: some View {
        NavigationStack {
            List {
                // 录音设置
                Section("录音设置") {
                    Picker("默认音质", selection: $audioQuality) {
                        ForEach(AudioQuality.allCases, id: \.self) { quality in
                            Text(quality.rawValue).tag(quality.rawValue)
                        }
                    }
                }

                // 存储管理
                Section("存储管理") {
                    HStack {
                        Text("录音文件占用")
                        Spacer()
                        Text(calculateStorageUsage())
                            .foregroundStyle(.secondary)
                    }

                    Button("清理已导出的录音文件") {
                        // TODO: 清理逻辑
                    }
                    .foregroundStyle(.red)
                }

                // 隐私
                Section("隐私与安全") {
                    NavigationLink("隐私政策") {
                        Text("隐私政策内容")
                    }
                    NavigationLink("用户协议") {
                        Text("用户协议内容")
                    }
                }

                // 关于
                Section("关于") {
                    HStack {
                        Text("版本")
                        Spacer()
                        Text("1.0.0 (MVP-α)")
                            .foregroundStyle(.secondary)
                    }

                    Button("重新查看引导") {
                        hasCompletedOnboarding = false
                    }
                }
            }
            .navigationTitle("设置")
        }
    }

    private func calculateStorageUsage() -> String {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let recordingsDir = docs.appendingPathComponent("Recordings")
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: recordingsDir, includingPropertiesForKeys: [.fileSizeKey]
        ) else { return "0 MB" }

        let totalBytes = files.compactMap { url -> Int? in
            try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize
        }.reduce(0, +)

        let mb = Double(totalBytes) / 1_000_000
        return String(format: "%.1f MB", mb)
    }
}
