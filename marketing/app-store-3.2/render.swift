// Postie 3.2 App Store screenshots: the camera and the postcard.
//
// Compiled together with scripts/film-grade.swift and
// app/TumbleKit/Filter/FilmStock.swift (see render.sh), so every graded
// photograph outside the phone is the look the app actually produces. Phone
// screens are unedited Simulator captures from scripts/capture-app-store-3.2.sh.

import AppKit
import CoreImage
import Foundation
import UniformTypeIdentifiers

// Simulator captures are 6.9-inch (iPhone 17 Pro Max) screens.
let shotW: CGFloat = 1320
let shotH: CGFloat = 2868

// Layout space of the target being rendered. Pages are laid out at a 1320 (or
// 2622 for the header) wide design size and scaled up to the output pixels.
var W: CGFloat = 1320
var H: CGFloat = 2868
var outScale: CGFloat = 1
let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
var outDir = root.appendingPathComponent("screenshots/3.2/final")
let rawDir = root.appendingPathComponent("screenshots/3.2/raw")
let photoDir = root.appendingPathComponent("mockups-appstore-v7/photo-library")
let srgb = CGColorSpace(name: CGColorSpace.sRGB)!

// MARK: - Palette (app/TumbleKit/Theme/Palette.swift)

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}
let cream = rgb(0xF6EFE2)
let amber = rgb(0xF4550B)
/// Darker orange for small text on paper backdrops (amber is too light there).
let amberInk = rgb(0xB83D06)
/// Text on amber, as Palette.onAmber.
let onAmber = rgb(0x14100E)
let ink = rgb(0x1E2A34)
let canvas = rgb(0x0D0E10)
let surface = rgb(0x16181B)
let surfaceRaised = rgb(0x1F2226)

// MARK: - Loading and grading

func cgImage(_ url: URL) -> CGImage {
    guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
          let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { fatalError("missing \(url.path)") }
    return img
}
func raw(_ name: String) -> CGImage { cgImage(rawDir.appendingPathComponent(name + ".png")) }

var gradeCache: [String: CGImage] = [:]
func graded(_ photo: String, _ stock: String) -> CGImage {
    let key = photo + "/" + stock
    if let hit = gradeCache[key] { return hit }
    let input = CIImage(contentsOf: photoDir.appendingPathComponent(photo + ".png"))!
    let out = applyGrade(FilmStockCatalog.resolve(stock).grade, to: input)
    let img = ciContext.createCGImage(out, from: out.extent, format: .RGBA8, colorSpace: srgb)!
    gradeCache[key] = img
    return img
}
func stockName(_ id: String) -> String { FilmStockCatalog.resolve(id).name }

// MARK: - Drawing context (top-left origin)

final class Canvas {
    let ctx: CGContext
    init() {
        let pixelH = (H * outScale).rounded()
        ctx = CGContext(data: nil, width: Int((W * outScale).rounded()), height: Int(pixelH), bitsPerComponent: 8,
                        bytesPerRow: 0, space: srgb, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        ctx.translateBy(x: 0, y: pixelH)
        ctx.scaleBy(x: outScale, y: -outScale)
        ctx.interpolationQuality = .high
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
    }

    func image(_ img: CGImage, in r: CGRect) {
        ctx.saveGState()
        ctx.translateBy(x: r.minX, y: r.maxY)
        ctx.scaleBy(x: 1, y: -1)
        ctx.draw(img, in: CGRect(origin: .zero, size: r.size))
        ctx.restoreGState()
    }

    /// Aspect-fill `img` into `r`, cropping the overflow, with an optional
    /// horizontal focus (0 = left, 0.5 = centre, 1 = right).
    func fill(_ img: CGImage, in r: CGRect, focusX: CGFloat = 0.5) {
        let iw = CGFloat(img.width), ih = CGFloat(img.height)
        let s = max(r.width / iw, r.height / ih)
        let dw = iw * s, dh = ih * s
        let dx = r.minX - (dw - r.width) * focusX
        let dy = r.minY - (dh - r.height) / 2
        ctx.saveGState()
        ctx.clip(to: r)
        image(img, in: CGRect(x: dx, y: dy, width: dw, height: dh))
        ctx.restoreGState()
    }

    func rounded(_ r: CGRect, _ radius: CGFloat) -> CGPath {
        CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil)
    }

