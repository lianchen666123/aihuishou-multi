import AVFoundation
import PhotosUI
import SwiftUI
import UIKit

private enum ScannerPermissionState: Equatable {
    case checking
    case authorized
    case denied
    case unavailable
    case failed(String)
}

/// Full-screen QR scanner. A detected web link is offered to the caller, which
/// opens it in the account space that presented this screen.
struct QRScannerScreen: View {
    let accountName: String
    let tint: ProfileTint
    let onOpenURL: (URL) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openSystemURL

    @State private var permissionState: ScannerPermissionState = .checking
    @State private var didPrepareCamera = false
    @State private var scanNonce = UUID()
    @State private var scannedPayload: QRCodePayload?
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var photoMessage: String?
    @State private var didCopy = false

    var body: some View {
        ZStack {
            if let payload = scannedPayload {
                resultView(payload)
                    .transition(.opacity)
            } else {
                scannerView
                    .transition(.opacity)
            }
        }
        .background(Color.black.ignoresSafeArea())
        .onAppear {
            prepareCameraIfNeeded()
        }
        .onChange(of: selectedPhoto) { _, newItem in
            guard let newItem else { return }
            decodePhoto(newItem)
        }
    }

    // MARK: - Camera scanner

    private var scannerView: some View {
        ZStack {
            if permissionState == .authorized {
                Color.black

                QRCodeScannerView(
                    onCode: { value in receiveCode(value) },
                    onFailure: { message in handleCameraFailure(message) }
                )
                .id(scanNonce)
                .ignoresSafeArea()

                ScannerMaskOverlay()
                    .ignoresSafeArea()
                    .allowsHitTesting(false)

                VStack(spacing: 0) {
                    scannerHeader(light: true)
                    Spacer(minLength: 8)
                    cameraFooter
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
            } else {
                AppBackground()

                VStack(spacing: 0) {
                    scannerHeader(light: false)
                    Spacer(minLength: 10)
                    permissionPanel
                    Spacer(minLength: 10)
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
            }
        }
    }

    private func scannerHeader(light: Bool) -> some View {
        let foreground = light ? Color.white : AppTheme.ink
        let fill = light ? Color.white.opacity(0.16) : Color.white
        let stroke = light ? Color.white.opacity(0.20) : AppTheme.line

        return HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(foreground)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(fill))
                    .overlay(Circle().stroke(stroke, lineWidth: 1))
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("关闭扫码")

            Spacer()

            Text("扫一扫")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(foreground)

            Spacer()

            Color.clear
                .frame(width: 40, height: 40)
        }
        .padding(.top, 4)
    }

