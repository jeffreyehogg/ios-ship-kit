#!/usr/bin/env swift
// Zero-dependency App Store Screenshot Framer using native macOS AppKit / CoreGraphics.
// Reads Screenshots_AppStore/slides.json + raw captures in Screenshots_AppStore/raw/
// and exports alpha-free RGB PNGs at 6.9", 6.7", and 6.3" App Store dimensions.

import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct OutputSize: Decodable {
    let prefix: String
    let width: Int
    let height: Int
}

struct SlideSpec: Decodable {
    let id: String
    let rawImage: String
    let headline: String
    let subtitle: String
    let backgroundTop: String
    let backgroundBottom: String
    let headlineColor: String
    let subtitleColor: String
}

struct SlidesConfig: Decodable {
    let outputSizes: [OutputSize]
    let slides: [SlideSpec]
}

func colorFromHex(_ hex: String) -> NSColor {
    var cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
    if cleaned.count == 3 {
        cleaned = cleaned.map { "\($0)\($0)" }.joined()
    }
    var int: UInt64 = 0
    Scanner(string: cleaned).scanHexInt64(&int)
    if cleaned.count == 8 {
        let r = CGFloat((int >> 24) & 0xFF) / 255.0
        let g = CGFloat((int >> 16) & 0xFF) / 255.0
        let b = CGFloat((int >> 8) & 0xFF) / 255.0
        let a = CGFloat(int & 0xFF) / 255.0
        return NSColor(srgbRed: r, green: g, blue: b, alpha: a)
    }
    let r = CGFloat((int >> 16) & 0xFF) / 255.0
    let g = CGFloat((int >> 8) & 0xFF) / 255.0
    let b = CGFloat(int & 0xFF) / 255.0
    return NSColor(srgbRed: r, green: g, blue: b, alpha: 1.0)
}

func loadCGImage(at url: URL) -> CGImage? {
    guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
    return CGImageSourceCreateImageAtIndex(src, 0, nil)
}

func saveRGBPNG(image: CGImage, to url: URL) throws {
    // Re-render into an opaque RGB bitmap (noneSkipLast) to guarantee zero alpha channel
    let width = image.width
    let height = image.height
    let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue)
    guard let rgbCtx = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: bitmapInfo.rawValue
    ) else {
        throw NSError(domain: "ShipKitFramer", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to create RGB CGContext"])
    }
    rgbCtx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
    guard let opaqueImage = rgbCtx.makeImage(),
          let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain: "ShipKitFramer", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to create PNG destination"])
    }
    CGImageDestinationAddImage(dest, opaqueImage, nil)
    if !CGImageDestinationFinalize(dest) {
        throw NSError(domain: "ShipKitFramer", code: 3, userInfo: [NSLocalizedDescriptionKey: "Failed to write \(url.lastPathComponent)"])
    }
}

