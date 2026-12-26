import AVFoundation
import SwiftUI
import UIKit

/// UIKit bridge around an AVCaptureSession configured for QR codes only.
struct QRCodeScannerView: UIViewControllerRepresentable {
    let onCode: (String) -> Void
    let onFailure: (String) -> Void

    func makeUIViewController(context: Context) -> QRScannerViewController {
        let controller = QRScannerViewController()
        controller.onCode = onCode
        controller.onFailure = onFailure
        return controller
    }

    func updateUIViewController(_ uiViewController: QRScannerViewController, context: Context) {
        uiViewController.onCode = onCode
        uiViewController.onFailure = onFailure
    }
}

final class QRScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onCode: (String) -> Void = { _ in }
    var onFailure: (String) -> Void = { _ in }

    private let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "com.aihuishoumulti.qr.camera.session")
    private let metadataQueue = DispatchQueue(label: "com.aihuishoumulti.qr.camera.metadata")
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var didRequestConfiguration = false
    private var hasReportedCode = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        layer.frame = view.bounds
        view.layer.addSublayer(layer)
        previewLayer = layer

        configureIfNeeded()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        startSession()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopSession()
    }

    private func configureIfNeeded() {
        guard !didRequestConfiguration else { return }
        didRequestConfiguration = true

        sessionQueue.async { [weak self] in
            guard let self else { return }

            self.session.beginConfiguration()
            self.session.sessionPreset = .high

            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
                ?? AVCaptureDevice.default(for: .video)
            else {
                self.session.commitConfiguration()
                self.reportFailure("未检测到可用相机。")
                return
            }

            do {
                let input = try AVCaptureDeviceInput(device: device)
                guard self.session.canAddInput(input) else {
                    self.session.commitConfiguration()
                    self.reportFailure("无法启动相机，请稍后重试。")
                    return
                }
                self.session.addInput(input)

                let output = AVCaptureMetadataOutput()
                guard self.session.canAddOutput(output) else {
                    self.session.commitConfiguration()
                    self.reportFailure("无法启动相机，请稍后重试。")
                    return
                }
                self.session.addOutput(output)
                output.setMetadataObjectsDelegate(self, queue: self.metadataQueue)

                guard output.availableMetadataObjectTypes.contains(.qr) else {
                    self.session.commitConfiguration()
                    self.reportFailure("这台设备不支持二维码识别。")
                    return
                }
                output.metadataObjectTypes = [.qr]

                self.session.commitConfiguration()
            } catch {
                self.session.commitConfiguration()
                self.reportFailure("无法启动相机，请稍后重试。")
            }
        }
    }

    private func startSession() {
        sessionQueue.async { [weak self] in
            guard let self,
                  !self.session.inputs.isEmpty,
                  !self.session.outputs.isEmpty,
                  !self.session.isRunning
            else {
                return
            }
            self.session.startRunning()
        }
    }

    private func stopSession() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }

    private func reportFailure(_ message: String) {
        DispatchQueue.main.async { [weak self] in
            self?.onFailure(message)
        }
    }

    func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        guard !hasReportedCode else { return }
        guard
            let object = metadataObjects.first(where: { $0.type == .qr }) as? AVMetadataMachineReadableCodeObject,
            let value = object.stringValue,
            !value.isEmpty
        else {
            return
        }

        hasReportedCode = true
        stopSession()
        DispatchQueue.main.async { [weak self] in
            self?.onCode(value)
        }
    }
}