    private var cameraFooter: some View {
        VStack(spacing: 13) {
            Text("将二维码放入框内，识别后会在当前账号空间打开")
                .font(.system(size: 13.5, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.88))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                Label("从相册选择二维码", systemImage: "photo.on.rectangle.angled")
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .frame(height: 44)
                    .background(Capsule().fill(Color.white.opacity(0.16)))
                    .overlay(Capsule().stroke(Color.white.opacity(0.20), lineWidth: 1))
            }
            .buttonStyle(.plain)

            if let photoMessage {
                Text(photoMessage)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Color(hex: 0xFFD1AA))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.bottom, 6)
    }

    private func handleCameraFailure(_ message: String) {
        permissionState = .failed(message)
    }

    private func prepareCameraIfNeeded() {
        guard !didPrepareCamera else { return }
        didPrepareCamera = true

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            finishCameraPreparation(granted: true)
        case .notDetermined:
            permissionState = .checking
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    finishCameraPreparation(granted: granted)
                }
            }
        case .denied, .restricted:
            permissionState = .denied
        @unknown default:
            permissionState = .denied
        }
    }

    private func finishCameraPreparation(granted: Bool) {
        guard granted else {
            permissionState = .denied
            return
        }
        permissionState = AVCaptureDevice.default(for: .video) == nil ? .unavailable : .authorized
    }

    // MARK: - Permission panel

    private var panelIcon: String {
        switch permissionState {
        case .failed:
            return "exclamationmark.triangle.fill"
        default:
            return "camera.fill"
        }
    }

    private var panelTitle: String {
        switch permissionState {
        case .checking:
            return "正在准备相机"
        case .denied:
            return "需要相机权限"
        case .unavailable:
            return "未检测到可用相机"
        case .failed:
            return "相机无法启动"
        case .authorized:
            return "扫一扫"
        }
    }

    private var panelMessage: String {
        switch permissionState {
        case .checking:
            return "首次使用扫一扫时，需要允许访问相机。"
        case .denied:
            return "请前往系统设置，允许「爱回收多开」使用相机，才能扫描二维码。"
        case .unavailable:
            return "当前设备没有可用相机。你可以从相册选择二维码图片，或在账号窗口中手动输入网址。"
        case .failed(let message):
            return message
        case .authorized:
            return ""
        }
    }

    private var permissionPanel: some View {
        VStack(spacing: 15) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0xFFD58A), Color(hex: 0xFFA63F)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 82, height: 82)
                Image(systemName: panelIcon)
                    .font(.system(size: 31, weight: .semibold))
                    .foregroundStyle(.white)
            }

            VStack(spacing: 7) {
                Text(panelTitle)
                    .font(.system(size: 23, weight: .heavy, design: .rounded))
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.center)
                Text(panelMessage)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(AppTheme.inkSoft)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            panelActions

            if let photoMessage {
                Text(photoMessage)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(AppTheme.inkSoft)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 22)
        .padding(.horizontal, 20)
        .frame(maxWidth: 390)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.white.opacity(0.92))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.07), radius: 18, x: 0, y: 8)
    }

    @ViewBuilder
    private var panelActions: some View {
        switch permissionState {
        case .checking:
            ProgressView()
                .tint(AppTheme.accentDeep)
                .padding(.top, 2)

        case .denied:
            VStack(spacing: 10) {
                Button {
                    openSystemSettings()
                } label: {
                    Text("打开系统设置")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(AppTheme.ink)
                        )
                }
                .buttonStyle(.plain)

                permissionPhotoPicker(prominent: false)
            }

        case .unavailable, .failed:
            permissionPhotoPicker(prominent: true)

        case .authorized:
            EmptyView()
        }
    }

    private func permissionPhotoPicker(prominent: Bool) -> some View {
        PhotosPicker(selection: $selectedPhoto, matching: .images) {
            Label(
                prominent ? "从相册选择二维码" : "从相册选择",
                systemImage: "photo.on.rectangle.angled"
            )
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(prominent ? Color.white : AppTheme.ink)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(prominent ? AppTheme.ink : Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(prominent ? Color.clear : AppTheme.line, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openSystemURL(url)
    }

    // MARK: - Photo library fallback

    private func decodePhoto(_ item: PhotosPickerItem) {
        photoMessage = "正在识别图片中的二维码…"

        Task {
            do {
                guard
                    let data = try await item.loadTransferable(type: Data.self),
                    let image = UIImage(data: data),
                    let value = QRCodeImageDecoder.decode(image)
                else {
                    await MainActor.run {
                        photoMessage = "没有在所选图片中找到二维码，换一张试试。"
                        selectedPhoto = nil
                    }
                    return
                }

                await MainActor.run {
                    selectedPhoto = nil
                    receiveCode(value)
                }
            } catch {
                await MainActor.run {
                    photoMessage = "读取图片失败，请换一张试试。"
                    selectedPhoto = nil
                }
            }
        }
    }

    private func receiveCode(_ value: String) {
        guard scannedPayload == nil else { return }

        UINotificationFeedbackGenerator().notificationOccurred(.success)
        let payload = QRCodePayload(rawValue: value)

        withAnimation(.easeInOut(duration: 0.2)) {
            photoMessage = nil
            didCopy = false
            scannedPayload = payload
        }
    }

    // MARK: - Scan result

    private func resultView(_ payload: QRCodePayload) -> some View {
        ZStack {
            AppBackground()

            VStack(spacing: 0) {
                resultHeader
                    .padding(.horizontal, 20)
                    .padding(.top, 4)

                GeometryReader { proxy in
                    ScrollView {
                        resultContent(payload)
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 14)
                            .frame(minHeight: proxy.size.height, alignment: .center)
                    }
                    .scrollIndicators(.hidden)
                }
            }
        }
    }

    private var resultHeader: some View {
        ZStack {
            Text("扫描结果")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(AppTheme.ink)

            HStack {
                Button {
                    continueScanning()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 12, weight: .bold))
                        Text("继续扫描")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(AppTheme.ink)
                    .frame(height: 40)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Text("完成")
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(AppTheme.inkSoft)
                        .frame(height: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private func resultContent(_ payload: QRCodePayload) -> some View {
        switch payload {
        case .website(let url):
            websiteResult(url)
        case .text(let text):
            textResult(text)
        }
    }

    private func websiteResult(_ url: URL) -> some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(AppTheme.mint)
                    .frame(width: 80, height: 80)
                Image(systemName: "link")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(Color(hex: 0x227A5A))
            }

            VStack(spacing: 5) {
                Text("识别到网页链接")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(AppTheme.inkSoft)
                Text(URLInputParser.displayHost(for: url))
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.7)
            }

            resultURLCard(url.absoluteString)
            contextPill

            VStack(spacing: 10) {
                Button {
                    openURLInCurrentSpace(url)
                } label: {
                    PrimaryButtonLabel("在当前账号窗口打开", systemImage: "arrow.up.right")
                }
                .buttonStyle(.plain)

                HStack(spacing: 10) {
                    Button {
                        copyToPasteboard(url.absoluteString)
                    } label: {
                        secondaryActionLabel(
                            didCopy ? "已复制" : "复制链接",
                            systemImage: didCopy ? "checkmark" : "doc.on.doc"
                        )
                    }
                    .buttonStyle(.plain)

                    Button {
                        continueScanning()
                    } label: {
                        secondaryActionLabel("继续扫描", systemImage: "qrcode.viewfinder")
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.top, 2)

            Text("链接只会加载到当前空间，不会带入其他账号的登录状态")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.inkSoft.opacity(0.84))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 22)
        .frame(maxWidth: 460)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.white.opacity(0.90))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.06), radius: 20, x: 0, y: 10)
    }

    private func textResult(_ text: String) -> some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(AppTheme.warm)
                    .frame(width: 80, height: 80)
                Image(systemName: "text.quote")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(AppTheme.accentDeep)
            }

            VStack(spacing: 5) {
                Text("识别到文本内容")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(AppTheme.inkSoft)
                Text("这不是网页链接")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.center)
            }

            resultTextCard(text)

            Text("为避免打开未知内容，这串文本不会自动跳转。你可以复制后使用。")
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(AppTheme.inkSoft)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 10) {
                Button {
                    copyToPasteboard(text)
                } label: {
                    PrimaryButtonLabel(
                        didCopy ? "已复制" : "复制内容",
                        systemImage: didCopy ? "checkmark" : "doc.on.doc"
                    )
                }
                .buttonStyle(.plain)

                Button {
                    continueScanning()
                } label: {
                    secondaryActionLabel("继续扫描", systemImage: "qrcode.viewfinder")
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 2)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 22)
        .frame(maxWidth: 460)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.white.opacity(0.90))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.06), radius: 20, x: 0, y: 10)
    }

    private func resultURLCard(_ value: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "link")
                .font(.system(size: 12.5, weight: .bold))
                .foregroundStyle(AppTheme.inkSoft)
                .frame(width: 18)
                .padding(.top, 2)

            Text(value)
                .font(.system(size: 13, weight: .medium, design: .monospaced))
                .foregroundStyle(AppTheme.ink)
                .multilineTextAlignment(.leading)
                .lineLimit(4)
                .truncationMode(.middle)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(AppTheme.softFill.opacity(0.86))
        )
    }

    private func resultTextCard(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 14.5, weight: .medium))
            .foregroundStyle(AppTheme.ink)
            .multilineTextAlignment(.leading)
            .lineLimit(10)
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(AppTheme.softFill.opacity(0.86))
            )
    }

    private var contextPill: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(tint.gradient)
                .frame(width: 10, height: 10)
            Text("在「\(accountName)」的独立空间中打开")
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(AppTheme.inkSoft)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .padding(.horizontal, 12)
        .frame(height: 32)
        .background(Capsule().fill(AppTheme.mint.opacity(0.72)))
    }

    private func secondaryActionLabel(_ title: String, systemImage: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.system(size: 12.5, weight: .bold))
            Text(title)
                .font(.system(size: 14, weight: .bold))
        }
        .foregroundStyle(AppTheme.ink)
        .frame(maxWidth: .infinity)
        .frame(height: 46)
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .stroke(AppTheme.line, lineWidth: 1)
        )
    }

    private func copyToPasteboard(_ value: String) {
        UIPasteboard.general.string = value
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.easeOut(duration: 0.15)) {
            didCopy = true
        }
    }

    private func openURLInCurrentSpace(_ url: URL) {
        onOpenURL(url)
        dismiss()
    }

    private func continueScanning() {
        selectedPhoto = nil
        photoMessage = nil
        didCopy = false
        scanNonce = UUID()
        withAnimation(.easeInOut(duration: 0.2)) {
            scannedPayload = nil
        }
    }
}

