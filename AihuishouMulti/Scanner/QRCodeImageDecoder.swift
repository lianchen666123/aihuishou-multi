import CoreImage
import UIKit

/// Decodes a QR code from a QR image chosen with PhotosPicker. This is the
/// fallback for devices or situations where the live camera cannot be used.
enum QRCodeImageDecoder {
    static func decode(_ image: UIImage) -> String? {
        let options: [CIImageOption: Any] = [.applyOrientationProperty: true]
        guard let ciImage = CIImage(image: image, options: options) else {
            return nil
        }

        let detector = CIDetector(
            ofType: CIDetectorTypeQRCode,
            context: nil,
            options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]
        )

        return detector?
            .features(in: ciImage)
            .compactMap { ($0 as? CIQRCodeFeature)?.messageString }
            .first
    }
}
