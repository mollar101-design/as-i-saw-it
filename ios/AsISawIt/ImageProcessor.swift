import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins

/// Applies the ten modes entirely on-device with Core Image filters,
/// then draws mode overlays (letterbox, date stamp, stickers, corner
/// guides) into the final image so what you see is what you save.
enum ImageProcessor {

    private static let context = CIContext(options: [.useSoftwareRenderer: false])

    /// Longest edge of the processed output. Keeps saving fast and files sane.
    private static let maxDimension: CGFloat = 2048

    static func process(_ image: UIImage, mode: PhotoMode, date: Date = Date()) -> UIImage {
        let oriented = normalized(image)
        let scaled = resized(oriented, maxDimension: maxDimension)
        guard let cgImage = scaled.cgImage else { return scaled }

        var ciImage = CIImage(cgImage: cgImage)
        ciImage = applyFilters(to: ciImage, mode: mode)

        let extent = ciImage.extent
        guard extent.width > 0, extent.height > 0,
              let outputCG = context.createCGImage(ciImage, from: extent) else {
            return scaled
        }
        let filtered = UIImage(cgImage: outputCG, scale: 1, orientation: .up)
        return drawOverlays(on: filtered, mode: mode, date: date)
    }

    // MARK: - Core Image looks

    private static func applyFilters(to input: CIImage, mode: PhotoMode) -> CIImage {
        var image = input

        func colorControls(saturation: Float, brightness: Float, contrast: Float) {
            let filter = CIFilter.colorControls()
            filter.inputImage = image
            filter.saturation = saturation
            filter.brightness = brightness
            filter.contrast = contrast
            if let output = filter.outputImage { image = output }
        }

        func sepia(intensity: Float) {
            let filter = CIFilter.sepiaTone()
            filter.inputImage = image
            filter.intensity = intensity
            if let output = filter.outputImage { image = output }
        }

        func vignette(intensity: Float, radius: Float) {
            let filter = CIFilter.vignette()
            filter.inputImage = image
            filter.intensity = intensity
            filter.radius = radius
            if let output = filter.outputImage { image = output }
        }

        /// Multiplies RGB channels — a simple, predictable color cast.
        func channelScale(red: Float, green: Float, blue: Float) {
            let filter = CIFilter.colorMatrix()
            filter.inputImage = image
            filter.rVector = CIVector(x: CGFloat(red), y: 0, z: 0, w: 0)
            filter.gVector = CIVector(x: 0, y: CGFloat(green), z: 0, w: 0)
            filter.bVector = CIVector(x: 0, y: 0, z: CGFloat(blue), w: 0)
            filter.aVector = CIVector(x: 0, y: 0, z: 0, w: 1)
            filter.biasVector = CIVector(x: 0, y: 0, z: 0, w: 0)
            if let output = filter.outputImage { image = output }
        }

        func exposure(_ ev: Float) {
            let filter = CIFilter.exposureAdjust()
            filter.inputImage = image
            filter.ev = ev
            if let output = filter.outputImage { image = output }
        }

        switch mode {
        case .natural:
            // Gentle vibrance-style lift; stays true to the scene.
            let filter = CIFilter.vibrance()
            filter.inputImage = image
            filter.amount = 0.15
            if let output = filter.outputImage { image = output }
            colorControls(saturation: 1.02, brightness: 0, contrast: 1.02)

        case .historical:
            sepia(intensity: 0.85)
            colorControls(saturation: 0.55, brightness: 0.01, contrast: 1.06)
            vignette(intensity: 1.4, radius: 1.6)

        case .cool:
            channelScale(red: 0.88, green: 0.98, blue: 1.14)
            colorControls(saturation: 1.15, brightness: 0.01, contrast: 1.08)

        case .night:
            exposure(-0.45)
            channelScale(red: 0.78, green: 0.88, blue: 1.18)
            colorControls(saturation: 0.85, brightness: -0.02, contrast: 1.10)
            vignette(intensity: 1.6, radius: 1.5)

        case .cinematic:
            // Teal shadows / warm highlights approximation.
            channelScale(red: 1.04, green: 1.0, blue: 0.96)
            colorControls(saturation: 1.12, brightness: -0.01, contrast: 1.18)
            vignette(intensity: 0.9, radius: 1.8)

        case .egypt90s:
            sepia(intensity: 0.38)
            channelScale(red: 1.10, green: 1.0, blue: 0.86)
            colorControls(saturation: 1.18, brightness: 0.03, contrast: 0.96)

        case .goldenHour:
            channelScale(red: 1.14, green: 1.02, blue: 0.82)
            colorControls(saturation: 1.25, brightness: 0.04, contrast: 1.05)
            let glow = CIFilter.bloom()
            glow.inputImage = image
            glow.intensity = 0.35
            glow.radius = 12
            if let output = glow.outputImage { image = output.cropped(to: input.extent) }

        case .blackAndWhite:
            let filter = CIFilter.photoEffectMono()
            filter.inputImage = image
            if let output = filter.outputImage { image = output }
            colorControls(saturation: 1.0, brightness: 0, contrast: 1.08)

        case .funny:
            colorControls(saturation: 1.45, brightness: 0.03, contrast: 1.05)
            let hue = CIFilter.hueAdjust()
            hue.inputImage = image
            hue.angle = 0.08
            if let output = hue.outputImage { image = output }

        case .document:
            colorControls(saturation: 0.25, brightness: 0.04, contrast: 1.22)
            let sharpen = CIFilter.sharpenLuminance()
            sharpen.inputImage = image
            sharpen.sharpness = 0.9
            if let output = sharpen.outputImage { image = output.cropped(to: input.extent) }
        }

        return image.cropped(to: input.extent)
    }

