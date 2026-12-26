import Foundation

/// Converts what a person types (or what a QR code contains) into a web URL.
/// Only http and https are accepted; dangerous schemes such as javascript:
/// are never loaded in the embedded browser.
enum URLInputParser {
    static let homeURL = URL(string: "https://www.aihuishou.com/")!

    static func webURL(from rawInput: String, requireExplicitSchemeOrDot: Bool = false) -> URL? {
        let trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let lowercased = trimmed.lowercased()
        let candidate: String

        if lowercased.hasPrefix("http://") || lowercased.hasPrefix("https://") {
            candidate = trimmed
        } else if trimmed.contains("://") {
            // A scheme other than http(s), for example ftp:// or file://.
            return nil
        } else {
            let hostPart = trimmed
                .split(separator: "/", maxSplits: 1, omittingEmptySubsequences: false)
                .first
                .map(String.init) ?? trimmed
            let hasDot = hostPart.contains(".")
            let hasWhitespace = trimmed.rangeOfCharacter(from: .whitespacesAndNewlines) != nil
            guard !hasWhitespace, hasDot || hostPart.lowercased() == "localhost" else {
                return nil
            }
            if requireExplicitSchemeOrDot && !hasDot {
                return nil
            }
            candidate = "https://" + trimmed
        }

        guard
            let components = URLComponents(string: candidate),
            let scheme = components.scheme?.lowercased(),
            scheme == "http" || scheme == "https",
            let host = components.host,
            !host.isEmpty
        else {
            return nil
        }

        return components.url
    }

    static func displayHost(for url: URL) -> String {
        guard let host = url.host, !host.isEmpty else { return url.absoluteString }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }
}
