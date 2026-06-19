import Foundation
import CoreLocation
import Observation

/// Parses a manually entered "lat, lon" string for the location fallback.
enum CoordinateParsing {
    static func parse(_ text: String) -> (latitude: Double, longitude: Double)? {
        let parts = text.split(separator: ",").map {
            $0.trimmingCharacters(in: .whitespaces)
        }
        guard parts.count == 2,
              let lat = Double(parts[0]),
              let lon = Double(parts[1]),
              (-90...90).contains(lat),
              (-180...180).contains(lon) else { return nil }
        return (lat, lon)
    }
}

/// Wraps `CLLocationManager` to fetch a one-shot fix for the Report flow.
/// Authorization can be denied/unavailable; the Report capture step offers a
/// manual coordinate entry fallback in that case.
@MainActor @Observable
final class LocationProvider: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()

    var authorizationStatus: CLAuthorizationStatus
    /// Most recent fix, if any.
    var coordinate: (latitude: Double, longitude: Double)?
    var isRequesting = false

    override init() {
        authorizationStatus = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func requestWhenInUse() {
        manager.requestWhenInUseAuthorization()
    }

    func requestLocation() {
        isRequesting = true
        manager.requestLocation()
    }

    // MARK: CLLocationManagerDelegate

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorizationStatus = status
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                self.requestLocation()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        let coord = (loc.coordinate.latitude, loc.coordinate.longitude)
        Task { @MainActor in
            self.coordinate = coord
            self.isRequesting = false
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.isRequesting = false }
    }
}
