import SwiftUI

enum BrowserWindowID {
    static let accountBrowser = "account-browser"
}

@main
struct AihuishouMultiApp: App {
    @StateObject private var store = ProfileStore()

    var body: some Scene {
        WindowGroup {
            ProfileListView()
                .environmentObject(store)
        }

        // On iPadOS each value opens its own window, so several isolated
        // account spaces can be visible side by side. On iPhone the app uses
        // ProfileListView's full-screen cover instead.
        WindowGroup("账号窗口", id: BrowserWindowID.accountBrowser, for: UUID.self) { $profileID in
            BrowserWindowRoot(profileID: $profileID)
                .environmentObject(store)
        }
    }
}

private struct BrowserWindowRoot: View {
    @Binding var profileID: UUID?

    var body: some View {
        if let profileID {
            BrowserView(profileID: profileID, presentation: .window)
        } else {
            EmptyAccountWindowView()
        }
    }
}

private struct EmptyAccountWindowView: View {
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some View {
        ZStack {
            AppBackground()
            VStack(spacing: 15) {
                ZStack {
                    Circle()
                        .fill(AppTheme.warm)
                        .frame(width: 86, height: 86)
                    Image(systemName: "rectangle.stack.badge.plus")
                        .font(.system(size: 34, weight: .semibold))
                        .foregroundStyle(AppTheme.accentDeep)
                }

                Text("从「账号空间」打开一个账号")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.center)

                Text("点选任意账号，它会在自己的窗口里打开，并继续使用该账号独立的 Cookie 与缓存。")
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundStyle(AppTheme.inkSoft)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    dismissWindow()
                } label: {
                    PrimaryButtonLabel("关闭这个窗口", systemImage: nil)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: 280)
                .padding(.top, 6)
            }
            .padding(28)
            .frame(maxWidth: 380)
        }
    }
}