    /// Shadows are specified in bitmap space, which is y-up.
    func shadow(blur: CGFloat, y: CGFloat, alpha: CGFloat) {
        ctx.setShadow(offset: CGSize(width: 0, height: -y * outScale), blur: blur * outScale,
                      color: CGColor(gray: 0, alpha: alpha))
    }

    func rotated(about c: CGPoint, degrees: CGFloat, _ body: () -> Void) {
        ctx.saveGState()
        ctx.translateBy(x: c.x, y: c.y)
        ctx.rotate(by: degrees * .pi / 180)
        ctx.translateBy(x: -c.x, y: -c.y)
        body()
        ctx.restoreGState()
    }

    func output() -> CGImage { ctx.makeImage()! }
}

// MARK: - Type

func serif(_ size: CGFloat, italic: Bool = false, weight: NSFont.Weight = .semibold) -> NSFont {
    var d = NSFont.systemFont(ofSize: size, weight: weight).fontDescriptor.withDesign(.serif)!
    if italic { d = d.withSymbolicTraits(.italic) }
    return NSFont(descriptor: d, size: size)!
}
func sans(_ size: CGFloat, _ weight: NSFont.Weight = .semibold) -> NSFont { .systemFont(ofSize: size, weight: weight) }
func mono(_ size: CGFloat, _ weight: NSFont.Weight = .medium) -> NSFont { .monospacedSystemFont(ofSize: size, weight: weight) }

@discardableResult
func text(_ s: String, _ font: NSFont, _ color: CGColor, x: CGFloat = 0, y: CGFloat, width: CGFloat = W,
          align: NSTextAlignment = .center, kern: CGFloat = 0) -> CGFloat {
    let p = NSMutableParagraphStyle()
    p.alignment = align
    let a = NSAttributedString(string: s, attributes: [
        .font: font, .foregroundColor: NSColor(cgColor: color)!, .kern: kern, .paragraphStyle: p,
    ])
    let h = ceil(a.boundingRect(with: CGSize(width: width, height: 1000), options: [.usesLineFragmentOrigin]).height)
    a.draw(in: CGRect(x: x, y: y, width: width, height: h + 4))
    return h
}
func textWidth(_ s: String, _ font: NSFont, kern: CGFloat = 0) -> CGFloat {
    NSAttributedString(string: s, attributes: [.font: font, .kern: kern]).size().width
}

// MARK: - Shared pieces

enum Backdrop { case graphite, paper, navy }

let grainTile: CGImage = {
    let noise = CIFilter(name: "CIRandomGenerator")!.outputImage!
        .cropped(to: CGRect(x: 0, y: 0, width: W, height: H))
        .applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 0])
    return ciContext.createCGImage(noise, from: noise.extent, format: .RGBA8, colorSpace: srgb)!
}()

func backdrop(_ c: Canvas, _ kind: Backdrop, glow: CGPoint) {
    let ctx = c.ctx
    let (top, bottom, glowColor, grainAlpha): (CGColor, CGColor, CGColor, CGFloat) = switch kind {
    case .graphite: (rgb(0x17191C), canvas, rgb(0xF4550B, 0.16), 0.07)
    case .paper: (rgb(0xF4ECDD), rgb(0xE6D8C0), rgb(0xFFFFFF, 0.55), 0.10)
    case .navy: (rgb(0x223241), rgb(0x121B24), rgb(0xF4550B, 0.13), 0.07)
    }
    let g = CGGradient(colorsSpace: srgb, colors: [top, bottom] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: H), options: [])
    let rg = CGGradient(colorsSpace: srgb, colors: [glowColor, glowColor.copy(alpha: 0)!] as CFArray, locations: [0, 1])!
    ctx.drawRadialGradient(rg, startCenter: glow, startRadius: 0, endCenter: glow, endRadius: 1100, options: [])
    ctx.saveGState()
    ctx.setAlpha(grainAlpha)
    ctx.setBlendMode(.overlay)
    c.image(grainTile, in: CGRect(x: 0, y: 0, width: W, height: H))
    ctx.restoreGState()
}

