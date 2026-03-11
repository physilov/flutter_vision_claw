import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_meta_wearables_dat/flutter_meta_wearables_dat.dart';
import 'package:flutter_vision_claw/providers/device_provider.dart';

class StreamSessionProvider extends ChangeNotifier {
  final DeviceProvider deviceProvider;

  StreamSubscription<bool>? _activeDeviceSubscription;
  bool _hasActiveDevice = false;
  bool _isStreaming = false;
  double _fps = 30;
  bool _highQuality = true;
  int? _textureId;

  StreamSessionProvider(this.deviceProvider) {
    _initActiveDeviceMonitoring();
  }

  bool get hasActiveDevice => _hasActiveDevice;
  bool get isStreaming => _isStreaming;
  double get fps => _fps;
  bool get highQuality => _highQuality;
  StreamQuality get streamQuality =>
      _highQuality ? StreamQuality.high : StreamQuality.medium;
  int? get textureId => _textureId;

  void _initActiveDeviceMonitoring() {
    _activeDeviceSubscription = MetaWearablesDat.activeDeviceStream().listen(
      (hasDevice) {
        _hasActiveDevice = hasDevice;
        notifyListeners();
      },
      onError: (dynamic error) {
        debugPrint('[VisionClaw] Active device stream error: $error');
        _hasActiveDevice = false;
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    _activeDeviceSubscription?.cancel();
    super.dispose();
  }

  void setFps(double fps) {
    HapticFeedback.lightImpact();
    if (_fps != fps) {
      _fps = fps;
      notifyListeners();
    }
  }

  void setHighQuality(bool value) {
    HapticFeedback.lightImpact();
    if (_highQuality != value) {
      _highQuality = value;
      notifyListeners();
    }
  }

  Future<void> startStreamSession({
    double fps = 30.0,
    StreamQuality streamQuality = StreamQuality.high,
  }) async {
    try {
      _textureId = await MetaWearablesDat.startStreamSession(
        null,
        fps: fps,
        streamQuality: streamQuality,
      );
      _fps = fps;
      _highQuality = streamQuality == StreamQuality.high;
      _isStreaming = true;
      notifyListeners();
    } catch (e) {
      debugPrint('[VisionClaw] Start stream error: $e');
      _isStreaming = false;
      notifyListeners();
    }
  }

  Future<void> stopStreamSession() async {
    unawaited(HapticFeedback.mediumImpact());
    try {
      await MetaWearablesDat.stopStreamSession(null);
      _textureId = null;
      _isStreaming = false;
      notifyListeners();
    } catch (e) {
      debugPrint('[VisionClaw] Stop stream error: $e');
    }
  }

  Future<CapturedPhoto?> capturePhoto() async {
    try {
      return await MetaWearablesDat.capturePhoto(null);
    } catch (e) {
      debugPrint('[VisionClaw] Capture photo error: $e');
      return null;
    }
  }
}
