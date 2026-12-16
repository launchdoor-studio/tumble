import CoreLocation
import Foundation
import TumbleKit

/// Turns the photo's own GPS coordinate into a short place name for the
/// postmark. Runs only when someone taps "Use photo location". It sends the
/// coordinate, never the photo, to Apple's geocoder, and needs no location
/// permission because it never asks where the device is.
enum PostmarkPlaceLookup {
    enum Outcome: Equatable {
        case found(String)
        case noLocation
        case failed
    }

    /// Whether the source has a location to look up, without any network call.
    static func hasLocation(in source: Data) -> Bool {
        PhotoLocation.coordinate(in: source) != nil
    }

    static func place(for source: Data) async -> Outcome {
        guard let coordinate = PhotoLocation.coordinate(in: source) else { return .noLocation }
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        do {
            let placemarks = try await CLGeocoder().reverseGeocodeLocation(location)
            guard let placemark = placemarks.first, let name = shortName(for: placemark) else {
                return .failed
            }
            return .found(PostcardPlace.clamp(name))
        } catch {
            return .failed
        }
    }

    /// The most postcard-like name: the town, else the wider area, else the country.
    private static func shortName(for placemark: CLPlacemark) -> String? {
        [placemark.locality, placemark.subAdministrativeArea, placemark.administrativeArea, placemark.country]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }
}