/// Small tracked kicker plus a two-line serif headline; the second line is italic.
func headline(_ kicker: String, _ line1: String, _ line2: String, dark: Bool = true) {
    let fg = dark ? cream : ink
    text(kicker, sans(32, .bold), dark ? amber : amberInk, y: 150, kern: 6)
    text(line1, serif(116), fg, y: 214, kern: -2.5)
    text(line2, serif(116, italic: true, weight: .medium), fg, y: 352, kern: -2.5)
}

/// An iPhone 17 Pro Max-proportioned body around an unedited screen capture.
/// Returns the screen rect so callouts can align with real UI.
@discardableResult
func phone(_ c: Canvas, _ shot: CGImage, x: CGFloat, y: CGFloat, width w: CGFloat) -> CGRect {
    let ctx = c.ctx
    let bezel = w * 0.026
    let screenW = w - bezel * 2
    let screenH = screenW * shotH / shotW
    let body = CGRect(x: x, y: y, width: w, height: screenH + bezel * 2)
    let screen = body.insetBy(dx: bezel, dy: bezel)
    let screenRadius = screenW * 0.128
    let bodyRadius = screenRadius + bezel

    // Side buttons.
    ctx.setFillColor(rgb(0x2A2C30))
    for (yy, hh) in [(0.17, 0.045), (0.245, 0.075), (0.335, 0.075)] {
        ctx.addPath(c.rounded(CGRect(x: x - 5, y: y + body.height * yy, width: 10, height: body.height * hh), 4))
    }
    ctx.addPath(c.rounded(CGRect(x: body.maxX - 5, y: y + body.height * 0.26, width: 10, height: body.height * 0.11), 4))
    ctx.fillPath()

    ctx.saveGState()
    c.shadow(blur: 90, y: 50, alpha: 0.55)
    ctx.setFillColor(rgb(0x0A0A0B))
    ctx.addPath(c.rounded(body, bodyRadius))
    ctx.fillPath()
    ctx.restoreGState()

    // Titanium rim.
    ctx.setLineWidth(5)
    ctx.setStrokeColor(rgb(0x4A4C51))
    ctx.addPath(c.rounded(body.insetBy(dx: 2.5, dy: 2.5), bodyRadius - 2.5))
    ctx.strokePath()
    ctx.setLineWidth(2)
    ctx.setStrokeColor(rgb(0x000000))
    ctx.addPath(c.rounded(body.insetBy(dx: 6, dy: 6), bodyRadius - 6))
    ctx.strokePath()

    ctx.saveGState()
    ctx.addPath(c.rounded(screen, screenRadius))
    ctx.clip()
    c.image(shot, in: screen)
    ctx.restoreGState()

    let islandW = screenW * 0.285, islandH = screenW * 0.084
    ctx.setFillColor(rgb(0x000000))
    ctx.addPath(c.rounded(CGRect(x: screen.midX - islandW / 2, y: screen.minY + screenW * 0.026,
                                 width: islandW, height: islandH), islandH / 2))
    ctx.fillPath()
    return screen
}

/// A cream-bordered print of a graded photograph, captioned with its film.
func filmPrint(_ c: Canvas, _ img: CGImage, center: CGPoint, width w: CGFloat, degrees: CGFloat, caption: String) {
    let border = w * 0.05
    let photoW = w - border * 2
    let photoH = photoW * 1.18
    let h = border + photoH + w * 0.16
    let r = CGRect(x: center.x - w / 2, y: center.y - h / 2, width: w, height: h)
    c.rotated(about: center, degrees: degrees) {
        c.ctx.saveGState()
        c.shadow(blur: 50, y: 26, alpha: 0.5)
        c.ctx.setFillColor(rgb(0xF3ECDF))
        c.ctx.fill(r)
        c.ctx.restoreGState()
        c.fill(img, in: CGRect(x: r.minX + border, y: r.minY + border, width: photoW, height: photoH))
        text(caption.uppercased(), mono(w * 0.05, .semibold), rgb(0x5B5348), x: r.minX, y: r.minY + border + photoH + w * 0.045,
             width: w, kern: 3)
    }
}