    // MARK: - Drawn overlays (baked into the saved image)

    private static func drawOverlays(on image: UIImage, mode: PhotoMode, date: Date) -> UIImage {
        switch mode {
        case .natural, .historical, .cool, .night, .goldenHour, .blackAndWhite:
            return image
        case .cinematic, .egypt90s, .funny, .document:
            break
        }

        let size = image.size
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { rendererContext in
            image.draw(in: CGRect(origin: .zero, size: size))
            let cg = rendererContext.cgContext

            switch mode {
            case .cinematic:
                let barHeight = size.height * 0.09
                cg.setFillColor(UIColor.black.cgColor)
                cg.fill(CGRect(x: 0, y: 0, width: size.width, height: barHeight))
                cg.fill(CGRect(x: 0, y: size.height - barHeight, width: size.width, height: barHeight))

            case .egypt90s:
                let formatter = DateFormatter()
                formatter.locale = Locale(identifier: "en_US_POSIX")
                formatter.dateFormat = "'90  MM dd"
                let stamp = formatter.string(from: date)
                let fontSize = max(28, size.width * 0.045)
                let font = UIFont.monospacedDigitSystemFont(ofSize: fontSize, weight: .bold)
                let attributes: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .foregroundColor: UIColor(red: 1.0, green: 0.55, blue: 0.1, alpha: 0.95),
                    .shadow: {
                        let shadow = NSShadow()
                        shadow.shadowColor = UIColor.black.withAlphaComponent(0.45)
                        shadow.shadowOffset = CGSize(width: 2, height: 2)
                        shadow.shadowBlurRadius = 3
                        return shadow
                    }()
                ]
                let textSize = stamp.size(withAttributes: attributes)
                let origin = CGPoint(
                    x: size.width - textSize.width - size.width * 0.05,
                    y: size.height - textSize.height - size.height * 0.04
                )
                stamp.draw(at: origin, withAttributes: attributes)

            case .funny:
                drawFunnyStickers(in: cg, size: size)

            case .document:
                drawDocumentCorners(in: cg, size: size)

            default:
                break
            }
        }
    }

    private static func drawFunnyStickers(in cg: CGContext, size: CGSize) {
        // "WOW!" burst, top-left.
        let fontSize = max(36, size.width * 0.075)
        let font = UIFont.systemFont(ofSize: fontSize, weight: .heavy)
        let text = "WOW!"
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: UIColor.white,
            .strokeColor: UIColor(red: 0.9, green: 0.2, blue: 0.45, alpha: 1),
            .strokeWidth: -4.0
        ]
        cg.saveGState()
        cg.translateBy(x: size.width * 0.06, y: size.height * 0.05)
        cg.rotate(by: -0.12)
        text.draw(at: .zero, withAttributes: attributes)
        cg.restoreGState()

        // Stars along the bottom edge.
        let starFont = UIFont.systemFont(ofSize: max(28, size.width * 0.055), weight: .bold)
        let starAttributes: [NSAttributedString.Key: Any] = [
            .font: starFont,
            .foregroundColor: UIColor(red: 1.0, green: 0.8, blue: 0.1, alpha: 0.95)
        ]
        let stars = "★ ★ ★"
        let starSize = stars.size(withAttributes: starAttributes)
        stars.draw(
            at: CGPoint(x: (size.width - starSize.width) / 2,
                        y: size.height - starSize.height - size.height * 0.03),
            withAttributes: starAttributes
        )
    }

    private static func drawDocumentCorners(in cg: CGContext, size: CGSize) {
        let inset = size.width * 0.045
        let length = size.width * 0.09
        let lineWidth = max(4, size.width * 0.008)
        cg.setStrokeColor(UIColor.white.withAlphaComponent(0.95).cgColor)
        cg.setLineWidth(lineWidth)
        cg.setLineCap(.round)

        let corners: [(CGPoint, CGPoint, CGPoint)] = [
            // (corner, horizontal end, vertical end)
            (CGPoint(x: inset, y: inset),
             CGPoint(x: inset + length, y: inset),
             CGPoint(x: inset, y: inset + length)),
            (CGPoint(x: size.width - inset, y: inset),
             CGPoint(x: size.width - inset - length, y: inset),
             CGPoint(x: size.width - inset, y: inset + length)),
            (CGPoint(x: inset, y: size.height - inset),
             CGPoint(x: inset + length, y: size.height - inset),
             CGPoint(x: inset, y: size.height - inset - length)),
            (CGPoint(x: size.width - inset, y: size.height - inset),
             CGPoint(x: size.width - inset - length, y: size.height - inset),
             CGPoint(x: size.width - inset, y: size.height - inset - length))
        ]
        for (corner, horizontal, vertical) in corners {
            cg.beginPath()
            cg.move(to: horizontal)
            cg.addLine(to: corner)
            cg.addLine(to: vertical)
            cg.strokePath()
        }
    }

    // MARK: - Helpers

    /// Bakes EXIF orientation into the pixels so filters and overlays
    /// always work on an upright image.
    private static func normalized(_ image: UIImage) -> UIImage {
        if image.imageOrientation == .up { return image }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }

    private static func resized(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let longest = max(image.size.width, image.size.height)
        guard longest > maxDimension, longest > 0 else { return image }
        let scale = maxDimension / longest
        let newSize = CGSize(width: image.size.width * scale,
                             height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
