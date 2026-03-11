import 'package:flutter/material.dart';
import 'package:flutter_meta_wearables_dat/flutter_meta_wearables_dat.dart';
import 'package:flutter_vision_claw/providers/device_provider.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.white,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(Icons.visibility, size: 72, color: Color(0xFF0081FB)),
              const SizedBox(height: 12),
              Text(
                'Vision Claw',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Stream live video from your Meta AI Glasses',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 36),
              const _FeatureItem(
                icon: Icons.videocam_outlined,
                title: 'Live Video Streaming',
                description:
                    'Zero-copy video from your glasses rendered directly in Flutter.',
              ),
              const SizedBox(height: 14),
              const _FeatureItem(
                icon: Icons.camera_alt_outlined,
                title: 'Photo Capture',
                description:
                    'Take photos from your point of view and share them instantly.',
              ),
              const SizedBox(height: 14),
              const _FeatureItem(
                icon: Icons.bluetooth_outlined,
                title: 'Wireless Connection',
                description: 'Connects via Bluetooth through the Meta AI app.',
              ),
              const SizedBox(height: 40),
              Consumer<DeviceProvider>(
                builder: (context, provider, _) {
                  final state = provider.registrationState;
                  final isRegistering =
                      state == RegistrationState.registering;
                  final isUnavailable =
                      state == RegistrationState.unavailable;

                  return Column(
                    children: [
                      if (isUnavailable)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.info_outline,
                                  size: 14, color: Colors.orange[700]),
                              const SizedBox(width: 6),
                              Text(
                                'Make sure the Meta AI app is installed',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.orange[700],
                                ),
                              ),
                            ],
                          ),
                        ),
                      Text(
                        "You'll be redirected to the Meta AI app to confirm your connection.",
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.grey,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      if (provider.lastDebug != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            provider.lastDebug!,
                            style: TextStyle(fontSize: 12, color: Colors.green[700]),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      if (provider.lastError != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.red.shade200),
                            ),
                            child: Text(
                              provider.lastError!,
                              style: TextStyle(
                                  fontSize: 12, color: Colors.red.shade800),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: isRegistering
                              ? null
                              : () async {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          'Calling startRegistration... state=${provider.registrationState}'),
                                      duration: const Duration(seconds: 4),
                                    ),
                                  );
                                  await provider.startRegistration();
                                  if (!context.mounted) return;
                                  if (provider.lastError != null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        backgroundColor: Colors.red,
                                        content: Text(provider.lastError!),
                                        duration: const Duration(seconds: 8),
                                      ),
                                    );
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Switch to the Meta AI app to confirm the connection',
                                        ),
                                        duration: Duration(seconds: 6),
                                      ),
                                    );
                                  }
                                },
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF0081FB),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            isRegistering
                                ? 'Connecting...'
                                : 'Connect My Glasses',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // iOS 26 diagnostic button
                      TextButton(
                        onPressed: () async {
                          final uri = Uri.parse('fb-viewapp://');
                          final canOpen = await canLaunchUrl(uri);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              duration: const Duration(seconds: 6),
                              content: Text(
                                canOpen
                                    ? 'canLaunchUrl=true — trying to open Meta AI...'
                                    : 'canLaunchUrl=FALSE — iOS cannot see Meta AI app',
                              ),
                              backgroundColor:
                                  canOpen ? Colors.green[700] : Colors.red,
                            ),
                          );
                          if (canOpen) {
                            final launched = await launchUrl(uri);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  duration: const Duration(seconds: 6),
                                  content: Text(
                                      'launchUrl(fb-viewapp://) = $launched'),
                                  backgroundColor:
                                      launched ? Colors.green[700] : Colors.red,
                                ),
                              );
                            }
                          }
                        },
                        child: const Text(
                          'Debug: Test Meta AI URL scheme',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureItem extends StatelessWidget {
  const _FeatureItem({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF0081FB).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 28, color: const Color(0xFF0081FB)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
