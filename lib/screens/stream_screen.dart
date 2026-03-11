import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_vision_claw/providers/device_provider.dart';
import 'package:flutter_vision_claw/providers/stream_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

class StreamScreen extends StatelessWidget {
  const StreamScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<DeviceProvider, StreamSessionProvider>(
      builder: (context, deviceProvider, streamProvider, _) {
        return Stack(
          children: [
            // Full-screen video or placeholder
            Positioned.fill(
              child: streamProvider.isStreaming
                  ? _TextureView(textureId: streamProvider.textureId!)
                  : const _Placeholder(),
            ),
            // Bottom controls overlay
            Positioned(
              bottom: 24,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // "Waiting for device" indicator
                      AnimatedOpacity(
                        opacity: streamProvider.hasActiveDevice ? 0 : 1,
                        duration: const Duration(milliseconds: 300),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.hourglass_empty,
                                size: 14,
                                color: Colors.white.withValues(alpha:0.7),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Waiting for an active device',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white.withValues(alpha:0.7),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Settings row (only when not streaming)
                      if (!streamProvider.isStreaming)
                        _SettingsRow(
                          fps: streamProvider.fps,
                          highQuality: streamProvider.highQuality,
                          onFpsChanged: streamProvider.setFps,
                          onQualityChanged: streamProvider.setHighQuality,
                        ),
                      // Start button
                      if (!streamProvider.isStreaming)
                        _ActionButton(
                          label: 'Start Streaming',
                          color: const Color(0xFF0081FB),
                          enabled: streamProvider.hasActiveDevice,
                          onPressed: () async {
                            unawaited(HapticFeedback.mediumImpact());
                            if (!streamProvider.hasActiveDevice) return;
                            final granted =
                                await deviceProvider.ensureCameraPermission();
                            if (!granted || !context.mounted) return;
                            await streamProvider.startStreamSession(
                              fps: streamProvider.fps,
                              streamQuality: streamProvider.streamQuality,
                            );
                          },
                        ),
                      // Stop + capture buttons
                      if (streamProvider.isStreaming)
                        Row(
                          children: [
                            Expanded(
                              child: _ActionButton(
                                label: 'Stop Streaming',
                                color: Colors.red,
                                onPressed: streamProvider.stopStreamSession,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _IconActionButton(
                              icon: Icons.camera_alt,
                              color: const Color(0xFF0081FB),
                              onPressed: () async {
                                unawaited(HapticFeedback.mediumImpact());
                                final photo =
                                    await streamProvider.capturePhoto();
                                if (photo == null || !context.mounted) return;
                                final box = context.findRenderObject()
                                    as RenderBox?;
                                final origin = box == null
                                    ? null
                                    : box.localToGlobal(Offset.zero) &
                                        box.size;
                                await SharePlus.instance.share(
                                  ShareParams(
                                    files: [
                                      XFile.fromData(
                                        photo.bytes,
                                        mimeType: photo.mimeType,
                                      ),
                                    ],
                                    fileNameOverrides: [
                                      'glasses_photo.${photo.fileExtension}',
                                    ],
                                    sharePositionOrigin: origin,
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.visibility, size: 80, color: Colors.white54),
            SizedBox(height: 16),
            Text(
              'Stream Your Glasses Camera',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 8),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Tap Start Streaming to stream live video from your Meta AI Glasses.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.white60),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TextureView extends StatelessWidget {
  const _TextureView({required this.textureId});
  final int textureId;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: 720,
            height: 1280,
            child: Texture(textureId: textureId),
          ),
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.fps,
    required this.highQuality,
    required this.onFpsChanged,
    required this.onQualityChanged,
  });

  final double fps;
  final bool highQuality;
  final ValueChanged<double> onFpsChanged;
  final ValueChanged<bool> onQualityChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _ToggleChip(
            label: '30 FPS',
            selected: fps == 30,
            onTap: () => onFpsChanged(30),
          ),
          const SizedBox(width: 8),
          _ToggleChip(
            label: '60 FPS',
            selected: fps == 60,
            onTap: () => onFpsChanged(60),
          ),
          const SizedBox(width: 16),
          _ToggleChip(
            label: highQuality ? 'High' : 'Medium',
            selected: true,
            onTap: () => onQualityChanged(!highQuality),
          ),
        ],
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  const _ToggleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? Colors.white.withValues(alpha:0.2)
              : Colors.white.withValues(alpha:0.07),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? Colors.white.withValues(alpha:0.5)
                : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: selected ? Colors.white : Colors.white60,
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.color,
    required this.onPressed,
    this.enabled = true,
  });

  final String label;
  final Color color;
  final VoidCallback onPressed;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: enabled ? onPressed : null,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          disabledBackgroundColor: color.withValues(alpha:0.4),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _IconActionButton extends StatelessWidget {
  const _IconActionButton({
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: const Padding(
          padding: EdgeInsets.all(16),
          child: Icon(Icons.camera_alt, color: Colors.white, size: 24),
        ),
      ),
    );
  }
}
