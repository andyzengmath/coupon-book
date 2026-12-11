// Renders the Coupon Book app icon into an .iconset folder.
// Usage: swift scripts/make-icon.swift <output.iconset>
// Then:  iconutil -c icns <output.iconset> -o AppIcon.icns
import AppKit

func rgb(_ hex: UInt32, alpha: CGFloat = 1) -> NSColor {
    NSColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

/// NSShadow metrics are applied in device space and ignore the CTM, so they are scaled by hand.
func setShadow(scale: CGFloat, blur: CGFloat, offsetY: CGFloat, alpha: CGFloat) {
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(alpha)
    shadow.shadowBlurRadius = blur * scale
    shadow.shadowOffset = NSSize(width: 0, height: offsetY * scale)
    shadow.set()
}

func rotated(around center: NSPoint, degrees: CGFloat, _ draw: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    let transform = NSAffineTransform()
    transform.translateX(by: center.x, yBy: center.y)
    transform.rotate(byDegrees: degrees)
    transform.concat()
    draw()
    NSGraphicsContext.restoreGraphicsState()
}

/// Draws the icon in a 1024×1024 coordinate space (origin bottom-left).
func drawIcon(scale: CGFloat) {
    // Background tile, inset like the standard macOS icon grid.
    let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
    NSGraphicsContext.saveGraphicsState()
    setShadow(scale: scale, blur: 24, offsetY: -10, alpha: 0.28)
    rgb(0x1E40AF).setFill()
    tile.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: rgb(0x60A5FA), ending: rgb(0x1E3A8A))?.draw(in: tile, angle: -90)

    // Platinum credit card.
    rotated(around: NSPoint(x: 465, y: 590), degrees: 9) {
        let body = NSBezierPath(roundedRect: NSRect(x: -280, y: -178, width: 560, height: 356), xRadius: 42, yRadius: 42)
        NSGraphicsContext.saveGraphicsState()
        setShadow(scale: scale, blur: 30, offsetY: -14, alpha: 0.35)
        rgb(0xE2E8F0).setFill()
        body.fill()
        NSGraphicsContext.restoreGraphicsState()
        NSGradient(starting: rgb(0xF8FAFC), ending: rgb(0xCBD5E1))?.draw(in: body, angle: -60)

        let chip = NSBezierPath(roundedRect: NSRect(x: -215, y: 22, width: 104, height: 80), xRadius: 16, yRadius: 16)
        NSGradient(starting: rgb(0xFDE68A), ending: rgb(0xD97706))?.draw(in: chip, angle: -45)

        rgb(0x94A3B8).setFill()
        for index in 0..<4 {
            let x = -215 + CGFloat(index) * 112
            NSBezierPath(roundedRect: NSRect(x: x, y: -78, width: 88, height: 24), xRadius: 12, yRadius: 12).fill()
        }
        NSBezierPath(roundedRect: NSRect(x: -215, y: -132, width: 190, height: 20), xRadius: 10, yRadius: 10).fill()
    }

    // Amber coupon with a perforated stub and a "$".
    rotated(around: NSPoint(x: 590, y: 360), degrees: -8) {
        let rect = NSRect(x: -235, y: -125, width: 470, height: 250)
        let perforationX: CGFloat = -95
        let notchRadius: CGFloat = 32

        NSGraphicsContext.saveGraphicsState()
        let clip = NSBezierPath(rect: NSRect(x: -1024, y: -1024, width: 2048, height: 2048))
        clip.appendOval(in: NSRect(x: perforationX - notchRadius, y: rect.maxY - notchRadius, width: notchRadius * 2, height: notchRadius * 2))
        clip.appendOval(in: NSRect(x: perforationX - notchRadius, y: rect.minY - notchRadius, width: notchRadius * 2, height: notchRadius * 2))
        clip.windingRule = .evenOdd
        clip.addClip()

        let coupon = NSBezierPath(roundedRect: rect, xRadius: 34, yRadius: 34)
        NSGraphicsContext.saveGraphicsState()
        setShadow(scale: scale, blur: 26, offsetY: -12, alpha: 0.35)
        rgb(0xF59E0B).setFill()
        coupon.fill()
        NSGraphicsContext.restoreGraphicsState()
        NSGradient(starting: rgb(0xFCD34D), ending: rgb(0xEA580C))?.draw(in: coupon, angle: -90)
        NSGraphicsContext.restoreGraphicsState()

        let dashes = NSBezierPath()
        dashes.move(to: NSPoint(x: perforationX, y: rect.minY + notchRadius + 18))
        dashes.line(to: NSPoint(x: perforationX, y: rect.maxY - notchRadius - 18))
        dashes.lineWidth = 10
        dashes.lineCapStyle = .round
        dashes.setLineDash([1, 24], count: 2, phase: 0)
        NSColor.white.withAlphaComponent(0.8).setStroke()
        dashes.stroke()

        let star = NSBezierPath()
        let starCenter = NSPoint(x: (rect.minX + perforationX) / 2, y: 0)
        for point in 0..<10 {
            let radius: CGFloat = point.isMultiple(of: 2) ? 44 : 19
            let angle = CGFloat(point) * .pi / 5 + .pi / 2
            let vertex = NSPoint(x: starCenter.x + radius * cos(angle), y: starCenter.y + radius * sin(angle))
            if point == 0 { star.move(to: vertex) } else { star.line(to: vertex) }
        }
        star.close()
        NSColor.white.withAlphaComponent(0.9).setFill()
        star.fill()

        var font = NSFont.systemFont(ofSize: 190, weight: .heavy)
        if let rounded = font.fontDescriptor.withDesign(.rounded), let roundedFont = NSFont(descriptor: rounded, size: 190) {
            font = roundedFont
        }
        let text = NSAttributedString(string: "$", attributes: [.font: font, .foregroundColor: NSColor.white])
        let size = text.size()
        let textCenterX = (perforationX + rect.maxX) / 2
        text.draw(at: NSPoint(x: textCenterX - size.width / 2, y: -size.height / 2 + 4))
    }
}

func renderPNG(pixels: Int) -> Data? {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels,
        pixelsHigh: pixels,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ), let context = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
    rep.size = NSSize(width: pixels, height: pixels)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    context.imageInterpolation = .high
    let scale = CGFloat(pixels) / 1024
    let transform = NSAffineTransform()
    transform.scale(by: scale)
    transform.concat()
    drawIcon(scale: scale)
    context.flushGraphics()
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

let arguments = CommandLine.arguments
guard arguments.count == 2 else {
    FileHandle.standardError.write(Data("usage: swift make-icon.swift <output.iconset>\n".utf8))
    exit(64)
}
let output = URL(fileURLWithPath: arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

for points in [16, 32, 128, 256, 512] {
    for factor in [1, 2] {
        let name = factor == 1 ? "icon_\(points)x\(points).png" : "icon_\(points)x\(points)@2x.png"
        guard let data = renderPNG(pixels: points * factor) else {
            FileHandle.standardError.write(Data("failed to render \(name)\n".utf8))
            exit(1)
        }
        try data.write(to: output.appendingPathComponent(name))
    }
}
print("wrote \(output.path)")
