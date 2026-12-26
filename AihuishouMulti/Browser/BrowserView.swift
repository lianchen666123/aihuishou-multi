import SwiftUI
import UIKit
import WebKit

enum BrowserPresentation: Equatable {
    case cover
    case window
}

/// Resolves the live profile from the shared store before showing the browser.
/// That makes renames and colour changes appear immediately in every window.
struct BrowserView: View {
    let profileID: UUID
    let presentation: BrowserPresentation

    @EnvironmentObject private var store: ProfileStore

    var body: some View {
        if let profile = store.profile(id: profileID) {
            BrowserScreen(profile: profile, presentation: presentation)
                .id(profile.id)
        } else {
            MissingProfileView(presentation: presentation)
        }
    }
}

private enum BrowserDialog: Identifiable {
    case invalidAddress
    case clearData
    case deleteProfile

    var id: String {
        switch self {
        case .invalidAddress: return "invalidAddress"
        case .clearData: return "clearData"
        case .deleteProfile: return "deleteProfile"
        }
    }
}

private struct BrowserScreen: View {
    @EnvironmentObject private var store: ProfileStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dismissWindow) private var dismissWindow
    @Environment(\.openURL) private var openURL

    let profile: AccountProfile
    let presentation: BrowserPresentation

    @StateObject private var controller: BrowserController
    @State private var addressText: String
    @FocusState private var addressFocused: Bool
    @State private var showingScanner = false
    @State private var showingEditor = false
    @State private var dialog: BrowserDialog?

    init(profile: AccountProfile, presentation: BrowserPresentation) {
        self.profile = profile
        self.presentation = presentation
        _controller = StateObject(
            wrappedValue: BrowserController(profileID: profile.id, homeURL: profile.startURL)
        )
        _addressText = State(initialValue: profile.startURL.absoluteString)
    }

    var body: some View {
        ZStack {
            AppTheme.canvas.ignoresSafeArea()
            VStack(spacing: 0) {
                topBar
                webArea
                bottomBar
            }
        }
        .background(AppTheme.canvas)
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .onChange(of: controller.currentURLString) { _, newValue in
            if !addressFocused && !newValue.isEmpty {
                addressText = newValue
            }
        }
        .onChange(of: profile.startURL) { _, newURL in
            controller.setHomeURL(newURL)
        }
        .sheet(isPresented: $showingEditor) {
            ProfileEditorView(mode: .edit(profile), suggestedName: profile.name)
                .environmentObject(store)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .fullScreenCover(isPresented: $showingScanner) {
            QRScannerScreen(accountName: profile.name, tint: profile.tint) { url in
                addressFocused = false
                addressText = url.absoluteString
                controller.load(url)
            }
        }
        .alert(item: $dialog) { dialog in
            alert(for: dialog)
        }
    }

    // MARK: - Top chrome

    private var topBar: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Button {
                    closeBrowser()
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: presentation == .cover ? "chevron.left" : "xmark")
                            .font(.system(size: 12.5, weight: .bold))
                        Text(presentation == .cover ? "账号" : "关闭")
                            .font(.system(size: 14.5, weight: .semibold))
                    }
                    .foregroundStyle(AppTheme.ink)
                    .frame(height: 36)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel(presentation == .cover ? "返回账号列表" : "关闭窗口")

                Button {
                    addressFocused = false
                    showingEditor = true
                } label: {
                    HStack(spacing: 7) {
                        Circle()
                            .fill(profile.tint.gradient)
                            .frame(width: 11, height: 11)
                        Text(profile.name)
                            .font(.system(size: 14.5, weight: .bold))
                            .foregroundStyle(AppTheme.ink)
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9.5, weight: .heavy))
                            .foregroundStyle(AppTheme.inkSoft)
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 34)
                    .background(Capsule().fill(Color.white))
                    .overlay(Capsule().stroke(AppTheme.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .frame(maxWidth: 220)
                .accessibilityLabel("编辑账号空间 \(profile.name)")

                Menu {
                    browserMenuItems
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(AppTheme.ink)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color.white))
                        .overlay(Circle().stroke(AppTheme.line, lineWidth: 1))
                        .contentShape(Circle())
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                .accessibilityLabel("更多浏览器选项")
            }

            addressBar
        }
        .padding(.horizontal, 14)
        .padding(.top, 4)
        .padding(.bottom, 9)
    }

    private var addressIconName: String {
        if addressFocused { return "pencil" }
        return controller.currentURLString.lowercased().hasPrefix("https://") ? "lock.fill" : "globe"
    }

    private var addressBar: some View {
        HStack(spacing: 8) {
            Image(systemName: addressIconName)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(addressFocused ? AppTheme.accentDeep : AppTheme.inkSoft)
                .frame(width: 16)

            TextField("输入网址", text: $addressText)
                .font(.system(size: 13.5, weight: .medium))
                .foregroundStyle(AppTheme.ink)
                .tint(AppTheme.accentDeep)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .submitLabel(.go)
                .focused($addressFocused)
                .onSubmit(submitAddress)
                .accessibilityLabel("网址")

            if addressFocused && !addressText.isEmpty {
                Button {
                    addressText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(AppTheme.inkSoft.opacity(0.55))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("清空网址")
            }

            Button {
                addressFocused = false
                if controller.isLoading {
                    controller.stopLoading()
                } else {
                    controller.reload()
                }
            } label: {
                Image(systemName: controller.isLoading ? "xmark" : "arrow.clockwise")
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(AppTheme.softFill))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(controller.isLoading ? "停止加载" : "刷新")
        }
        .padding(.leading, 12)
        .padding(.trailing, 7)
        .frame(height: 40)
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .stroke(addressFocused ? AppTheme.accent : AppTheme.line, lineWidth: addressFocused ? 1.6 : 1)
        )
        .animation(.easeOut(duration: 0.15), value: addressFocused)
    }

    @ViewBuilder
    private var browserMenuItems: some View {
        Button {
            controller.loadHome()
        } label: {
            Label("返回首页", systemImage: "house")
        }
        Button {
            controller.reload()
        } label: {
            Label("刷新页面", systemImage: "arrow.clockwise")
        }

        Divider()

        Button {
            showingEditor = true
        } label: {
            Label("编辑账号空间", systemImage: "pencil")
        }
        Button {
            openCurrentInSafari()
        } label: {
            Label("在 Safari 中打开", systemImage: "safari")
        }

        Divider()

        Button {
            dialog = .clearData
        } label: {
            Label("清除此空间的网页数据", systemImage: "trash.slash")
        }
        Button(role: .destructive) {
            dialog = .deleteProfile
        } label: {
            Label("删除账号空间", systemImage: "trash")
        }
    }

    // MARK: - Web content

    private var webArea: some View {
        ZStack(alignment: .top) {
            WebViewContainer(webView: controller.webView)

            if let error = controller.loadError {
                BrowserLoadErrorView(
                    error: error,
                    onRetry: { controller.retry() },
                    onHome: { controller.loadHome() }
                )
            }

            if controller.isLoading && controller.estimatedProgress > 0 && controller.estimatedProgress < 1 {
                GeometryReader { proxy in
                    Rectangle()
                        .fill(AppTheme.accent)
                        .frame(
                            width: max(6, proxy.size.width * CGFloat(controller.estimatedProgress)),
                            height: 2.5
                        )
                        .animation(.easeOut(duration: 0.2), value: controller.estimatedProgress)
                }
                .frame(height: 2.5)
                .allowsHitTesting(false)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white)
        .clipped()
    }

    // MARK: - Bottom chrome

    private var bottomBar: some View {
        HStack(spacing: 0) {
            toolbarButton(systemName: "chevron.left", label: "后退", enabled: controller.canGoBack) {
                controller.goBack()
            }
            Spacer(minLength: 6)
            toolbarButton(systemName: "chevron.right", label: "前进", enabled: controller.canGoForward) {
                controller.goForward()
            }
            Spacer(minLength: 6)

            Button {
                addressFocused = false
                showingScanner = true
            } label: {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: 0xFFA24C), AppTheme.accentDeep],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 54, height: 54)
                    Image(systemName: "qrcode.viewfinder")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .shadow(color: AppTheme.accent.opacity(0.36), radius: 10, x: 0, y: 5)
                .frame(width: 56, height: 56)
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("扫一扫")
            .accessibilityHint("扫描二维码，并在当前账号空间打开")

            Spacer(minLength: 6)
            toolbarButton(systemName: "house", label: "首页") {
                controller.loadHome()
            }
            Spacer(minLength: 6)
            toolbarButton(systemName: "safari", label: "在 Safari 中打开") {
                openCurrentInSafari()
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 7)
        .padding(.bottom, 3)
        .background(
            AppTheme.canvas
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(AppTheme.line)
                        .frame(height: 1)
                }
        )
    }

    private func toolbarButton(
        systemName: String,
        label: String,
        enabled: Bool = true,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(enabled ? AppTheme.ink : AppTheme.ink.opacity(0.20))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(label)
    }

    // MARK: - Actions

    private func submitAddress() {
        guard let url = URLInputParser.webURL(from: addressText) else {
            dialog = .invalidAddress
            return
        }
        addressFocused = false
        addressText = url.absoluteString
        controller.load(url)
    }

    private func openCurrentInSafari() {
        if let url = URL(string: controller.currentURLString),
           let scheme = url.scheme?.lowercased(),
           scheme == "http" || scheme == "https" {
            openURL(url)
        } else {
            openURL(controller.homeURL)
        }
    }

    private func closeBrowser() {
        addressFocused = false
        switch presentation {
        case .cover:
            dismiss()
        case .window:
            dismissWindow()
        }
    }

    private func deleteProfile() {
        let id = profile.id
        store.delete(id: id)
        closeBrowser()
    }

    private func alert(for dialog: BrowserDialog) -> Alert {
        switch dialog {
        case .invalidAddress:
            return Alert(
                title: Text("网址格式不正确"),
                message: Text("请输入完整网址，例如 www.aihuishou.com。"),
                dismissButton: .default(Text("好"))
            )

        case .clearData:
            return Alert(
                title: Text("清除此空间的网页数据？"),
                message: Text("将清除「\(profile.name)」的 Cookie、缓存和登录状态，空间本身会保留。其他空间不会受影响。"),
                primaryButton: .destructive(Text("清除数据")) {
                    controller.clearWebsiteData()
                },
                secondaryButton: .cancel(Text("取消"))
            )

        case .deleteProfile:
            return Alert(
                title: Text("删除账号空间？"),
                message: Text("将删除「\(profile.name)」并清除它的本地网页数据，且无法恢复。"),
                primaryButton: .destructive(Text("删除")) {
                    deleteProfile()
                },
                secondaryButton: .cancel(Text("取消"))
            )
        }
    }
}