func renderSlide(spec: SlideSpec, rawImage: CGImage, size: OutputSize) throws -> CGImage {
    let w = CGFloat(size.width)
    let h = CGFloat(size.height)
    let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)

    guard let ctx = CGContext(
        data: nil,
        width: size.width,
        height: size.height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: bitmapInfo.rawValue
    ) else {
        throw NSError(domain: "ShipKitFramer", code: 4, userInfo: [NSLocalizedDescriptionKey: "Failed to allocate render context"])
    }

    // 1. Background vertical gradient
    let topColor = colorFromHex(spec.backgroundTop).cgColor
    let bottomColor = colorFromHex(spec.backgroundBottom).cgColor
    let gradient = CGGradient(colorsSpace: colorSpace, colors: [topColor, bottomColor] as CFArray, locations: [0.0, 1.0])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: w / 2, y: h), end: CGPoint(x: w / 2, y: 0), options: [])

    // 2. Typography (drawn in flipped AppKit coordinates)
    let nsCtx = NSGraphicsContext(cgContext: ctx, flipped: false)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = nsCtx

    let sideMargin = w * 0.08
    let textWidth = w - (sideMargin * 2)

    let headlineStyle = NSMutableParagraphStyle()
    headlineStyle.alignment = .center
    headlineStyle.lineSpacing = h * 0.005

    let headlineFont = NSFont.systemFont(ofSize: w * 0.072, weight: .bold)
    let headlineAttrs: [NSAttributedString.Key: Any] = [
        .font: headlineFont,
        .foregroundColor: colorFromHex(spec.headlineColor),
        .paragraphStyle: headlineStyle,
    ]
    let headlineStr = NSAttributedString(string: spec.headline, attributes: headlineAttrs)
    let headlineBounds = headlineStr.boundingRect(with: CGSize(width: textWidth, height: h * 0.25), options: [.usesLineFragmentOrigin, .usesFontLeading])
    let headlineY = h - (h * 0.075) - headlineBounds.height
    headlineStr.draw(in: CGRect(x: sideMargin, y: headlineY, width: textWidth, height: headlineBounds.height + 12))

    let subStyle = NSMutableParagraphStyle()
    subStyle.alignment = .center
    let subFont = NSFont.systemFont(ofSize: w * 0.032, weight: .medium)
    let subAttrs: [NSAttributedString.Key: Any] = [
        .font: subFont,
        .foregroundColor: colorFromHex(spec.subtitleColor),
        .paragraphStyle: subStyle,
    ]
    let subStr = NSAttributedString(string: spec.subtitle, attributes: subAttrs)
    let subBounds = subStr.boundingRect(with: CGSize(width: textWidth, height: h * 0.12), options: [.usesLineFragmentOrigin, .usesFontLeading])
    let subY = headlineY - (h * 0.022) - subBounds.height
    subStr.draw(in: CGRect(x: sideMargin, y: subY, width: textWidth, height: subBounds.height + 8))

    NSGraphicsContext.restoreGraphicsState()

    // 3. Framed iPhone screenshot with soft drop shadow & subtle bezel
    let aspect = CGFloat(rawImage.width) / max(1.0, CGFloat(rawImage.height))
    let maxPhoneH = max(h * 0.25, subY - (h * 0.05))
    let maxPhoneW = w * 0.80
    var phoneW = maxPhoneW
    var phoneH = phoneW / aspect
    if phoneH > maxPhoneH {
        phoneH = maxPhoneH
        phoneW = phoneH * aspect
    }
    let phoneX = (w - phoneW) / 2
    let phoneY = max(h * 0.02, (subY - (h * 0.045) - phoneH) / 2 + (h * 0.02))
    let phoneRect = CGRect(x: phoneX, y: phoneY, width: phoneW, height: phoneH)
    let cornerRadius = min(phoneW * 0.11, phoneW * 0.45, phoneH * 0.45)

    // Drop shadow & bezel
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -h * 0.012), blur: w * 0.04, color: NSColor.black.withAlphaComponent(0.45).cgColor)
    let bezelRect = phoneRect.insetBy(dx: -w * 0.012, dy: -w * 0.012)
    let bezelRadius = min(cornerRadius + 10, bezelRect.width * 0.45, bezelRect.height * 0.45)
    let bezelPath = CGPath(roundedRect: bezelRect, cornerWidth: bezelRadius, cornerHeight: bezelRadius, transform: nil)
    ctx.setFillColor(NSColor(srgbRed: 0.08, green: 0.09, blue: 0.11, alpha: 1.0).cgColor)
    ctx.addPath(bezelPath)
    ctx.fillPath()
    ctx.restoreGState()

    // Clipped raw screenshot
    ctx.saveGState()
    let screenPath = CGPath(roundedRect: phoneRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
    ctx.addPath(screenPath)
    ctx.clip()
    ctx.interpolationQuality = .high
    ctx.draw(rawImage, in: phoneRect)
    ctx.restoreGState()

    // Crisp 2px inner highlight stroke
    ctx.saveGState()
    ctx.addPath(bezelPath)
    ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.18).cgColor)
    ctx.setLineWidth(max(2.0, w * 0.0025))
    ctx.strokePath()
    ctx.restoreGState()

    guard let out = ctx.makeImage() else {
        throw NSError(domain: "ShipKitFramer", code: 5, userInfo: [NSLocalizedDescriptionKey: "Failed to create output image"])
    }
    return out
}

// Entry point
let scriptURL = URL(fileURLWithPath: CommandLine.arguments[0]).standardizedFileURL
let rootURL = scriptURL.deletingLastPathComponent().deletingLastPathComponent()
let shotDir = rootURL.appendingPathComponent("Screenshots_AppStore")
let rawDir = shotDir.appendingPathComponent("raw")
let configURL = shotDir.appendingPathComponent("slides.json")

guard FileManager.default.fileExists(atPath: configURL.path) else {
    fputs("Error: \(configURL.path) not found.\n", stderr)
    exit(1)
}

do {
    let configData = try Data(contentsOf: configURL)
    let config = try JSONDecoder().decode(SlidesConfig.self, from: configData)

    var generatedCount = 0
    for slide in config.slides {
        let rawURL = rawDir.appendingPathComponent(slide.rawImage)
        guard let rawImage = loadCGImage(at: rawURL) else {
            fputs("Warning: Raw screenshot missing at \(rawURL.path) — skipping slide '\(slide.id)'.\n", stderr)
            continue
        }
        for size in config.outputSizes {
            let rendered = try renderSlide(spec: slide, rawImage: rawImage, size: size)
            let outURL = shotDir.appendingPathComponent("\(size.prefix)_\(slide.id).png")
            try saveRGBPNG(image: rendered, to: outURL)
            print("  ✓ Generated \(outURL.lastPathComponent) (\(size.width)x\(size.height) RGB)")
            generatedCount += 1
        }
    }

    if generatedCount == 0 {
        fputs("No screenshots generated. Place raw PNGs in Screenshots_AppStore/raw/ or run ./scripts/screenshots.sh.\n", stderr)
        exit(1)
    }
    print("Done! Generated \(generatedCount) App Store screenshot(s).")
} catch {
    fputs("Error: \(error.localizedDescription)\n", stderr)
    exit(1)
}
