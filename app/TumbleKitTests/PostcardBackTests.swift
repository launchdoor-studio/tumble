import CoreLocation
import Foundation
import ImageIO
import PencilKit
import SwiftUI
import Testing
import UIKit
@testable import TumbleKit

struct PostcardBackTests {
    // MARK: Recipe compatibility

    @Test func recipesFromBeforeTheBackDecodeWithADefaultBack() throws {
        let legacy = #"{"stockID":"fadedInstant","intensity":0.8,"cropPreset":"square","crop":{"x":0,"y":0,"width":1,"height":1},"quarterTurns":0,"straighten":0,"frameID":"classicInstant","note":"hi"}"#
        let recipe = try JSONDecoder().decode(EditRecipe.self, from: Data(legacy.utf8))
        #expect(recipe.back == PostcardBack())
        #expect(recipe.back.isIncluded == false)
        #expect(recipe.note == "hi")
    }

    @Test func backRoundTripsThroughTheRecipe() throws {
        var recipe = EditRecipe(stockID: "warmArchive", frameID: "vintagePostcard")
        recipe.back = PostcardBack(
            isIncluded: true,
            message: "See you soon",
            place: "Lisbon",
            stampID: PostcardStamp.sunset.rawValue,
            paperID: PostcardPaper.kraft.rawValue,
            drawing: Data([1, 2, 3]),
            drawingCanvasWidth: 320
        )
        let decoded = try JSONDecoder().decode(EditRecipe.self, from: JSONEncoder().encode(recipe))
        #expect(decoded == recipe)
    }

    @Test func unknownStampAndPaperFallBack() {
        let back = PostcardBack(stampID: "gone", paperID: "gone")
        #expect(back.stamp == .airmail)
        #expect(back.paper == .cream)
    }

    // MARK: Limits

    @Test func messageKeepsAtMostFiveLinesAndTheLengthCap() {
        let lines = (1...8).map { "line \($0)" }.joined(separator: "\n")
        #expect(PostcardMessage.clamp(lines).split(separator: "\n").count == PostcardMessage.maxLines)
        let long = String(repeating: "a", count: PostcardMessage.maxLength + 40)
        #expect(PostcardMessage.clamp(long).count == PostcardMessage.maxLength)
    }

    @Test func placeIsOneShortLine() {
        #expect(PostcardPlace.clamp("San\nFrancisco") == "San Francisco")
        #expect(PostcardPlace.clamp(String(repeating: "x", count: 60)).count == PostcardPlace.maxLength)
    }

    @Test func drawingNeedsDataAndACanvasWidth() {
        #expect(!PostcardBack(drawing: Data([1]), drawingCanvasWidth: 0).hasDrawing)
        #expect(!PostcardBack(drawing: nil, drawingCanvasWidth: 300).hasDrawing)
        #expect(PostcardBack(drawing: Data([1]), drawingCanvasWidth: 300).hasDrawing)
    }

    // MARK: Photo location

    @Test func gpsBlockBecomesASignedCoordinate() throws {
        let coordinate = try #require(PhotoLocation.coordinate(fromGPS: [
            kCGImagePropertyGPSLatitude: 38.7139,
            kCGImagePropertyGPSLatitudeRef: "N",
            kCGImagePropertyGPSLongitude: 9.1394,
            kCGImagePropertyGPSLongitudeRef: "W",
        ]))
        #expect(abs(coordinate.latitude - 38.7139) < 0.0001)
        #expect(abs(coordinate.longitude + 9.1394) < 0.0001)
    }

    @Test func zeroAndMissingCoordinatesAreIgnored() {
        #expect(PhotoLocation.coordinate(fromGPS: [
            kCGImagePropertyGPSLatitude: 0.0,
            kCGImagePropertyGPSLongitude: 0.0,
        ]) == nil)
        #expect(PhotoLocation.coordinate(fromGPS: [kCGImagePropertyGPSLatitude: 10.0]) == nil)
    }

    @Test func aJpegWithGPSIsRead() throws {
        let data = try Self.jpeg(gps: [
            kCGImagePropertyGPSLatitude: 48.8566,
            kCGImagePropertyGPSLatitudeRef: "N",
            kCGImagePropertyGPSLongitude: 2.3522,
            kCGImagePropertyGPSLongitudeRef: "E",
        ])
        let coordinate = try #require(PhotoLocation.coordinate(in: data))
        #expect(abs(coordinate.latitude - 48.8566) < 0.001)
        #expect(PhotoLocation.coordinate(in: try Self.jpeg(gps: nil)) == nil)
    }

    // MARK: Rendering

    @MainActor
    @Test func backRendersAtTheFrontsSize() throws {
        let width: CGFloat = 600
        let aspect = PostcardFrameStyle.vintagePostcard.renderAspect(hasNote: false)
        let view = PostcardBackView(
            back: PostcardBack(isIncluded: true, place: "Lisbon", stampID: PostcardStamp.aperture.rawValue),
            capturedAt: Date(timeIntervalSince1970: 1_780_000_000),
            width: width,
            aspect: aspect
        )
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        let image = try #require(renderer.uiImage)
        #expect(abs(image.size.width - width) < 1)
        #expect(abs(image.size.height - width * aspect) < 1)
    }

    @MainActor
    @Test func everyStampAndPaperRenders() throws {
        for stamp in PostcardStamp.allCases {
            for paper in PostcardPaper.allCases {
                let view = PostcardBackView(
                    back: PostcardBack(stampID: stamp.rawValue, paperID: paper.rawValue),
                    capturedAt: Date(),
                    width: 300,
                    aspect: 1.25
                )
                let renderer = ImageRenderer(content: view)
                renderer.scale = 1
                #expect(renderer.uiImage != nil, "\(stamp) on \(paper)")
            }
        }
    }

    @MainActor
    @Test func drawingIsScaledByWidth() throws {
        let stroke = PKStroke(
            ink: PKInk(.pen, color: .black),
            path: PKStrokePath(
                controlPoints: [
                    PKStrokePoint(location: CGPoint(x: 10, y: 10), timeOffset: 0, size: CGSize(width: 4, height: 4), opacity: 1, force: 1, azimuth: 0, altitude: .pi / 2),
                    PKStrokePoint(location: CGPoint(x: 90, y: 90), timeOffset: 0.1, size: CGSize(width: 4, height: 4), opacity: 1, force: 1, azimuth: 0, altitude: .pi / 2),
                ],
                creationDate: Date()
            )
        )
        let back = PostcardBack(drawing: PKDrawing(strokes: [stroke]).dataRepresentation(), drawingCanvasWidth: 100)
        let image = try #require(PostcardDrawingRenderer.image(for: back, width: 400, height: 500, scale: 1))
        // A 100-point canvas drawn into a 400-pixel card: four times larger.
        #expect(abs(image.size.width * image.scale - 400) < 2)
        #expect(abs(image.size.height * image.scale - 500) < 2)
    }

    // MARK: Helpers

    private static func jpeg(gps: [CFString: Any]?) throws -> Data {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { context in
            UIColor.orange.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        }
        let cgImage = try #require(image.cgImage)
        let output = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(output, "public.jpeg" as CFString, 1, nil))
        var properties: [CFString: Any] = [:]
        if let gps { properties[kCGImagePropertyGPSDictionary] = gps }
        CGImageDestinationAddImage(destination, cgImage, properties as CFDictionary)
        #expect(CGImageDestinationFinalize(destination))
        return output as Data
    }
}