// MARK: - Scanner overlay shapes

private struct ScannerMaskOverlay: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scanLineAtBottom = false

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width * 0.68, min(proxy.size.height * 0.42, 286))
            let hole = CGRect(
                x: (proxy.size.width - side) / 2,
                y: (proxy.size.height - side) / 2,
                width: side,
                height: side
            )
            let travel = max(0, side - 76)
            let lineY = hole.midY + (reduceMotion ? 0 : (scanLineAtBottom ? travel / 2 : -travel / 2))

            ZStack {
                ScannerCutoutShape(hole: hole)
                    .fill(Color.black.opacity(0.54), style: FillStyle(eoFill: true))

                ScannerCornerShape(rect: hole, cornerLength: 26)
                    .stroke(
                        Color.white.opacity(0.96),
                        style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
                    )

                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hex: 0xFFB347).opacity(0),
                                Color(hex: 0xFFC766),
                                Color(hex: 0xFFB347).opacity(0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(20, side - 48), height: 3)
                    .shadow(color: Color(hex: 0xFFB347).opacity(0.7), radius: 6)
                    .position(x: hole.midX, y: lineY)
                    .animation(
                        reduceMotion ? nil : .easeInOut(duration: 1.8).repeatForever(autoreverses: true),
                        value: scanLineAtBottom
                    )
            }
            .onAppear {
                if !reduceMotion {
                    scanLineAtBottom = true
                }
            }
        }
    }
}

private struct ScannerCutoutShape: Shape {
    let hole: CGRect

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addRect(rect)
        path.addRoundedRect(in: hole, cornerSize: CGSize(width: 28, height: 28))
        return path
    }
}

private struct ScannerCornerShape: Shape {
    let rect: CGRect
    let cornerLength: CGFloat

    func path(in bounds: CGRect) -> Path {
        let length = min(cornerLength, min(rect.width, rect.height) / 2)
        var path = Path()

        // Top-left
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + length))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + length, y: rect.minY))

        // Top-right
        path.move(to: CGPoint(x: rect.maxX - length, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + length))

        // Bottom-right
        path.move(to: CGPoint(x: rect.maxX, y: rect.maxY - length))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX - length, y: rect.maxY))

        // Bottom-left
        path.move(to: CGPoint(x: rect.minX + length, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - length))

        return path
    }
}
