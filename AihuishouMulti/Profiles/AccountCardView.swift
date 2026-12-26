import SwiftUI

struct AccountCardView: View {
    let profile: AccountProfile
    let onOpen: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Button(action: onOpen) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top, spacing: 12) {
                        SpaceAvatar(tint: profile.tint, size: 52)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(profile.name)
                                .font(.system(size: 18.5, weight: .bold))
                                .foregroundStyle(AppTheme.ink)
                                .lineLimit(1)

                            Text(lastOpenedText)
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(AppTheme.inkSoft)
                                .lineLimit(1)
                        }
                        .padding(.top, 1)

                        Spacer(minLength: 30)
                    }

                    HStack(spacing: 7) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 9.5, weight: .bold))
                        Text("独立会话")
                            .font(.system(size: 11.5, weight: .semibold))
                            .lineLimit(1)

                        Text("·")
                            .font(.system(size: 12, weight: .bold))

                        Text(URLInputParser.displayHost(for: profile.startURL))
                            .font(.system(size: 11.5, weight: .medium))
                            .lineLimit(1)

                        Spacer(minLength: 4)

                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(AppTheme.ink)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(AppTheme.softFill))
                    }
                    .foregroundStyle(AppTheme.inkSoft)
                }
                .padding(17)
                .frame(maxWidth: .infinity, minHeight: 168, alignment: .topLeading)
                .background(cardBackground)
                .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("打开账号空间 \(profile.name)，\(lastOpenedText)")
            .accessibilityHint("使用这个空间独立的 Cookie 和缓存")

            Menu {
                Button {
                    onEdit()
                } label: {
                    Label("编辑账号信息", systemImage: "pencil")
                }

                Divider()

                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Label("删除账号空间", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(AppTheme.softFill))
                    .contentShape(Circle())
            }
            .padding(.top, 14)
            .padding(.trailing, 14)
            .accessibilityLabel("\(profile.name) 的更多操作")
        }
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 26, style: .continuous)
            .fill(Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(Color.white, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.065), radius: 18, x: 0, y: 8)
    }

    private var lastOpenedText: String {
        guard let lastOpenedAt = profile.lastOpenedAt else {
            return "尚未打开"
        }
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.unitsStyle = .full
        return "上次打开：" + formatter.localizedString(for: lastOpenedAt, relativeTo: Date())
    }
}

struct AddSpaceCard: View {
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(AppTheme.ink)
                        .frame(width: 42, height: 42)
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .heavy))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("新建账号空间")
                        .font(.system(size: 16.5, weight: .bold))
                        .foregroundStyle(AppTheme.ink)
                    Text("为另一个账号准备独立的浏览器环境")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(AppTheme.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity, minHeight: 168, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(Color.white.opacity(0.40))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .strokeBorder(
                        AppTheme.ink.opacity(0.18),
                        style: StrokeStyle(lineWidth: 1.5, dash: [7, 6])
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("新建账号空间")
    }
}
