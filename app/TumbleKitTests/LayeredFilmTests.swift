import Foundation
import Testing
import UIKit
@testable import TumbleKit

/// 3.2: a second film can be laid over the first film's result.
struct LayeredFilmTests {
    @Test func recipesFromBeforeLayersDecodeWithNoTopFilm() throws {
        let legacy = #"{"stockID":"fadedInstant","intensity":0.8,"cropPreset":"square","crop":{"x":0,"y":0,"width":1,"height":1},"quarterTurns":0,"straighten":0,"frameID":"none","note":""}"#
        let recipe = try JSONDecoder().decode(EditRecipe.self, from: Data(legacy.utf8))
        #expect(recipe.topStockID == nil)
        #expect(recipe.topStock == nil)
        #expect(recipe.topIntensity == EditRecipe.defaultTopIntensity)
        #expect(recipe.stocks.map(\.id) == ["fadedInstant"])
    }

    @Test func topFilmRoundTripsAndIsListedAfterTheBase() throws {
        let recipe = EditRecipe(stockID: "everyday", topStockID: "warmArchive", topIntensity: 0.4)
        let decoded = try JSONDecoder().decode(EditRecipe.self, from: JSONEncoder().encode(recipe))
        #expect(decoded == recipe)
        #expect(decoded.stocks.map(\.id) == ["everyday", "warmArchive"])
        #expect(decoded.topIntensity == 0.4)
    }

    @Test func unknownTopFilmsAreDroppedAndStrengthIsClamped() {
        let recipe = EditRecipe(stockID: "everyday", topStockID: "notAFilm", topIntensity: 3)
        #expect(recipe.topStockID == nil)
        #expect(recipe.topIntensity == 1)
    }

    @Test func aTopFilmChangesTheRenderedPhoto() throws {
        let data = try #require(FilmScene.goldenHour.image(size: 160).jpegData(compressionQuality: 0.95))
        let base = EditRecipe(stockID: "everyday")
        var layered = base
        layered.topStockID = "silver"
        layered.topIntensity = 1
        let plain = try #require(TumblePhotoFilter.renderEditedPreview(from: data, recipe: base, capturedAt: .now, maxDimension: 160))
        let stacked = try #require(TumblePhotoFilter.renderEditedPreview(from: data, recipe: layered, capturedAt: .now, maxDimension: 160))
        #expect(plain.size == stacked.size)
        #expect(saturation(of: stacked) < saturation(of: plain), "A monochrome film on top should drain the colour")

        var off = layered
        off.topIntensity = 0
        let unchanged = try #require(TumblePhotoFilter.renderEditedPreview(from: data, recipe: off, capturedAt: .now, maxDimension: 160))
        #expect(abs(saturation(of: unchanged) - saturation(of: plain)) < 0.02)
    }

    /// Mean HSB saturation over a coarse grid of pixels.
    private func saturation(of image: UIImage) -> Double {
        guard let cg = image.cgImage else { return 0 }
        let width = 24, height = 24
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let context = CGContext(
            data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )
        context?.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
        var total = 0.0
        for i in stride(from: 0, to: pixels.count, by: 4) {
            let r = Double(pixels[i]), g = Double(pixels[i + 1]), b = Double(pixels[i + 2])
            let maxC = max(r, g, b), minC = min(r, g, b)
            total += maxC == 0 ? 0 : (maxC - minC) / maxC
        }
        return total / Double(width * height)
    }
}
