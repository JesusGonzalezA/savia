#if canImport(CoreLocation)
import CoreLocation
import Domain
import Foundation

/// Geocodificador real de Apple usando `CLGeocoder` (las coordenadas se redondean siempre a ~1 km).
public struct AppleLocationGeocoder: LocationGeocoder {
    public init() {}

    public func search(query: String) async throws -> [LocationSearchResult] {
        let cleaned = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            throw LocationSearchError.notFound
        }

        let geocoder = CLGeocoder()
        do {
            let placemarks = try await geocoder.geocodeAddressString(cleaned)
            let results: [LocationSearchResult] = placemarks.compactMap { placemark in
                guard let location = placemark.location else { return nil }
                let city = placemark.locality ?? placemark.administrativeArea ?? placemark.name ?? cleaned
                let country = placemark.country ?? ""
                let title = country.isEmpty ? city : "\(city), \(country)"
                return LocationSearchResult(
                    displayTitle: title,
                    zoneLabel: city,
                    latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude
                )
            }
            guard !results.isEmpty else {
                throw LocationSearchError.notFound
            }
            return results
        } catch let error as CLError {
            if error.code == .network {
                throw LocationSearchError.offline
            }
            throw LocationSearchError.notFound
        }
    }
}

/// Proveedor real de ubicación usando CoreLocation con permiso únicamente "mientras se usa" (@REQ-003).
/// Devuelve siempre una `ApproximateLocation` redondeada a ~1 km.
@MainActor
public final class CoreLocationProvider: NSObject, CurrentLocationProvider, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var authorizationContinuation: CheckedContinuation<CLAuthorizationStatus, Never>?
    private var locationContinuation: CheckedContinuation<CLLocation, Error>?

    public override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    public func requestApproximateLocation() async throws -> ApproximateLocation {
        var status = manager.authorizationStatus
        if status == .notDetermined {
            status = await withCheckedContinuation { continuation in
                authorizationContinuation = continuation
                manager.requestWhenInUseAuthorization()
            }
        }

        #if os(iOS)
        let allowed = status == .authorizedWhenInUse || status == .authorizedAlways
        #else
        let allowed = status == .authorized || status == .authorizedAlways
        #endif
        guard allowed else {
            throw CurrentLocationError.permissionDenied
        }

        let location = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<CLLocation, Error>) in
            locationContinuation = continuation
            manager.requestLocation()
        }

        let geocoder = CLGeocoder()
        let placemarks = try? await geocoder.reverseGeocodeLocation(location)
        let zone = placemarks?.first?.locality ?? placemarks?.first?.administrativeArea ?? "Mi zona"
        return try ApproximateLocation(
            exactLatitude: location.coordinate.latitude,
            exactLongitude: location.coordinate.longitude,
            zoneLabel: zone
        )
    }

    nonisolated public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        guard status != .notDetermined else { return }
        Task { @MainActor in
            authorizationContinuation?.resume(returning: status)
            authorizationContinuation = nil
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        Task { @MainActor in
            locationContinuation?.resume(returning: latest)
            locationContinuation = nil
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            locationContinuation?.resume(throwing: CurrentLocationError.unavailable)
            locationContinuation = nil
        }
    }
}

/// Proveedor real de brújula usando `CLLocationManager.startUpdatingHeading()` en iOS (@REQ-020).
@MainActor
public final class CoreLocationHeadingProvider: NSObject, HeadingProvider, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var headingContinuation: CheckedContinuation<Double, Error>?
    private var timeoutTask: Task<Void, Never>?

    public override init() {
        super.init()
        manager.delegate = self
    }

    public func currentHeadingDegrees() async throws -> Double {
        #if os(iOS)
        guard CLLocationManager.headingAvailable() else {
            throw HeadingError.unavailable
        }
        return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Double, Error>) in
            headingContinuation?.resume(throwing: HeadingError.timedOut)
            headingContinuation = continuation
            timeoutTask?.cancel()
            manager.startUpdatingHeading()

            timeoutTask = Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 5_000_000_000)
                guard let self, let pending = self.headingContinuation else { return }
                self.headingContinuation = nil
                self.manager.stopUpdatingHeading()
                pending.resume(throwing: HeadingError.timedOut)
            }
        }
        #else
        throw HeadingError.unavailable
        #endif
    }

    #if os(iOS)
    nonisolated public func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        guard newHeading.headingAccuracy >= 0 else { return }
        let degrees = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        Task { @MainActor in
            guard let pending = self.headingContinuation else { return }
            self.headingContinuation = nil
            self.timeoutTask?.cancel()
            self.timeoutTask = nil
            self.manager.stopUpdatingHeading()
            pending.resume(returning: degrees)
        }
    }
    #endif

    nonisolated public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            guard let pending = self.headingContinuation else { return }
            self.headingContinuation = nil
            self.timeoutTask?.cancel()
            self.timeoutTask = nil
            #if os(iOS)
            self.manager.stopUpdatingHeading()
            #endif
            pending.resume(throwing: HeadingError.unavailable)
        }
    }
}
#endif
