import SwiftUI
import TumbleKit
import UIKit

/// The moulded cream body of Tumble's instant camera, and the small parts
/// drawn on it. Tumble's own design: no real camera's shape or colours.
enum CameraBody {
    static let shellTop = Color(hex: 0xF3EADB)
    static let shellBottom = Color(hex: 0xE9DDC8)
    /// Buttons pressed into the shell.
    static let recess = Color(hex: 0xDCCFB6)
    /// Print paper, a touch whiter than the shell.
    static let paper = Color(hex: 0xFBF8F1)
    static let ink = Palette.ink
    static let inkSoft = Color(hex: 0x6B645A)
    static let shutterLight = Color(hex: 0xE25A49)
    static let shutter = Color(hex: 0xC63D2F)
    static let shutterDeep = Color(hex: 0xA5301F)
    /// Shadows on the shell are warm, not black.
    static let shadow = Color(hex: 0x3C2814)

    static let shelfPaper = Palette.printStock
    static let freeTag = Color(hex: 0x3C6B3A)
    static let completeTag = Color(hex: 0xA5301F)

    static var shell: LinearGradient {
        LinearGradient(colors: [shellTop, shellBottom], startPoint: .top, endPoint: .bottom)
    }

    static func mono(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}

/// Each film's box colour, as printed on the shelf and on the Film button.
enum FilmBoxColor {
    static func color(for stockID: String) -> Color {
        Color(hex: hex[stockID] ?? 0xDFAB68)
    }

    /// The first word of the film's name, as printed on the box end.
    static func shortName(for stock: FilmStock) -> String {
        (stock.name.split(separator: " ").first.map(String.init) ?? stock.name).uppercased()
    }

    private static let hex: [String: UInt32] = [
        "original": 0xD9D2C3,
        FilmStockCatalog.LegacyID.fadedInstant: 0x9FB7B9,
        FilmStockCatalog.LegacyID.warmArchive: 0xC98F5A,
        "overcast": 0x8E99A6,
        "sunbleached": 0xE3C27A,
        "everyday": 0x6F9A6B,
        "disposable": 0xE2B13C,
        "flashNight": 0x2F3B63,
        "dateStamp": 0xE07A3A,
        "poolParty": 0x3FA7C9,
        "camcorder": 0x5C5C66,
        "silver": 0xB7B9BC,
        "charcoal": 0x3A3B3E,
        "sepiaPrint": 0x9C6B42,
        "platinum": 0xD7D3CB,
        "newsprint": 0xBDB6A6,
        "lightLeak": 0xE0604A,
        "goldenHour": 0xE59A3C,
        "fogged": 0xC9C6BD,
        "crossProcess": 0x7FA55A,
        "hazyFlare": 0xD9B8A0,
    ]
}

/// A round button pressed into the shell.
struct ShellButton: View {
    let systemName: String
    let accessibilityLabel: String
    var lit = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(CameraBody.ink)
                .frame(width: 44, height: 44)
                .background(lit ? Palette.amber : CameraBody.recess, in: Circle())
                .shadow(color: .white.opacity(0.7), radius: 0, y: 1)
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(accessibilityLabel)
    }
}

/// The red shutter set in an ink collar.
struct ShutterButton: View {
    var busy = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(RadialGradient(
                    colors: [CameraBody.shutterLight, CameraBody.shutter, CameraBody.shutterDeep],
                    center: UnitPoint(x: 0.35, y: 0.3),
                    startRadius: 2,
                    endRadius: 60
                ))
                .overlay {
                    if busy { ProgressView().tint(CameraBody.paper) }
                }
                .padding(8)
                .frame(width: 104, height: 104)
                .background(CameraBody.ink, in: Circle())
                .shadow(color: CameraBody.shadow.opacity(0.3), radius: 11, y: 10)
        }
        .buttonStyle(ShutterPressStyle())
        .accessibilityLabel("Take photo")
    }
}

private struct ShutterPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .brightness(configuration.isPressed ? -0.06 : 0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// The small film box on the Film button: the film's colour over its name.
struct MiniFilmBox: View {
    let stock: FilmStock

    var body: some View {
        VStack(spacing: 0) {
            FilmBoxColor.color(for: stock.id).frame(height: 30)
            Text(FilmBoxColor.shortName(for: stock))
                .font(CameraBody.mono(10))
                .tracking(0.5)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(CameraBody.ink)
                .padding(.horizontal, 4)
                .frame(maxHeight: .infinity)
        }
        .frame(width: 64, height: 64)
        .background(CameraBody.paper)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: CameraBody.shadow.opacity(0.18), radius: 5, y: 4)
    }
}

/// The slot under the viewfinder that prints come out of.
struct PrintSlot: View {
    var body: some View {
        Capsule()
            .fill(CameraBody.ink)
            .overlay {
                Capsule()
                    .stroke(.black.opacity(0.6), lineWidth: 3)
                    .blur(radius: 2)
                    .offset(y: 2)
                    .clipShape(Capsule())
            }
            .shadow(color: .white.opacity(0.7), radius: 0, y: 1)
            .frame(height: 12)
            .accessibilityHidden(true)
    }
}
