import SwiftUI

struct OnboardingView: View {
    @Binding var isPresented: Bool
    @State private var currentPage = 0

    var body: some View {
        VStack {
            TabView(selection: $currentPage) {
                // 第一页
                onboardingPage(
                    icon: "mic.fill",
                    iconColor: .red,
                    title: "一键录音",
                    subtitle: "按下按钮直接开始录音\n不需要填写任何信息"
                ).tag(0)

                // 第二页
                onboardingPage(
                    icon: "person.2.fill",
                    iconColor: .blue,
                    title: "AI 区分老师和学生",
                    subtitle: "自动识别不同说话人\n教师发言和学生互动一目了然"
                ).tag(1)

                // 第三页
                onboardingPage(
                    icon: "doc.text.fill",
                    iconColor: .green,
                    title: "一键生成教案",
                    subtitle: "AI 自动整理为标准教案格式\n导出 Word 直接使用"
                ).tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))

            // 底部按钮
            Button {
                if currentPage < 2 {
                    withAnimation { currentPage += 1 }
                } else {
                    completeOnboarding()
                }
            } label: {
                Text(currentPage < 2 ? "下一步" : "开始使用")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(currentPage < 2 ? Color.blue : Color.green)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .padding(.horizontal, 30)
            .padding(.bottom, 20)

            if currentPage < 2 {
                Button("跳过") {
                    completeOnboarding()
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.bottom, 10)
            }
        }
    }

    private func onboardingPage(icon: String, iconColor: Color, title: String, subtitle: String) -> some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: icon)
                .font(.system(size: 80))
                .foregroundStyle(iconColor)
            Text(title)
                .font(.title)
                .fontWeight(.bold)
            Text(subtitle)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding()
    }

    private func completeOnboarding() {
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        isPresented = false
    }
}