// MARK: - Supporting views

private struct WebViewContainer: UIViewRepresentable {
    let webView: WKWebView

    func makeUIView(context: Context) -> WKWebView {
        webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        // Navigation is driven by BrowserController, so there is nothing to
        // synchronise on every SwiftUI update.
    }
}

private struct BrowserLoadErrorView: View {
    let error: BrowserLoadError
    let onRetry: () -> Void
    let onHome: () -> Void

    var body: some View {
        ZStack {
            AppBackground()
            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(AppTheme.warm)
                        .frame(width: 84, height: 84)
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 34, weight: .semibold))
                        .foregroundStyle(AppTheme.accentDeep)
                }

                Text(error.title)
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.center)

                Text(error.message)
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundStyle(AppTheme.inkSoft)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(spacing: 8) {
                    Button(action: onRetry) {
                        PrimaryButtonLabel("重新加载", systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.plain)

                    Button(action: onHome) {
                        Text("返回首页")
                            .font(.system(size: 14.5, weight: .bold))
                            .foregroundStyle(AppTheme.ink)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 8)
            }
            .padding(28)
            .frame(maxWidth: 360)
        }
    }
}

private struct MissingProfileView: View {
    let presentation: BrowserPresentation

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some View {
        ZStack {
            AppBackground()
            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(AppTheme.warm)
                        .frame(width: 84, height: 84)
                    Image(systemName: "rectangle.stack.badge.minus")
                        .font(.system(size: 32, weight: .semibold))
                        .foregroundStyle(AppTheme.accentDeep)
                }
                Text("这个账号空间已不存在")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(AppTheme.ink)
                Text("它可能已在另一个窗口中被删除。")
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundStyle(AppTheme.inkSoft)
                Button {
                    switch presentation {
                    case .cover: dismiss()
                    case .window: dismissWindow()
                    }
                } label: {
                    PrimaryButtonLabel("关闭", systemImage: nil)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: 280)
            }
            .padding(28)
        }
    }
}
