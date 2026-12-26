import SwiftUI
import UIKit

enum ProfileEditorMode: Identifiable {
    case create
    case edit(AccountProfile)

    var id: String {
        switch self {
        case .create:
            return "create"
        case .edit(let profile):
            return profile.id.uuidString
        }
    }
}

/// Creates a new account space or edits an existing one. The space's UUID is
/// never changed here, so its WebKit data store stays connected to it.
struct ProfileEditorView: View {
    private enum Field: Hashable {
        case name
        case url
    }

    @EnvironmentObject private var store: ProfileStore
    @Environment(\.dismiss) private var dismiss

    let mode: ProfileEditorMode
    let onSaved: (AccountProfile, Bool) -> Void

    @State private var name: String
    @State private var tint: ProfileTint
    @State private var usesCustomURL: Bool
    @State private var customURL: String
    @State private var errorMessage: String?
    @FocusState private var focusedField: Field?

    init(
        mode: ProfileEditorMode,
        suggestedName: String = "账号 1",
        onSaved: @escaping (AccountProfile, Bool) -> Void = { _, _ in }
    ) {
        self.mode = mode
        self.onSaved = onSaved

        switch mode {
        case .create:
            _name = State(initialValue: suggestedName)
            _tint = State(initialValue: .sunrise)
            _usesCustomURL = State(initialValue: false)
            _customURL = State(initialValue: "")
        case .edit(let profile):
            let usesHome = profile.usesDefaultHome
            _name = State(initialValue: profile.name)
            _tint = State(initialValue: profile.tint)
            _usesCustomURL = State(initialValue: !usesHome)
            _customURL = State(initialValue: usesHome ? "" : profile.startURL.absoluteString)
        }
    }

    private var isCreating: Bool {
        if case .create = mode { return true }
        return false
    }

