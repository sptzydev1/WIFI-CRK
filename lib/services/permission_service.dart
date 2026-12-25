import 'package:permission_handler/permission_handler.dart';

class PermissionSnapshot {
  final bool location;
  final bool nearbyWifi;
  final bool camera;
  final bool notifications;
  final bool anyPermanentlyDenied;

  const PermissionSnapshot({
    required this.location,
    required this.nearbyWifi,
    required this.camera,
    required this.notifications,
    required this.anyPermanentlyDenied,
  });

  bool get wifiReadReady => location || nearbyWifi;
}

class PermissionService {
  static Future<PermissionSnapshot> checkAll() async {
    final loc = await Permission.locationWhenInUse.status;
    final nearby = await Permission.nearbyWifiDevices.status;
    final cam = await Permission.camera.status;
    final notif = await Permission.notification.status;

    return PermissionSnapshot(
      location: loc.isGranted,
      nearbyWifi: nearby.isGranted,
      camera: cam.isGranted,
      notifications: notif.isGranted || notif.isLimited,
      anyPermanentlyDenied: loc.isPermanentlyDenied ||
          nearby.isPermanentlyDenied ||
          cam.isPermanentlyDenied ||
          notif.isPermanentlyDenied,
    );
  }

  static Future<PermissionSnapshot> requestAll() async {
    await [
      Permission.locationWhenInUse,
      Permission.nearbyWifiDevices,
      Permission.camera,
      Permission.notification,
    ].request();
    return checkAll();
  }

  static Future<bool> requestCamera() async {
    final status = await Permission.camera.request();
    return status.isGranted;
  }

  static Future<bool> openSettings() => openAppSettings();
}
