import CoreLocation
import Foundation
import Observation

enum LocationPermissionState: Equatable, Sendable {
    case notRequested
    case locating
    case granted(Coordinates)
    case denied
    case unavailable
}

/// On-demand CoreLocation wrapper.
/// Never prompts on launch; coordinates stay strictly in memory on device.
@MainActor
@Observable
final class LocationService: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var pendingRequest = false

    private(set) var state: LocationPermissionState = .notRequested

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func requestLocation() {
        state = .locating
        pendingRequest = true

        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            pendingRequest = false
            state = .denied
        @unknown default:
            pendingRequest = false
            state = .unavailable
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            guard self.pendingRequest else { return }
            switch status {
            case .authorizedWhenInUse, .authorizedAlways:
                self.manager.requestLocation()
            case .denied, .restricted:
                self.pendingRequest = false
                self.state = .denied
            case .notDetermined:
                break
            @unknown default:
                self.pendingRequest = false
                self.state = .unavailable
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        let coords = Coordinates(
            latitude: latest.coordinate.latitude,
            longitude: latest.coordinate.longitude
        )
        Task { @MainActor in
            self.pendingRequest = false
            self.state = .granted(coords)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        let nsError = error as NSError
        let isDenied = nsError.domain == kCLErrorDomain && nsError.code == CLError.denied.rawValue
        Task { @MainActor in
            self.pendingRequest = false
            self.state = isDenied ? .denied : .unavailable
        }
    }
}
