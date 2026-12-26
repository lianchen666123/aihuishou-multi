import SwiftUI
import UIKit

struct ProfileListView: View {
    @EnvironmentObject private var store: ProfileStore
    @Environment(\.openWindow) private var openWindow

    @State private var activeProfile: AccountProfile?
    @State private var editorMode: ProfileEditorMode?
    @State private var pendingOpen: AccountProfile?
    @State private var pendingDelete: AccountProfile?

    private var isPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }

    private var horizontalPadding: CGFloat {
        isPad ? 32 : 20
    }

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    topBar
                    titleBlock
                    privacyStrip

                    if store.profiles.isEmpty {
                        emptyState
                    } else {
                        spacesSection
                    }

                    footer
                }
                .padding(.horizontal, horizontalPadding)
                .padding(.top, 10)
                .padding(.bottom, 36)
                .frame(maxWidth: 980)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
        }
        .tint(AppTheme.accentDeep)
        .fullScreenCover(item: $activeProfile) { profile in
            BrowserView(profileID: profile.id, presentation: .cover)
                .environmentObject(store)
        }
        .sheet(item: $editorMode, onDismiss: handleEditorDismiss) { mode in
            ProfileEditorView(
                mode: mode,
                suggestedName: store.nextSuggestedName(),
                onSaved: { saved, isNew in
                    if isNew {
                        pendingOpen = saved
                    }
                }
            )
            .environmentObject(store)
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .alert(item: $pendingDelete) { profile in
            Alert(
                title: Text("删除账号空间？"),
                message: Text("「\(profile.name)」的 Cookie、缓存和登录状态会被清除，且无法恢复。"),
                primaryButton: .destructive(Text("删除并清除数据")) {
                    store.delete(id: profile.id)
                },
                secondaryButton: .cancel(Text("取消"))
            )
        }
    }

    // MARK: - Header

    private var topBar: some View {
        HStack(spacing: 10) {
            Image("BrandMark")
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: 40, height: 40)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                .shadow(color: .black.opacity(0.10), radius: 8, x: 0, y: 4)

            VStack(alignment: .leading, spacing: 1) {
                Text("爱回收多开")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text("多账号浏览器")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(AppTheme.inkSoft)
            }

            Spacer(minLength: 8)

            Button {
                editorMode = .create
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .heavy))
                    Text("新建空间")
                        .font(.system(size: 13.5, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .frame(height: 38)
                .background(Capsule().fill(AppTheme.ink))
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("新建账号空间")
        }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("账号空间")
                .font(.system(size: isPad ? 42 : 36, weight: .heavy, design: .rounded))
                .foregroundStyle(AppTheme.ink)

            Text("为每个爱回收账号，留一个独立的浏览器空间。")
                .font(.system(size: isPad ? 16 : 15, weight: .medium))
                .foregroundStyle(AppTheme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var privacyStrip: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(AppTheme.mint)
                    .frame(width: 38, height: 38)
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x227A5A))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("账号各自独立")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text("Cookie、缓存与登录状态分别保存")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(AppTheme.inkSoft)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.white.opacity(0.76))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(0.95), lineWidth: 1)
        )
    }

    // MARK: - Spaces

    private var spacesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("我的空间")
                    .font(.system(size: 21, weight: .bold))
                    .foregroundStyle(AppTheme.ink)

                Spacer()

                Text("\(store.profiles.count) 个空间")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppTheme.inkSoft)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.white.opacity(0.82)))
            }

            LazyVGrid(
                columns: [
                    GridItem(.adaptive(minimum: 300, maximum: 480), spacing: 14, alignment: .top)
                ],
                spacing: 14
            ) {
                ForEach(store.profiles) { profile in
                    AccountCardView(
                        profile: profile,
                        onOpen: { open(profile) },
                        onEdit: { editorMode = .edit(profile) },
                        onDelete: { pendingDelete = profile }
                    )
                }

                AddSpaceCard {
                    editorMode = .create
                }
            }

            if isPad {
                ipadTip
            }
        }
    }

    private var ipadTip: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "rectangle.on.rectangle")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color(hex: 0x227A5A))
                .frame(width: 22)

            Text("iPad 提示：点击任意账号会在新窗口中打开。配合分屏或台前调度，可以并排使用多个账号空间。")
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(AppTheme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.mint.opacity(0.72))
        )
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Color.white.opacity(0.58))
                    .frame(width: 142, height: 122)
                    .rotationEffect(.degrees(-8))
                    .offset(x: -22, y: 2)

                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0xFFD98B), Color(hex: 0xFFB058)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 142, height: 122)
                    .rotationEffect(.degrees(7))
                    .offset(x: 22, y: -3)

                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(AppTheme.ink)
                    .frame(width: 142, height: 122)
                    .overlay(
                        VStack(spacing: 9) {
                            Image(systemName: "lock.shield.fill")
                                .font(.system(size: 34, weight: .semibold))
                                .foregroundStyle(.white)
                            Text("独立会话")
                                .font(.system(size: 12.5, weight: .bold))
                                .foregroundStyle(.white.opacity(0.82))
                        }
                    )
                    .shadow(color: .black.opacity(0.18), radius: 16, x: 0, y: 10)
            }
            .frame(height: 150)

            VStack(spacing: 8) {
                Text("给每个账号一个独立空间")
                    .font(.system(size: isPad ? 26 : 23, weight: .heavy, design: .rounded))
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.center)

                Text("添加空间后，用内置浏览器登录爱回收。不同空间的 Cookie 与缓存分别保存，切换账号时不用再反复退出登录。")
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundStyle(AppTheme.inkSoft)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 13) {
                onboardingStep(
                    number: "1",
                    title: "新建空间",
                    detail: "每个空间独立保存 Cookie 和缓存"
                )
                onboardingStep(
                    number: "2",
                    title: "打开并登录",
                    detail: "点击浏览器底部的扫码按钮，可以识别二维码"
                )
                onboardingStep(
                    number: "3",
                    title: "随时切换",
                    detail: "返回账号空间，继续使用另一个账号"
                )
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(AppTheme.softFill.opacity(0.84))
            )

            Button {
                editorMode = .create
            } label: {
                PrimaryButtonLabel("新建第一个账号空间", systemImage: "plus")
            }
            .buttonStyle(.plain)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(Color.white.opacity(0.80))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(Color.white.opacity(0.92), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 20, x: 0, y: 10)
    }

    private func onboardingStep(number: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(Circle().fill(AppTheme.ink))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text(detail)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(AppTheme.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 10) {
            Rectangle()
                .fill(AppTheme.line)
                .frame(height: 1)

            Text("删除账号空间会同时清除该空间的本地网页数据，无法恢复。切回账号列表不会退出登录。")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)

            Text("本应用是独立的浏览器工具，并非爱回收官方应用。请仅管理你本人有权使用的账号。")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.inkSoft.opacity(0.86))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
    }

    // MARK: - Actions

    private func handleEditorDismiss() {
        guard let profile = pendingOpen else { return }
        pendingOpen = nil
        open(profile)
    }

    private func open(_ profile: AccountProfile) {
        store.markOpened(id: profile.id)
        if isPad {
            openWindow(id: BrowserWindowID.accountBrowser, value: profile.id)
        } else {
            activeProfile = profile
        }
    }
}
