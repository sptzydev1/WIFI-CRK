import CoreLocation
import Flutter
import Network
import NetworkExtension
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, CLLocationManagerDelegate {
    private let locationManager = CLLocationManager()
    private var pendingPermissionResult: FlutterResult?

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        GeneratedPluginRegistrant.register(with: self)
        locationManager.delegate = self

        if let controller = window?.rootViewController as? FlutterViewController {
            let channel = FlutterMethodChannel(
                name: "wifi_crk/ios_wifi",
                binaryMessenger: controller.binaryMessenger
            )

            channel.setMethodCallHandler { [weak self] call, result in
                guard let self = self else {
                    result(false)
                    return
                }

                switch call.method {
                case "requestLocationPermission":
                    self.handleLocationPermission(result: result)
                case "getCurrentSsid":
                    self.fetchCurrentSsid(result: result)
                case "checkNetworkStatus":
                    self.checkNetworkStatus(result: result)
                case "probeAddress":
                    guard let args = call.arguments as? [String: Any],
                          let host = args["host"] as? String,
                          !host.isEmpty else {
                        result(["ok": false, "detail": "Alamat kosong"])
                        return
                    }
                    let port = args["port"] as? Int ?? 80
                    self.probeAddress(host: host, port: port, result: result)
                case "connectToWifi":
                    guard let args = call.arguments as? [String: Any],
                          let ssid = args["ssid"] as? String,
                          !ssid.isEmpty else {
                        result(false)
                        return
                    }
                    let password = args["password"] as? String ?? ""
                    self.connectToWifi(ssid: ssid, password: password, result: result)
                default:
                    result(FlutterMethodNotImplemented)
                }
            }
        }

        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    private func handleLocationPermission(result: @escaping FlutterResult) {
        let status: CLAuthorizationStatus
        if #available(iOS 14.0, *) {
            status = locationManager.authorizationStatus
        } else {
            status = CLLocationManager.authorizationStatus()
        }

        switch status {
        case .authorizedWhenInUse, .authorizedAlways:
            result(true)
        case .denied, .restricted:
            result(false)
        case .notDetermined:
            pendingPermissionResult = result
            locationManager.requestWhenInUseAuthorization()
        @unknown default:
            result(false)
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        resolvePendingPermission()
    }

    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        resolvePendingPermission()
    }

    private func resolvePendingPermission() {
        guard let callback = pendingPermissionResult else { return }
        let status: CLAuthorizationStatus
        if #available(iOS 14.0, *) {
            status = locationManager.authorizationStatus
        } else {
            status = CLLocationManager.authorizationStatus()
        }
        if status != .notDetermined {
            pendingPermissionResult = nil
            callback(status == .authorizedWhenInUse || status == .authorizedAlways)
        }
    }

    private func fetchCurrentSsid(result: @escaping FlutterResult) {
        if #available(iOS 14.0, *) {
            NEHotspotNetwork.fetchCurrent { network in
                DispatchQueue.main.async {
                    result(network?.ssid)
                }
            }
        } else {
            result(nil)
        }
    }

    private func checkNetworkStatus(result: @escaping FlutterResult) {
        let monitor = NWPathMonitor()
        let queue = DispatchQueue(label: "wifi_crk.nwpath")
        var completed = false

        monitor.pathUpdateHandler = { path in
            if completed { return }
            completed = true
            monitor.cancel()
            DispatchQueue.main.async {
                result([
                    "internet": path.status == .satisfied,
                    "wifi": path.usesInterfaceType(.wifi),
                ])
            }
        }
        monitor.start(queue: queue)
    }

    private func probeAddress(host: String, port: Int, result: @escaping FlutterResult) {
        let nwPort = NWEndpoint.Port(rawValue: UInt16(clamping: port)) ?? .http
        let connection = NWConnection(host: NWEndpoint.Host(host), port: nwPort, using: .tcp)
        let queue = DispatchQueue(label: "wifi_crk.probe")
        var finished = false

        connection.stateUpdateHandler = { state in
            if finished { return }
            switch state {
            case .ready:
                finished = true
                connection.cancel()
                DispatchQueue.main.async {
                    result(["ok": true, "detail": "Terjangkau (TCP \(port))"])
                }
            case .failed(let err):
                finished = true
                connection.cancel()
                DispatchQueue.main.async {
                    result(["ok": false, "detail": err.localizedDescription])
                }
            default:
                break
            }
        }

        connection.start(queue: queue)
        queue.asyncAfter(deadline: .now() + 4.0) {
            if finished { return }
            finished = true
            connection.cancel()
            DispatchQueue.main.async {
                result(["ok": false, "detail": "Timeout (4s)"])
            }
        }
    }

    private func connectToWifi(ssid: String, password: String, result: @escaping FlutterResult) {
        let config: NEHotspotConfiguration
        if password.isEmpty {
            config = NEHotspotConfiguration(ssid: ssid)
        } else {
            config = NEHotspotConfiguration(ssid: ssid, passphrase: password, isWEP: false)
        }
        config.joinOnce = false

        NEHotspotConfigurationManager.shared.apply(config) { error in
            DispatchQueue.main.async {
                if let error = error as NSError? {
                    if error.domain == NEHotspotConfigurationErrorDomain &&
                        error.code == NEHotspotConfigurationError.alreadyAssociated.rawValue {
                        result(true)
                        return
                    }
                    result(false)
                    return
                }
                result(true)
            }
        }
    }
}
