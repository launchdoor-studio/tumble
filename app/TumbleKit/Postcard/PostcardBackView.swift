import PencilKit
import SwiftUI
import UIKit

/// The back of a postcard, drawn at any width. It matches the front's size
/// (`aspect` is the front frame's height / width), so the two exported images
/// line up as a set and the in-app flip shows one card. Everything is sized
/// from `width`, so the on-screen preview and the export are the same picture.
public struct PostcardBackView: View {
    private let back: PostcardBack
    private let capturedAt: Date
    private let width: CGFloat
    private let aspect: CGFloat
    private let showsMessagePlaceholder: Bool
    @Environment(\.displayScale) private var displayScale

    public init(
        back: PostcardBack,
        capturedAt: Date,
        width: CGFloat,
        aspect: CGFloat,
        showsMessagePlaceholder: Bool = false
    ) {
        self.back = back
        self.capturedAt = capturedAt
        self.width = width
        self.aspect = aspect
        self.showsMessagePlaceholder = showsMessagePlaceholder
    }

    private var height: CGFloat { width * aspect }
    private var paper: PostcardPaper { back.paper }
    private var ink: Color { paper.ink }
    private var margin: CGFloat { width * 0.065 }

    public var body: some View {
        ZStack(alignment: .topLeading) {
            paperLayer
            VStack(alignment: .leading, spacing: 0) {
                header
                Rectangle()
                    .fill(ink.opacity(0.28))
                    .frame(height: max(0.75, width * 0.0016))
                    .padding(.top, width * 0.03)
                message
                    .padding(.top, width * 0.045)
                Spacer(minLength: 0)
                footer
            }
            .padding(margin)
            drawingLayer
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: width * 0.02))
        .overlay(
            RoundedRectangle(cornerRadius: width * 0.02)
                .strokeBorder(ink.opacity(0.1), lineWidth: max(0.75, width * 0.0012))
        )
    }

    // MARK: Paper

    private var paperLayer: some View {
        ZStack {
            paper.color
            GrainOverlay(opacity: paper.grain)
            RadialGradient(
                colors: [.clear, Color(hex: 0x5A3A1E, opacity: 0.12)],
                center: .center,
                startRadius: width * 0.35,
                endRadius: width * 0.95
            )
        }
        .frame(width: width, height: height)
    }

    // MARK: Header: title, stamp and postmark

    private var header: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: width * 0.008) {
                Text("POST CARD")
                    .font(Typography.displayFixed(width * 0.058, weight: .semibold))
                    .tracking(width * 0.012)
                    .foregroundStyle(ink.opacity(0.78))
                Text("Correspondence")
                    .font(Typography.sansFixed(width * 0.024))
                    .tracking(width * 0.003)
                    .foregroundStyle(ink.opacity(0.45))
            }
            .padding(.top, width * 0.012)
            Spacer(minLength: 0)
            // The postmark is struck across the stamp's lower-left corner. It
            // is an overlay so it never takes layout room from the stamp,
            // which stays pinned to the top-right corner.
            PostcardStampView(stamp: back.stamp, year: capturedAt, width: width * 0.19)
                .rotationEffect(.degrees(2))
                .overlay(alignment: .bottomLeading) {
                    PostmarkView(place: back.place, date: capturedAt, ink: ink, width: width)
                        .fixedSize()
                        .offset(x: -width * 0.17, y: width * 0.06)
                }
        }
    }

    // MARK: Message

    @ViewBuilder private var message: some View {
        let text = back.message.trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty || showsMessagePlaceholder {
            Text(text.isEmpty ? PostcardBack.defaultMessage : text)
                .font(Typography.scriptFixed(width * 0.07))
                .lineSpacing(width * 0.006)
                .foregroundStyle(ink.opacity(text.isEmpty ? 0.3 : 0.86))
                .lineLimit(PostcardMessage.maxLines)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: width * 0.84, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Footer: three ruled address lines, like a real card back

    private var footer: some View {
        VStack(alignment: .trailing, spacing: width * 0.055) {
            ForEach(0..<3, id: \.self) { _ in
                Rectangle()
                    .fill(ink.opacity(0.18))
                    .frame(width: width * 0.42, height: max(0.75, width * 0.0014))
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.bottom, width * 0.02)
    }

    // MARK: Drawing

    @ViewBuilder private var drawingLayer: some View {
        if let image = PostcardDrawingRenderer.image(
            for: back,
            width: width,
            height: height,
            scale: max(1, displayScale)
        ) {
            Image(uiImage: image)
                .resizable()
                .frame(width: width, height: height)
                .allowsHitTesting(false)
        }
    }
}

/// Renders the stored PencilKit drawing at a given width. Ink is always drawn
/// in light appearance: the app runs in dark mode, and PencilKit would
/// otherwise invert dark ink to light.
public enum PostcardDrawingRenderer {
    @MainActor
    public static func image(
        for back: PostcardBack,
        width: CGFloat,
        height: CGFloat,
        scale: CGFloat
    ) -> UIImage? {
        guard back.hasDrawing, let data = back.drawing, let drawing = try? PKDrawing(data: data) else {
            return nil
        }
        guard !drawing.strokes.isEmpty else { return nil }
        let factor = width / CGFloat(back.drawingCanvasWidth)
        let rect = CGRect(x: 0, y: 0, width: CGFloat(back.drawingCanvasWidth), height: height / factor)
        var image: UIImage?
        UITraitCollection(userInterfaceStyle: .light).performAsCurrent {
            image = drawing.image(from: rect, scale: factor * scale)
        }
        return image
    }
}

// MARK: - Postmark

/// A round postmark with the place and date, and wavy cancellation lines.
struct PostmarkView: View {
    let place: String
    let date: Date
    let ink: Color
    let width: CGFloat

    private var diameter: CGFloat { width * 0.2 }
    private var line: CGFloat { max(1, width * 0.0034) }

    var body: some View {
        HStack(spacing: -width * 0.03) {
            ZStack {
                Circle().strokeBorder(ink, lineWidth: line)
                Circle()
                    .strokeBorder(ink, lineWidth: line * 0.6)
                    .padding(diameter * 0.11)
                VStack(spacing: diameter * 0.03) {
                    Text(place.isEmpty ? "POSTED" : place.uppercased())
                        .font(.system(size: diameter * 0.1, weight: .semibold, design: .monospaced))
                        .lineLimit(1)
                        .minimumScaleFactor(0.45)
                        .frame(maxWidth: diameter * 0.62)
                    Text(date, format: .dateTime.day(.twoDigits).month(.abbreviated).year(.twoDigits))
                        .font(.system(size: diameter * 0.11, weight: .bold, design: .monospaced))
                        .textCase(.uppercase)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(maxWidth: diameter * 0.66)
                }
                .foregroundStyle(ink)
            }
            .frame(width: diameter, height: diameter)

            CancellationWaves()
                .stroke(ink, style: StrokeStyle(lineWidth: line * 1.2, lineCap: .round))
                .frame(width: width * 0.2, height: diameter * 0.55)
        }
        .opacity(0.6)
        .rotationEffect(.degrees(-9))
    }
}

/// Four wavy lines, the machine cancellation struck beside a postmark.
struct CancellationWaves: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let rows = 4
        let waves = 3.0
        for row in 0..<rows {
            let y = rect.minY + rect.height * (CGFloat(row) + 0.5) / CGFloat(rows)
            let amplitude = rect.height * 0.07
            path.move(to: CGPoint(x: rect.minX, y: y))
            let steps = 48
            for step in 1...steps {
                let t = CGFloat(step) / CGFloat(steps)
                let x = rect.minX + rect.width * t
                path.addLine(to: CGPoint(x: x, y: y + sin(t * .pi * 2 * waves) * amplitude))
            }
        }
        return path
    }
}

