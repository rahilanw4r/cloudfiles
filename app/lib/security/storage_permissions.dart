import 'dart:io';

import 'package:flutter/services.dart';

/// Lightweight native Android storage & media permission helper backed by
/// `cloudfiles/permissions` in MainActivity.kt.
class StoragePermissions {
  static const MethodChannel _channel = MethodChannel('cloudfiles/permissions');

  static Future<bool> isGranted() async {
    if (!Platform.isAndroid) return true;
    try {
      final granted = await _channel.invokeMethod<bool>('checkStoragePermission');
      return granted ?? false;
    } on Object {
      return false;
    }
  }

  static Future<bool> request() async {
    if (!Platform.isAndroid) return true;
    try {
      final granted =
          await _channel.invokeMethod<bool>('requestStoragePermission');
      return granted ?? false;
    } on Object {
      return false;
    }
  }

  static Future<void> openSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('openAppSettings');
    } on Object {
      // Ignore if settings cannot be opened on this device.
    }
  }
}
