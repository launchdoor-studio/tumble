import CoreLocation
import Foundation
import ImageIO

/// Reads where a photo was taken from its own metadata. Nothing here touches
/// the network or asks for location permission: it only parses the GPS block
/// that the camera wrote into the file. Exported images never carry it.
public enum PhotoLocation {
    public static func coordinate(in data: Data) -> CLLocationCoordinate2D? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let gps = properties[kCGImagePropertyGPSDictionary] as? [CFString: Any] else {
            return nil
        }
        return coordinate(fromGPS: gps)
    }

    static func coordinate(fromGPS gps: [CFString: Any]) -> CLLocationCoordinate2D? {
        guard let latitude = number(gps[kCGImagePropertyGPSLatitude]),
              let longitude = number(gps[kCGImagePropertyGPSLongitude]) else {
            return nil
        }
        let latitudeRef = (gps[kCGImagePropertyGPSLatitudeRef] as? String)?.uppercased() ?? "N"
        let longitudeRef = (gps[kCGImagePropertyGPSLongitudeRef] as? String)?.uppercased() ?? "E"
        let coordinate = CLLocationCoordinate2D(
            latitude: latitudeRef == "S" ? -abs(latitude) : abs(latitude),
            longitude: longitudeRef == "W" ? -abs(longitude) : abs(longitude)
        )
        guard CLLocationCoordinate2DIsValid(coordinate),
              !(coordinate.latitude == 0 && coordinate.longitude == 0) else {
            return nil
        }
        return coordinate
    }

    private static func number(_ value: Any?) -> Double? {
        switch value {
        case let double as Double: double
        case let number as NSNumber: number.doubleValue
        case let string as String: Double(string)
        default: nil
        }
    }
}
