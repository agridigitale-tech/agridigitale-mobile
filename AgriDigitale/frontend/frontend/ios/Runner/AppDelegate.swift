import CoreLocation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let position = LecteurPosition()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let messager = registrar(forPlugin: "AgriPosition")?.messenger() {
      FlutterMethodChannel(name: "agridigitale/position", binaryMessenger: messager)
        .setMethodCallHandler { [position] appel, resultat in
          guard appel.method == "obtenir" else { return resultat(FlutterMethodNotImplemented) }
          position.obtenir(resultat)
        }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

/// Position approximative pour la météo, à la demande, app ouverte.
private class LecteurPosition: NSObject, CLLocationManagerDelegate {
  private let gestionnaire = CLLocationManager()
  private var demande: FlutterResult?

  func obtenir(_ resultat: @escaping FlutterResult) {
    guard demande == nil else {
      return resultat(FlutterError(code: "occupe", message: nil, details: nil))
    }
    demande = resultat
    gestionnaire.delegate = self
    gestionnaire.desiredAccuracy = kCLLocationAccuracyThreeKilometers
    suivre(CLLocationManager.authorizationStatus())
  }

  private func suivre(_ statut: CLAuthorizationStatus) {
    guard demande != nil else { return }
    switch statut {
    case .notDetermined: gestionnaire.requestWhenInUseAuthorization()
    case .authorizedWhenInUse, .authorizedAlways: gestionnaire.requestLocation()
    default: repondre(nil)
    }
  }

  private func repondre(_ position: CLLocation?) {
    guard let resultat = demande else { return }
    demande = nil
    if let c = position?.coordinate {
      resultat([c.latitude, c.longitude])
    } else {
      resultat(FlutterError(code: "indisponible", message: nil, details: nil))
    }
  }

  func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
    // iOS envoie aussi le statut initial : on attend la vraie réponse de l'utilisateur.
    if status != .notDetermined { suivre(status) }
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    repondre(locations.last)
  }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    repondre(nil)
  }
}