/// Lifts the postcard out of a Finish capture: canvas-coloured pixels reachable
/// from the edge of the preview area become transparent, so deckled and
/// bordered edges keep their real shape.
func liftPostcard(_ shot: CGImage, top: CGFloat = 300, bottom: CGFloat = 1860) -> CGImage {
    let region = CGRect(x: 0, y: top, width: 1320, height: bottom - top)
    let cropped = shot.cropping(to: region)!
    let w = cropped.width, h = cropped.height
    let bctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: srgb,
                         bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    bctx.draw(cropped, in: CGRect(x: 0, y: 0, width: w, height: h))
    // Bitmap memory starts at the top row, matching CGImage cropping rows.
    let px = bctx.data!.bindMemory(to: UInt8.self, capacity: w * h * 4)
    func isBackground(_ i: Int) -> Bool {
        let r = Int(px[i * 4]), g = Int(px[i * 4 + 1]), b = Int(px[i * 4 + 2])
        return max(r, g, b) < 70
    }
    var seen = [Bool](repeating: false, count: w * h)
    var stack: [Int] = []
    for x in 0..<w { stack.append(x); stack.append((h - 1) * w + x) }
    for y in 0..<h { stack.append(y * w); stack.append(y * w + w - 1) }
    while let i = stack.popLast() {
        if seen[i] || !isBackground(i) { continue }
        seen[i] = true
        let x = i % w, y = i / w
        if x > 0 { stack.append(i - 1) }
        if x < w - 1 { stack.append(i + 1) }
        if y > 0 { stack.append(i - w) }
        if y < h - 1 { stack.append(i + w) }
    }
    var minX = w, minY = h, maxX = 0, maxY = 0
    for i in 0..<(w * h) {
        if seen[i] {
            px[i * 4] = 0; px[i * 4 + 1] = 0; px[i * 4 + 2] = 0; px[i * 4 + 3] = 0
        } else {
            let x = i % w, y = i / w
            minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
        }
    }
    let lifted = bctx.makeImage()!
    return lifted.cropping(to: CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1))!
}

func card(_ c: Canvas, _ img: CGImage, center: CGPoint, width w: CGFloat, degrees: CGFloat) {
    let h = w * CGFloat(img.height) / CGFloat(img.width)
    let r = CGRect(x: center.x - w / 2, y: center.y - h / 2, width: w, height: h)
    c.rotated(about: center, degrees: degrees) {
        c.ctx.saveGState()
        c.shadow(blur: 46, y: 24, alpha: 0.32)
        c.image(img, in: r)
        c.ctx.restoreGState()
    }
}

/// A magnified slice of the real screen, floated over the phone.
/// A magnified slice of a capture on its own panel. The slice sits inside the
/// panel with breathing room on every side, and its left and right edges fade
/// into the panel (the app's own background colour) from `fadeFrom` (a fraction
/// of the slice's height) down, so a sideways-scrolling row reads as continuing
/// rather than cut off.
func callout(_ c: Canvas, _ shot: CGImage, sourceY: CGFloat, sourceH: CGFloat, y: CGFloat, width w: CGFloat,
             padX: CGFloat = 44, padY: CGFloat = 34, fade: CGFloat = 80, fadeFrom: CGFloat = 0) {
    let slice = shot.cropping(to: CGRect(x: 0, y: sourceY, width: shotW, height: sourceH))!
    let iw = w - padX * 2
    let ih = iw * sourceH / shotW
    let r = CGRect(x: (W - w) / 2, y: y, width: w, height: ih + padY * 2)
    let ir = CGRect(x: r.minX + padX, y: r.minY + padY, width: iw, height: ih)
    c.ctx.saveGState()
    c.shadow(blur: 70, y: 34, alpha: 0.6)
    c.ctx.setFillColor(surface)
    c.ctx.addPath(c.rounded(r, 44))
    c.ctx.fillPath()
    c.ctx.restoreGState()
    c.image(slice, in: ir)
    let clear = surface.copy(alpha: 0)!
    let g = CGGradient(colorsSpace: srgb, colors: [surface, clear] as CFArray, locations: [0, 1])!
    for (from, to) in [(ir.minX, ir.minX + fade), (ir.maxX, ir.maxX - fade)] {
        c.ctx.saveGState()
        let top = ir.minY + ir.height * fadeFrom
        c.ctx.clip(to: CGRect(x: min(from, to), y: top, width: fade, height: ir.maxY - top))
        c.ctx.drawLinearGradient(g, start: CGPoint(x: from, y: 0), end: CGPoint(x: to, y: 0), options: [])
        c.ctx.restoreGState()
    }
    c.ctx.setStrokeColor(rgb(0xF6EFE2, 0.14))
    c.ctx.setLineWidth(2)
    c.ctx.addPath(c.rounded(r.insetBy(dx: 1, dy: 1), 43))
    c.ctx.strokePath()
}

