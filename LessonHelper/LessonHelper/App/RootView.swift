import SwiftUI

struct RootView: View {
    @State private var showOnboarding = !UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
    @State private var selectedTab: AppTab = .home
    @StateObject private var recordingManager = RecordingManager()

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                HomeView()
                    .tabItem {
                        Label("首页", systemImage: "house.fill")
                    }
                    .tag(AppTab.home)

                RecordsListView()
                    .tabItem {
                        Label("记录", systemImage: "folder.fill")
                    }
                    .tag(AppTab.records)

                SettingsView()
                    .tabItem {
                        Label("设置", systemImage: "gearshape.fill")
                    }
                    .tag(AppTab.settings)
            }

            // 迷你录音条（录音最小化时悬浮在 Tab 上方）
            if recordingManager.isRecording && !recordingManager.isFullScreenPresented {
                MiniRecordingBar(manager: recordingManager)
                    .transition(.move(edge: .bottom))
                    .padding(.bottom, 50) // Tab 栏高度上方
            }
        }
        .environmentObject(recordingManager)
        .fullScreenCover(isPresented: $recordingManager.isFullScreenPresented) {
            RecordingView(manager: recordingManager)
        }
        .sheet(isPresented: $showOnboarding) {
            OnboardingView(isPresented: $showOnboarding)
        }
    }
}

enum AppTab {
    case home, records, settings
}
