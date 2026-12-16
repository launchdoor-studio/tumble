import Foundation
import SwiftUI

/// The back of a postcard: a handwritten message, an optional finger drawing,
/// a postmark with the date and an optional place, a stamp, and the paper it
/// is printed on. Part of `EditRecipe`, so a reopened print keeps its back.
public struct PostcardBack: Codable, Equatable, Sendable {
    /// Whether the back is exported with the front. Turned on the first time
    /// someone opens the back, so a postcard nobody turned over stays one image.
    public var isIncluded: Bool
    public var message: String
    /// Postmark place, e.g. "Lisbon". Empty means the postmark shows only the date.
    public var place: String
    public var stampID: String
    public var paperID: String
    /// `PKDrawing.dataRepresentation()`, drawn on a canvas `drawingCanvasWidth`
    /// points wide whose top-left is the back's top-left. Rendering scales it
    /// by width, so the drawing keeps its place at any size.
    public var drawing: Data?
    public var drawingCanvasWidth: Double

    public static let defaultMessage = "Wish you were here."

    public init(
        isIncluded: Bool = false,
        message: String = PostcardBack.defaultMessage,
        place: String = "",
        stampID: String = PostcardStamp.airmail.rawValue,
        paperID: String = PostcardPaper.cream.rawValue,
        drawing: Data? = nil,
        drawingCanvasWidth: Double = 0
    ) {
        self.isIncluded = isIncluded
        self.message = PostcardMessage.clamp(message)
        self.place = PostcardPlace.clamp(place)
        self.stampID = stampID
        self.paperID = paperID
        self.drawing = drawing
        self.drawingCanvasWidth = max(0, drawingCanvasWidth)
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            isIncluded: try container.decodeIfPresent(Bool.self, forKey: .isIncluded) ?? false,
            message: try container.decodeIfPresent(String.self, forKey: .message) ?? PostcardBack.defaultMessage,
            place: try container.decodeIfPresent(String.self, forKey: .place) ?? "",
            stampID: try container.decodeIfPresent(String.self, forKey: .stampID) ?? PostcardStamp.airmail.rawValue,
            paperID: try container.decodeIfPresent(String.self, forKey: .paperID) ?? PostcardPaper.cream.rawValue,
            drawing: try container.decodeIfPresent(Data.self, forKey: .drawing),
            drawingCanvasWidth: try container.decodeIfPresent(Double.self, forKey: .drawingCanvasWidth) ?? 0
        )
    }

    public var stamp: PostcardStamp { PostcardStamp(rawValue: stampID) ?? .airmail }
    public var paper: PostcardPaper { PostcardPaper(rawValue: paperID) ?? .cream }
    public var hasDrawing: Bool { drawing?.isEmpty == false && drawingCanvasWidth > 0 }
}

/// Rules for the message written on the back. Longer than the front caption
/// and allowed to wrap, but capped so it never crowds the card.
public enum PostcardMessage {
    public static let maxLength = 160
    public static let maxLines = 5

    /// Trims to the limit and keeps at most `maxLines` lines.
    public static func clamp(_ text: String) -> String {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
        let kept = lines.prefix(maxLines).joined(separator: "\n")
        return String(kept.prefix(maxLength))
    }
}

/// Rules for the place on the postmark: one short line.
public enum PostcardPlace {
    public static let maxLength = 24

    public static func clamp(_ text: String) -> String {
        let flattened = text.replacingOccurrences(of: "\n", with: " ")
        return String(flattened.prefix(maxLength))
    }
}

/// Stamps drawn in code, so they stay sharp at full export size.
public enum PostcardStamp: String, CaseIterable, Identifiable, Sendable {
    case airmail
    case sunset
    case aperture

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .airmail: "Air Mail"
        case .sunset: "Sunset"
        case .aperture: "Aperture"
        }
    }
}

/// Paper stocks for the back, each with its own ink colour.
public enum PostcardPaper: String, CaseIterable, Identifiable, Sendable {
    case cream
    case kraft
    case linen

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .cream: "Cream"
        case .kraft: "Kraft"
        case .linen: "Linen"
        }
    }

    public var color: Color {
        switch self {
        case .cream: Palette.printStock
        case .kraft: Color(hex: 0xC9A57A)
        case .linen: Color(hex: 0xFBF9F4)
        }
    }

    public var ink: Color {
        switch self {
        case .cream: Palette.ink
        case .kraft: Color(hex: 0x2B1E14)
        case .linen: Color(hex: 0x1D2A44)
        }
    }

    /// Strength of the paper's fibre grain.
    var grain: Double {
        switch self {
        case .cream: 0.22
        case .kraft: 0.38
        case .linen: 0.14
        }
    }
}
