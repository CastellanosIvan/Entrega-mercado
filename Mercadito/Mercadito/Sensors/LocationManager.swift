import CoreLocation
import Observation

/// SENSOR 3: GPS (CoreLocation).
/// Obtiene la ubicación, la convierte en dirección (geocodificación inversa)
/// y calcula el costo de envío según la distancia al almacén.
@Observable
final class LocationManager: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()

    /// Almacén ficticio en Tuxtla Gutiérrez, Chiapas.
    static let warehouse = CLLocation(latitude: 16.7531, longitude: -93.1156)

    var address: String = ""
    var distanceKm: Double?
    var status: CLAuthorizationStatus = .notDetermined

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func request() {
        manager.requestWhenInUseAuthorization()
        manager.requestLocation()
    }

    /// $49 base + $4 por km, envío gratis a menos de 3 km.
    var shippingMXN: Double {
        guard let d = distanceKm else { return 99 }
        return d < 3 ? 0 : 49 + d * 4
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        status = manager.authorizationStatus
        if status == .authorizedWhenInUse || status == .authorizedAlways { manager.requestLocation() }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        distanceKm = loc.distance(from: Self.warehouse) / 1000
        Task { @MainActor in
            if let p = try? await CLGeocoder().reverseGeocodeLocation(loc).first {
                address = [p.thoroughfare, p.subThoroughfare, p.locality, p.administrativeArea]
                    .compactMap { $0 }.joined(separator: ", ")
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        address = "No se pudo obtener la ubicación"
    }
}