    private var navigationTitle: String {
        isCreating ? "新建账号空间" : "编辑账号空间"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        previewCard
                        nameSection
                        startPageSection
                        tintSection
                        privacyNote

                        if let errorMessage {
                            errorBanner(errorMessage)
                        }

                        Button {
                            save()
                        } label: {
                            PrimaryButtonLabel(
                                isCreating ? "创建账号空间" : "保存修改",
                                systemImage: isCreating ? "plus" : "checkmark"
                            )
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 2)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 18)
                    .padding(.bottom, 34)
                    .frame(maxWidth: 600)
                    .frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AppTheme.ink)
                }
            }
            .toolbarBackground(AppTheme.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .onChange(of: name) { _, newValue in
                if newValue.count > 20 {
                    name = String(newValue.prefix(20))
                }
            }
        }
        .tint(AppTheme.accentDeep)
    }

    // MARK: - Sections

    private var previewCard: some View {
        HStack(spacing: 14) {
            SpaceAvatar(tint: tint, size: 56)
            VStack(alignment: .leading, spacing: 3) {
                Text(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "未命名空间" : name)
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(1)
                Text(isCreating ? "将使用一个全新的独立会话" : "修改信息不会清除已保存的登录状态")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(AppTheme.inkSoft)
                    .lineLimit(2)
            }
            Spacer(minLength: 4)
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(AppTheme.accentDeep)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(AppTheme.line, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 14, x: 0, y: 6)
    }

    private var nameSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("账号名称")

            HStack(spacing: 10) {
                Image(systemName: "person.text.rectangle")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AppTheme.inkSoft)
                    .frame(width: 20)

                TextField("例如：主账号、门店账号", text: $name)
                    .font(.system(size: 15.5, weight: .semibold))
                    .foregroundStyle(AppTheme.ink)
                    .tint(AppTheme.accentDeep)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.next)
                    .focused($focusedField, equals: .name)
                    .onSubmit {
                        focusedField = usesCustomURL ? .url : nil
                    }

                Text("\(name.count)/20")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(AppTheme.inkSoft.opacity(0.8))
            }
            .padding(.horizontal, 14)
            .frame(height: 50)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(focusedField == .name ? AppTheme.accent : AppTheme.line, lineWidth: focusedField == .name ? 1.6 : 1)
            )
        }
    }

    private var startPageSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("启动页面")

            Picker("启动页面", selection: $usesCustomURL) {
                Text("爱回收首页").tag(false)
                Text("自定义网址").tag(true)
            }
            .pickerStyle(.segmented)
            .tint(AppTheme.accentDeep)

            if usesCustomURL {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 10) {
                        Image(systemName: "link")
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(AppTheme.inkSoft)
                            .frame(width: 20)

                        TextField("https://www.aihuishou.com/", text: $customURL)
                            .font(.system(size: 14.5, weight: .medium))
                            .foregroundStyle(AppTheme.ink)
                            .tint(AppTheme.accentDeep)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.URL)
                            .submitLabel(.done)
                            .focused($focusedField, equals: .url)
                            .onSubmit(save)
                            .accessibilityLabel("自定义启动网址")
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 50)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.white)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(focusedField == .url ? AppTheme.accent : AppTheme.line, lineWidth: focusedField == .url ? 1.6 : 1)
                    )

                    Text("打开这个空间时会先访问这个网址；可以随时在浏览器内继续前往其他页面。")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(AppTheme.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 4)
                }
            } else {
                HStack(spacing: 11) {
                    Image(systemName: "house.fill")
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(AppTheme.accentDeep)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(AppTheme.warm))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("爱回收官网首页")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(AppTheme.ink)
                        Text(URLInputParser.homeURL.absoluteString)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(AppTheme.inkSoft)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 4)
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Color(hex: 0x28A06C))
                }
                .padding(.horizontal, 14)
                .frame(height: 58)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.white)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(AppTheme.line, lineWidth: 1)
                )
            }
        }
    }

    private var tintSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            sectionTitle("空间颜色")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 11) {
                    ForEach(ProfileTint.allCases) { item in
                        Button {
                            tint = item
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(item.gradient)
                                    .frame(width: 40, height: 40)
                                if tint == item {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 14, weight: .heavy))
                                        .foregroundStyle(.white)
                                }
                            }
                            .padding(4)
                            .overlay(
                                Circle()
                                    .stroke(tint == item ? AppTheme.ink : Color.clear, lineWidth: 2)
                            )
                            .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(item.displayName)色")
                        .accessibilityAddTraits(tint == item ? [.isSelected] : [])
                    }
                }
                .padding(.horizontal, 2)
                .padding(.vertical, 3)
            }

            Text("颜色只用于区分空间，不会影响网页内容。")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.inkSoft)
                .padding(.horizontal, 4)
        }
    }

    private var privacyNote: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(AppTheme.accentDeep)
                .frame(width: 20)

            Text(isCreating
                 ? "新空间使用独立的 Cookie、缓存和本地存储，不会带入其他空间的登录状态。"
                 : "修改名称、颜色或启动页不会清除此空间已有的登录状态。")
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

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(AppTheme.inkSoft)
            .padding(.leading, 4)
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.circle.fill")
                .font(.system(size: 14, weight: .semibold))
            Text(message)
                .font(.system(size: 12.5, weight: .semibold))
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(AppTheme.danger)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(hex: 0xFBEAE6))
        )
    }

    // MARK: - Saving

    private func fail(_ message: String, field: Field) {
        errorMessage = message
        focusedField = field
    }

    private func save() {
        errorMessage = nil

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            fail("请先填写账号名称。", field: .name)
            return
        }
        guard trimmedName.count <= 20 else {
            fail("账号名称最多 20 个字。", field: .name)
            return
        }

        let editingID: UUID?
        if case .edit(let original) = mode {
            editingID = original.id
        } else {
            editingID = nil
        }

        let hasDuplicateName = store.profiles.contains { profile in
            profile.id != editingID
                && profile.name.localizedCaseInsensitiveCompare(trimmedName) == .orderedSame
        }
        guard !hasDuplicateName else {
            fail("已经有同名的账号空间，换个名字试试。", field: .name)
            return
        }

        let startURL: URL
        if usesCustomURL {
            guard let parsed = URLInputParser.webURL(from: customURL) else {
                fail("请输入有效网址，例如 www.aihuishou.com。", field: .url)
                return
            }
            startURL = parsed
        } else {
            startURL = URLInputParser.homeURL
        }

        focusedField = nil

        switch mode {
        case .create:
            let created = store.addProfile(name: trimmedName, startURL: startURL, tint: tint)
            onSaved(created, true)
        case .edit(let original):
            var updated = original
            updated.name = trimmedName
            updated.startURL = startURL
            updated.tint = tint
            store.update(updated)
            onSaved(updated, false)
        }

        dismiss()
    }
}
