import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:local_review/features/map/domain/geo.dart';

enum LocationProblem {
  denied,

  /// Only the system settings can grant the permission now.
  deniedForever,

  /// Location is switched off for the whole device.
  turnedOff,
  notFound,
}

typedef LocationResult = ({GeoPoint? position, LocationProblem? problem});

abstract interface class LocationService {
  /// Asks for permission when needed, then reads the position once.
  Future<LocationResult> locate();

  /// Opens the settings that solve [problem].
  Future<void> openSettings(LocationProblem problem);
}

class DeviceLocationService implements LocationService {
  static LocationResult _failed(LocationProblem problem) =>
      (position: null, problem: problem);

  @override
  Future<LocationResult> locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return _failed(LocationProblem.turnedOff);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return _failed(LocationProblem.deniedForever);
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return _failed(LocationProblem.denied);
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          timeLimit: Duration(seconds: 15),
        ),
      );
      return (
        position: (latitude: position.latitude, longitude: position.longitude),
        problem: null,
      );
    } on LocationServiceDisabledException {
      return _failed(LocationProblem.turnedOff);
    } on PermissionDeniedException {
      return _failed(LocationProblem.denied);
    } on TimeoutException {
      return _failed(LocationProblem.notFound);
    } on PositionUpdateException {
      return _failed(LocationProblem.notFound);
    } on PermissionRequestInProgressException {
      return _failed(LocationProblem.notFound);
    } on PlatformException {
      return _failed(LocationProblem.notFound);
    }
  }

  @override
  Future<void> openSettings(LocationProblem problem) async {
    if (problem == LocationProblem.turnedOff) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }
}

final locationServiceProvider = Provider<LocationService>(
  (_) => DeviceLocationService(),
);