func symbolImage(_ name: String?, _ font: NSFont, _ color: CGColor) -> NSImage? {
    guard let name else { return nil }
    return NSImage(systemSymbolName: name, accessibilityDescription: nil)?
        .withSymbolConfiguration(.init(pointSize: font.pointSize, weight: .semibold)
            .applying(.init(paletteColors: [NSColor(cgColor: color)!])))
}
func pillWidth(_ label: String, symbol: String?, font: NSFont) -> CGFloat {
    let icon = symbolImage(symbol, font, cream).map { $0.size.width + 14 } ?? 0
    return textWidth(label, font) + icon + 64
}

@discardableResult
func pill(_ c: Canvas, _ label: String, symbol: String?, center: CGPoint, font: NSFont, fg: CGColor, bg: CGColor,
          stroke: CGColor? = nil, height: CGFloat = 76) -> CGFloat {
    let w = pillWidth(label, symbol: symbol, font: font)
    let r = CGRect(x: center.x - w / 2, y: center.y - height / 2, width: w, height: height)
    c.ctx.setFillColor(bg)
    c.ctx.addPath(c.rounded(r, height / 2))
    c.ctx.fillPath()
    if let stroke {
        c.ctx.setStrokeColor(stroke)
        c.ctx.setLineWidth(2)
        c.ctx.addPath(c.rounded(r.insetBy(dx: 1, dy: 1), height / 2 - 1))
        c.ctx.strokePath()
    }
    var tx = r.minX + 32
    if let sym = symbolImage(symbol, font, fg) {
        let s = sym.size
        sym.draw(in: CGRect(x: tx, y: center.y - s.height / 2, width: s.width, height: s.height), from: .zero,
                 operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        tx += s.width + 14
    }
    text(label, font, fg, x: tx, y: center.y - font.pointSize * 0.62, width: w, align: .left)
    return w
}

// MARK: - Pages

/// Three short labels in a row of pills.
func pillRow(_ c: Canvas, _ items: [(String?, String)], y: CGFloat, dark: Bool) {
    let font = sans(31, .semibold)
    let widths = items.map { pillWidth($0.1, symbol: $0.0, font: font) }
    var x = (W - widths.reduce(0, +) - 18 * CGFloat(items.count - 1)) / 2
    for (item, w) in zip(items, widths) {
        pill(c, item.1, symbol: item.0, center: CGPoint(x: x + w / 2, y: y), font: font,
             fg: dark ? cream : ink, bg: dark ? rgb(0xF6EFE2, 0.08) : rgb(0xFFFFFF, 0.55),
             stroke: dark ? rgb(0xF6EFE2, 0.16) : rgb(0x1E2A34, 0.12), height: 80)
        x += w + 18
    }
}

/// The search-results lead: the front and back of one real exported postcard.
func postcardHeroPage(_ c: Canvas) {
    backdrop(c, .paper, glow: CGPoint(x: W * 0.35, y: 900))
    headline("POSTCARD & FILM CAMERA", "Your photos,", "made into postcards.", dark: false)
    // Below the top bar and above the turn-over button of each capture.
    let back = liftPostcard(raw("postcard-back"), top: 380, bottom: 1500)
    let front = liftPostcard(raw("postcard-front"), top: 380, bottom: 1600)
    card(c, back, center: CGPoint(x: 735, y: 1180), width: 920, degrees: 6)
    card(c, front, center: CGPoint(x: 470, y: 1990), width: 800, degrees: -7)
    pillRow(c, [("pencil", "Write on the back"), ("seal", "Postmark"), ("envelope", "Stamp")], y: 2700, dark: false)
}

func cameraPage(_ c: Canvas) {
    backdrop(c, .paper, glow: CGPoint(x: W / 2, y: 1300))
    headline("AN INSTANT CAMERA", "Shoot it.", "Watch it print.", dark: false)
    filmPrint(c, graded("09-beach-run", "sunbleached"), center: CGPoint(x: 160, y: 1180), width: 400, degrees: -8,
              caption: stockName("sunbleached"))
    filmPrint(c, graded("15-concert", "everyday"), center: CGPoint(x: 1170, y: 2150), width: 390, degrees: 7,
              caption: stockName("everyday"))
    phone(c, raw("print-ejects"), x: 215, y: 600, width: 890)
}

func backPage(_ c: Canvas) {
    backdrop(c, .graphite, glow: CGPoint(x: W / 2, y: 1100))
    headline("POSTCARDS, BOTH SIDES", "Turn it over.", "Write on the back.")
    phone(c, raw("postcard-back"), x: 215, y: 600, width: 890)
    text("NOTE  ·  DRAWING  ·  POSTMARK  ·  STAMP  ·  PAPER", sans(28, .semibold), rgb(0xF6EFE2, 0.62), y: 2660, kern: 4)
}

func shelfPage(_ c: Canvas) {
    backdrop(c, .paper, glow: CGPoint(x: W / 2, y: 1200))
    headline("21 FILMS", "Load a film,", "then shoot.", dark: false)
    phone(c, raw("film-shelf"), x: 215, y: 600, width: 890)
    text("SIX FREE  ·  FIFTEEN WITH POSTIE COMPLETE", sans(28, .semibold), rgb(0x1E2A34, 0.62), y: 2660, kern: 4)
}

func layersPage(_ c: Canvas) {
    backdrop(c, .graphite, glow: CGPoint(x: W / 2, y: 1300))
    headline("ADJUST", "One film,", "then another on top.")
    let shot = raw("adjust-layers")
    let screen = phone(c, shot, x: 200, y: 600, width: 920)
    let scale = screen.width / shotW
    // Layer chips, film tabs and the whole first row of films with their names.
    let sourceY: CGFloat = 1908, sourceH: CGFloat = 688
    let w: CGFloat = 1220, padX: CGFloat = 44, padY: CGFloat = 34
    let calloutH = (w - padX * 2) / shotW * sourceH + padY * 2
    let y = screen.minY + (sourceY + sourceH / 2) * scale - calloutH / 2
    callout(c, shot, sourceY: sourceY, sourceH: sourceH, y: y, width: w, padX: padX, padY: padY, fadeFrom: 0.42)
}

func comparePage(_ c: Canvas) {
    backdrop(c, .graphite, glow: CGPoint(x: W / 2, y: 900))
    headline("ORIGINAL  ·  FILM", "Same moment,", "new feeling.")
    let photo = "05-coastal-drive", film = "goldenHour"
    let before = graded(photo, "original"), after = graded(photo, film)
    let r = CGRect(x: 70, y: 590, width: 1180, height: 1590)
    let split = r.minX + r.width * 0.46
    c.ctx.saveGState()
    c.shadow(blur: 80, y: 40, alpha: 0.6)
    c.ctx.setFillColor(canvas)
    c.ctx.addPath(c.rounded(r, 44))
    c.ctx.fillPath()
    c.ctx.restoreGState()
    c.ctx.saveGState()
    c.ctx.addPath(c.rounded(r, 44))
    c.ctx.clip()
    c.fill(after, in: r, focusX: 0.35)
    c.ctx.clip(to: CGRect(x: r.minX, y: r.minY, width: split - r.minX, height: r.height))
    c.fill(before, in: r, focusX: 0.35)
    c.ctx.restoreGState()
    c.ctx.setFillColor(cream)
    c.ctx.fill(CGRect(x: split - 3, y: r.minY, width: 6, height: r.height))
    let hc = CGPoint(x: split, y: r.midY)
    c.ctx.saveGState()
    c.shadow(blur: 24, y: 8, alpha: 0.4)
    c.ctx.fillEllipse(in: CGRect(x: hc.x - 46, y: hc.y - 46, width: 92, height: 92))
    c.ctx.restoreGState()
    if let sym = NSImage(systemSymbolName: "chevron.left.chevron.right", accessibilityDescription: nil)?
        .withSymbolConfiguration(.init(pointSize: 34, weight: .bold).applying(.init(paletteColors: [NSColor(cgColor: ink)!]))) {
        sym.draw(in: CGRect(x: hc.x - sym.size.width / 2, y: hc.y - sym.size.height / 2, width: sym.size.width, height: sym.size.height),
                 from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
    }
    pill(c, "ORIGINAL", symbol: nil, center: CGPoint(x: r.minX + 150, y: r.maxY - 70), font: sans(28, .bold),
             fg: cream, bg: rgb(0x000000, 0.55))
    let filmLabel = stockName(film).uppercased()
    let fw = textWidth(filmLabel, sans(28, .bold)) + 64
    pill(c, filmLabel, symbol: nil, center: CGPoint(x: r.maxX - 34 - fw / 2, y: r.maxY - 70), font: sans(28, .bold),
             fg: onAmber, bg: amber)
    let films = ["original", "fadedInstant", film, "silver", "lightLeak"]
    let tw: CGFloat = 196, th: CGFloat = 245, gap: CGFloat = 30
    var x = (W - (tw * 5 + gap * 4)) / 2
    for id in films {
        let t = CGRect(x: x, y: 2290, width: tw, height: th)
        c.ctx.saveGState()
        c.ctx.addPath(c.rounded(t, 22))
        c.ctx.clip()
        c.fill(graded(photo, id), in: t, focusX: 0.35)
        c.ctx.restoreGState()
        let selected = id == film
        if selected {
            c.ctx.setStrokeColor(amber)
            c.ctx.setLineWidth(6)
            c.ctx.addPath(c.rounded(t.insetBy(dx: -7, dy: -7), 28))
            c.ctx.strokePath()
        }
        text(stockName(id), sans(28, selected ? .bold : .medium), selected ? amber : rgb(0xF6EFE2, 0.72),
             x: t.minX - 20, y: t.maxY + 22, width: tw + 40)
        x += tw + gap
    }
}

func collectionPage(_ c: Canvas) {
    backdrop(c, .navy, glow: CGPoint(x: W / 2, y: 1250))
    headline("THE COLLECTION", "Every print,", "kept.")
    phone(c, raw("collection"), x: 215, y: 600, width: 890)
    text("SHARE AGAIN  ·  KEEP EDITING  ·  ON YOUR DEVICE", sans(28, .semibold), rgb(0xF6EFE2, 0.62), y: 2660, kern: 4)
}

/// Rows of the paywall capture above its purchase button; screenshots never
/// show the price, so the phone runs off the bottom of the page before it.
let paywallVisibleH: CGFloat = 2250

func bleedingPhone(_ c: Canvas, _ shot: CGImage, width w: CGFloat, visibleH: CGFloat) {
    let bezel = w * 0.026
    let scale = (w - bezel * 2) / shotW
    phone(c, shot, x: (W - w) / 2, y: H - visibleH * scale - bezel, width: w)
}

func completePage(_ c: Canvas) {
    backdrop(c, .navy, glow: CGPoint(x: W / 2, y: 1300))
    headline("SIX FILMS FREE", "Private by design.", "Pay once.")
    bleedingPhone(c, raw("complete"), width: 1180, visibleH: paywallVisibleH)
    pillRow(c, [("iphone", "Photos stay on device"), ("checkmark.seal", "No subscription")], y: 700, dark: true)
}

// MARK: - Output

let pages: [(String, (Canvas) -> Void)] = [
    ("01-postcard", postcardHeroPage),
    ("02-camera", cameraPage),
    ("03-back", backPage),
    ("04-shelf", shelfPage),
    ("05-layers", layersPage),
    ("06-compare", comparePage),
    ("07-collection", collectionPage),
    ("08-complete", completePage),
]

@main
enum RenderScreenshots {
    /// render-screenshots [page prefix]
    static func main() throws {
        let only = CommandLine.arguments.dropFirst().first
        try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
        for old in (try? FileManager.default.contentsOfDirectory(at: outDir, includingPropertiesForKeys: nil)) ?? []
        where old.pathExtension == "png" && (only == nil || old.lastPathComponent.hasPrefix(only!)) {
            try FileManager.default.removeItem(at: old)
        }
        for (name, draw) in pages where only == nil || name.hasPrefix(only!) {
            let c = Canvas()
            draw(c)
            let url = outDir.appendingPathComponent(name + ".png")
            let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
            CGImageDestinationAddImage(dest, c.output(), nil)
            CGImageDestinationFinalize(dest)
            Swift.print("wrote \(name)")
        }
    }
}
