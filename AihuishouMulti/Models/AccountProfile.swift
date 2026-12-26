import Foundation

/// A persistent, isolated browser space. Its `id` is also the identifier of
/// the WebKit data store that owns this space's cookies and cached data.
struct AccountProfile: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var startURL: URL
    var tint: ProfileTint
    var createdAt: Date
    var lastOpenedAt: Date?

    init(
        id: UUID = UUID(),
        name: String,
        startURL: URL,
        tint: ProfileTint,
        createdAt: Date = Date(),
        lastOpenedAt: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.startURL = startURL
        self.tint = tint
        self.createdAt = createdAt
        self.lastOpenedAt = lastOpenedAt
    }
}

extension AccountProfile {
    var initial: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.first.map { String($0) } ?? "空"
    }

    /// The built-in首页 is recognised by host and path so that a trailing slash
    /// difference does not force the "自定义网址" option in the editor.
    var usesDefaultHome: Bool {
        guard let components = URLComponents(url: startURL, resolvingAgainstBaseURL: false) else {
            return false
        }
        let host = components.host?.lowercased() ?? ""
        let path = components.path
        return host == "www.aihuishou.com"
            && (path.isEmpty || path == "/")
            && components.query == nil
            && components.fragment == nil
    }
}

enum ProfileTint: String, Codable, CaseIterable, Identifiable {
    case sunrise
    case coral
    case berry
    case iris
    case sky
    case mint
    case forest

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .sunrise: return "暖阳"
        case .coral: return "珊瑚"
        case .berry: return "莓果"
        case .iris: return "鸢尾"
        case .sky: return "晴空"
        case .mint: return "薄荷"
        case .forest: return "松林"
        }
    }
}
