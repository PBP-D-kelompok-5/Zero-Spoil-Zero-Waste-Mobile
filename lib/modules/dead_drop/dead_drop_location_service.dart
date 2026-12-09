import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

class DeadDropCoordinates {
  const DeadDropCoordinates({
    required this.latitude,
    required this.longitude,
  });

  final double latitude;
  final double longitude;
}

class DeadDropLocationException implements Exception {
  const DeadDropLocationException(
    this.message, {
    this.canOpenSettings = false,
    this.canOpenLocationSettings = false,
  });

  final String message;
  final bool canOpenSettings;
  final bool canOpenLocationSettings;

  @override
  String toString() => message;
}

abstract class DeadDropLocationService {
  const DeadDropLocationService();

  Future<DeadDropCoordinates> getCurrentCoordinates();

  Future<bool> openAppSettings() async => false;

  Future<bool> openLocationSettings() async => false;
}

class GeolocatorDeadDropLocationService extends DeadDropLocationService {
  const GeolocatorDeadDropLocationService();

  static double _roundCoordinate(double value) =>
      double.parse(value.toStringAsFixed(6));

  @override
  Future<DeadDropCoordinates> getCurrentCoordinates() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw DeadDropLocationException(
          'Aktifkan layanan lokasi (GPS) di perangkatmu terlebih dahulu.',
          canOpenLocationSettings: !kIsWeb,
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw const DeadDropLocationException(
          'Izin lokasi ditolak. Kamu tetap bisa mencari atau mengisi koordinat secara manual.',
        );
      }
      if (permission == LocationPermission.deniedForever) {
        throw DeadDropLocationException(
          kIsWeb
              ? 'Izin lokasi diblokir di browser. Aktifkan izin lokasi untuk situs ini lalu coba lagi.'
              : 'Izin lokasi diblokir permanen. Aktifkan lewat pengaturan aplikasi.',
          canOpenSettings: !kIsWeb,
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!position.latitude.isFinite || !position.longitude.isFinite) {
        throw const DeadDropLocationException(
          'Koordinat GPS dari perangkat tidak valid.',
        );
      }

      return DeadDropCoordinates(
        latitude: _roundCoordinate(position.latitude),
        longitude: _roundCoordinate(position.longitude),
      );
    } on DeadDropLocationException {
      rethrow;
    } on TimeoutException {
      throw const DeadDropLocationException(
        'Gagal mendapatkan sinyal GPS tepat waktu. Coba lagi di area terbuka.',
      );
    } on LocationServiceDisabledException {
      throw DeadDropLocationException(
        'Aktifkan layanan lokasi (GPS) di perangkatmu terlebih dahulu.',
        canOpenLocationSettings: !kIsWeb,
      );
    } on PermissionDeniedException {
      throw const DeadDropLocationException(
        'Izin lokasi ditolak. Kamu tetap bisa mencari atau mengisi koordinat secara manual.',
      );
    } catch (_) {
      throw const DeadDropLocationException(
        'Lokasi saat ini tidak bisa diambil. Coba lagi atau isi koordinat secara manual.',
      );
    }
  }

  @override
  Future<bool> openAppSettings() async =>
      kIsWeb ? false : Geolocator.openAppSettings();

  @override
  Future<bool> openLocationSettings() async =>
      kIsWeb ? false : Geolocator.openLocationSettings();
}
