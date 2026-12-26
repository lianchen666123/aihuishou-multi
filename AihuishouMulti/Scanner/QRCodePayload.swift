import Foundation

/// A scanned QR code is either a safe web link or plain text. Only http(s)
/// links can be opened in the account space.
enum QRCodePayload: Equatable {
    case website(URL)
    case text(String)

    init(rawValue: String) {
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if let url = URLInputParser.webURL(from: trimmed, requireExplicitSchemeOrDot: true) {
            self = .website(url)
        } else {
            self = .text(trimmed.isEmpty ? "二维码中没有可读取的文字。" : trimmed)
        }
    }
}
