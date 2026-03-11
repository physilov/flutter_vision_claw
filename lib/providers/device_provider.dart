import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_meta_wearables_dat/flutter_meta_wearables_dat.dart';

class DeviceProvider extends ChangeNotifier {
  bool? _hasCameraPermissionGranted;
  RegistrationState? _registrationState;
  RegistrationState? _previousRegistrationState;
  StreamSubscription<RegistrationState>? _registrationStateSubscription;

  bool? get hasCameraPermissionGranted => _hasCameraPermissionGranted;
  RegistrationState? get registrationState => _registrationState;
  bool get isRegistered => _registrationState == RegistrationState.registered;

  DeviceProvider() {
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await MetaWearablesDat.requestAndroidPermissions();
      await refreshRegistrationState(notify: false);
      notifyListeners();

      _registrationStateSubscription =
          MetaWearablesDat.registrationStateStream().listen(
        (state) {
          _previousRegistrationState = _registrationState;
          _registrationState = state;

          if (state == RegistrationState.registered &&
              _previousRegistrationState != RegistrationState.registered) {
            MetaWearablesDat.restartActiveDeviceMonitoring();
          }

          notifyListeners();
        },
        onError: (dynamic error) {
          debugPrint('[VisionClaw] Registration state stream error: $error');
        },
      );
    } catch (e) {
      debugPrint('[VisionClaw] Initialization error: $e');
      _registrationState = RegistrationState.unavailable;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _registrationStateSubscription?.cancel();
    super.dispose();
  }

  String? lastError;
  String? lastDebug;
  VoidCallback? onRegistrationStarted;

  Future<void> startRegistration() async {
    unawaited(HapticFeedback.mediumImpact());
    lastError = null;
    lastDebug = null;
    try {
      final result = await MetaWearablesDat.startRegistration();
      final stateAfter = await MetaWearablesDat.getRegistrationState();
      lastDebug = 'returned: $result | state after: $stateAfter';
      debugPrint('[VisionClaw] $lastDebug');
      onRegistrationStarted?.call();
      notifyListeners();
    } on PlatformException catch (e) {
      if (e.code == 'REGISTRATION_ERROR' && e.details is int) {
        final code = e.details as int;
        if (code == 0) {
          _registrationState = RegistrationState.registered;
          notifyListeners();
          return;
        }
      }
      lastError = '${e.code}: ${e.message} (details: ${e.details})';
      debugPrint('[VisionClaw] Registration error: $lastError');
      notifyListeners();
    } catch (e) {
      lastError = e.toString();
      debugPrint('[VisionClaw] Start registration error: $lastError');
      notifyListeners();
    }
  }

  Future<void> disconnect() async {
    unawaited(HapticFeedback.lightImpact());
    try {
      await MetaWearablesDat.disconnect();
    } catch (e) {
      debugPrint('[VisionClaw] Disconnect error: $e');
      notifyListeners();
    }
  }

  Future<void> handleUrl(String url) async {
    try {
      await MetaWearablesDat.handleUrl(url);
    } on PlatformException catch (e) {
      debugPrint('[VisionClaw] Handle URL error: ${e.message}');
    } catch (e) {
      debugPrint('[VisionClaw] Handle URL error: $e');
    } finally {
      await refreshRegistrationState();
      await MetaWearablesDat.restartActiveDeviceMonitoring();
      await refreshCameraPermissionStatus();
    }
  }

  Future<void> refreshRegistrationState({bool notify = true}) async {
    try {
      _previousRegistrationState = _registrationState;
      _registrationState = await MetaWearablesDat.getRegistrationState();
    } catch (e) {
      debugPrint('[VisionClaw] Refresh registration state error: $e');
      _registrationState = RegistrationState.unavailable;
    } finally {
      if (notify) notifyListeners();
    }
  }

  Future<void> refreshCameraPermissionStatus({bool notify = true}) async {
    if (!isRegistered) {
      _hasCameraPermissionGranted = null;
      if (notify) notifyListeners();
      return;
    }
    try {
      _hasCameraPermissionGranted =
          await MetaWearablesDat.getCameraPermissionStatus();
    } on CameraPermissionException catch (e) {
      debugPrint('[VisionClaw] Camera permission status error: $e');
      _hasCameraPermissionGranted = false;
    } catch (e) {
      debugPrint('[VisionClaw] Camera permission check error: $e');
      _hasCameraPermissionGranted = false;
    } finally {
      if (notify) notifyListeners();
    }
  }

  Future<bool> requestCameraPermission() async {
    try {
      final granted = await MetaWearablesDat.requestCameraPermission();
      _hasCameraPermissionGranted = granted;
      return granted;
    } on CameraPermissionException catch (e) {
      debugPrint('[VisionClaw] Camera permission error: $e');
      _hasCameraPermissionGranted = false;
      return false;
    } catch (e) {
      debugPrint('[VisionClaw] Camera permission request error: $e');
      _hasCameraPermissionGranted = false;
      return false;
    } finally {
      notifyListeners();
    }
  }

  Future<bool> ensureCameraPermission() async {
    await refreshCameraPermissionStatus();
    if (_hasCameraPermissionGranted ?? false) return true;
    return requestCameraPermission();
  }
}