// MARK: - Stamps

/// A postage stamp with a perforated edge, drawn in code.
public struct PostcardStampView: View {
    let stamp: PostcardStamp
    let year: Date
    let width: CGFloat

    public init(stamp: PostcardStamp, year: Date, width: CGFloat) {
        self.stamp = stamp
        self.year = year
        self.width = width
    }

    private var height: CGFloat { width * 1.22 }
    private var hole: CGFloat { width * 0.035 }
    private var denomination: String {
        String(Calendar(identifier: .gregorian).component(.year, from: year) % 100)
    }

    public var body: some View {
        ZStack {
            PerforatedRectangle(holeRadius: hole)
                .fill(Color(hex: 0xFFFDF7), style: FillStyle(eoFill: true))
                .shadow(color: .black.opacity(0.18), radius: width * 0.02, y: width * 0.01)
            art
                .frame(width: width - hole * 4.4, height: height - hole * 4.4)
                .clipped()
        }
        .frame(width: width, height: height)
    }

    @ViewBuilder private var art: some View {
        switch stamp {
        case .airmail: airmail
        case .sunset: sunset
        case .aperture: aperture
        }
    }

    private var inner: CGFloat { width - hole * 4.4 }

    private var airmail: some View {
        ZStack {
            Color(hex: 0x26498A)
            Image(systemName: "paperplane.fill")
                .font(.system(size: inner * 0.36, weight: .regular))
                .foregroundStyle(Color(hex: 0xFFFDF7))
                .rotationEffect(.degrees(-12))
            VStack {
                denominationLabel(color: Color(hex: 0xFFFDF7))
                Spacer()
                Text("AIR MAIL")
                    .font(.system(size: inner * 0.12, weight: .bold, design: .monospaced))
                    .tracking(inner * 0.01)
                    .foregroundStyle(Color(hex: 0xFFFDF7))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            .padding(inner * 0.08)
        }
        .overlay(
            Rectangle().strokeBorder(Color(hex: 0xC63D2F), lineWidth: inner * 0.05)
        )
    }

    private var sunset: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(
                colors: [Color(hex: 0xF3B04A), Color(hex: 0xE5744A), Color(hex: 0xC2456A)],
                startPoint: .top, endPoint: .bottom
            )
            Circle()
                .fill(Color(hex: 0xFFE7A8))
                .frame(width: inner * 0.5, height: inner * 0.5)
                .offset(y: -inner * 0.3)
            VStack(spacing: inner * 0.035) {
                ForEach(0..<3, id: \.self) { index in
                    Rectangle()
                        .fill(Color(hex: 0x2B3A64, opacity: 0.9 - Double(index) * 0.15))
                        .frame(height: inner * 0.06)
                }
            }
            .padding(.bottom, inner * 0.08)
            VStack {
                denominationLabel(color: .white)
                Spacer()
            }
            .padding(inner * 0.08)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var aperture: some View {
        ZStack {
            Color(hex: 0xF4ECDA)
            Image(systemName: "camera.aperture")
                .font(.system(size: inner * 0.42, weight: .light))
                .foregroundStyle(Color(hex: 0xC9893F))
            VStack {
                denominationLabel(color: Color(hex: 0x1E2A34))
                Spacer()
                Text("POSTIE")
                    .font(.system(size: inner * 0.11, weight: .bold, design: .monospaced))
                    .tracking(inner * 0.02)
                    .foregroundStyle(Color(hex: 0x1E2A34))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            .padding(inner * 0.08)
        }
    }

    private func denominationLabel(color: Color) -> some View {
        HStack {
            Text(denomination)
                .font(.system(size: inner * 0.16, weight: .heavy, design: .serif))
                .foregroundStyle(color)
            Spacer()
        }
    }
}

/// A rectangle with semicircle bites along every edge: a stamp's perforations.
/// Fill with `eoFill` so the bites are cut out.
struct PerforatedRectangle: Shape {
    let holeRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path(rect)
        let spacing = holeRadius * 2.6
        // Side edges skip their ends: the top and bottom rows already cut the
        // corners, and a second circle there would cancel out under eoFill.
        func holes(along length: CGFloat, includesEnds: Bool = true, point: (CGFloat) -> CGPoint) {
            let count = max(2, Int(length / spacing))
            let step = length / CGFloat(count)
            for index in (includesEnds ? 0 : 1)...(includesEnds ? count : count - 1) {
                let center = point(CGFloat(index) * step)
                path.addEllipse(in: CGRect(
                    x: center.x - holeRadius, y: center.y - holeRadius,
                    width: holeRadius * 2, height: holeRadius * 2
                ))
            }
        }
        holes(along: rect.width) { CGPoint(x: rect.minX + $0, y: rect.minY) }
        holes(along: rect.width) { CGPoint(x: rect.minX + $0, y: rect.maxY) }
        holes(along: rect.height, includesEnds: false) { CGPoint(x: rect.minX, y: rect.minY + $0) }
        holes(along: rect.height, includesEnds: false) { CGPoint(x: rect.maxX, y: rect.minY + $0) }
        return path
    }
}
