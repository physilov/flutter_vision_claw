import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_meta_wearables_dat/flutter_meta_wearables_dat.dart';
import 'package:flutter_vision_claw/providers/device_provider.dart';
import 'package:flutter_vision_claw/providers/stream_provider.dart';
import 'package:flutter_vision_claw/screens/home_screen.dart';
import 'package:flutter_vision_claw/screens/stream_screen.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(const VisionClawApp());
}

class VisionClawApp extends StatefulWidget {
  const VisionClawApp({super.key});

  @override
  State<VisionClawApp> createState() => _VisionClawAppState();
}

class _VisionClawAppState extends State<VisionClawApp> {
  final _appLinks = AppLinks();
  final _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<Uri>? _deepLinkSub;
  String? _lastHandledLink;
  late final AppLifecycleListener _lifecycleListener;
  // Direct method channel from AppDelegate (bypasses app_links)
  static const _deepLinkChannel = MethodChannel('flutter_vision_claw/deep_link');
  Timer? _registrationPollTimer;

  @override
  void initState() {
    super.initState();
    unawaited(_initDeepLinks());
    _deepLinkChannel.setMethodCallHandler(_onNativeDeepLink);
    _lifecycleListener = AppLifecycleListener(onResume: _onAppResume);
  }

  // Direct URL callback from AppDelegate — most reliable path
  Future<void> _onNativeDeepLink(MethodCall call) async {
    if (call.method == 'onDeepLink') {
      final url = call.arguments as String?;
      if (url != null) {
        debugPrint('[VisionClaw] Native deep link received: $url');
        await _handleUri(Uri.parse(url));
      }
    }
  }

  void _onAppResume() {
    final ctx = _navigatorKey.currentContext;
    if (ctx == null || !ctx.mounted) return;
    Provider.of<DeviceProvider>(ctx, listen: false).refreshRegistrationState();
  }

  void startRegistrationPolling() {
    _registrationPollTimer?.cancel();
    _registrationPollTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) async {
        final ctx = _navigatorKey.currentContext;
        if (ctx == null || !ctx.mounted) {
          _registrationPollTimer?.cancel();
          return;
        }
        final provider = Provider.of<DeviceProvider>(ctx, listen: false);
        await provider.refreshRegistrationState();
        if (provider.isRegistered) {
          _registrationPollTimer?.cancel();
        }
      },
    );
    // Stop polling after 2 minutes regardless
    Future.delayed(const Duration(minutes: 2), () {
      _registrationPollTimer?.cancel();
    });
  }

  Future<void> _initDeepLinks() async {
    try {
      final initial = await _appLinks.getInitialLink();
      if (initial != null) await _handleUri(initial);
    } catch (e) {
      debugPrint('[VisionClaw] Initial deep link error: $e');
    }
    _deepLinkSub = _appLinks.uriLinkStream.listen(
      _handleUri,
      onError: (dynamic err) =>
          debugPrint('[VisionClaw] Deep link stream error: $err'),
    );
  }

  Future<void> _handleUri(Uri uri) async {
    final uriStr = uri.toString();
    if (_lastHandledLink == uriStr) return;
    _lastHandledLink = uriStr;

    final ctx = _navigatorKey.currentContext;
    if (ctx != null && ctx.mounted) {
      await Provider.of<DeviceProvider>(ctx, listen: false).handleUrl(uriStr);
    } else {
      await MetaWearablesDat.handleUrl(uriStr);
    }
  }

  @override
  void dispose() {
    _deepLinkSub?.cancel();
    _registrationPollTimer?.cancel();
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) {
          final p = DeviceProvider();
          p.onRegistrationStarted = startRegistrationPolling;
          return p;
        }),
        ChangeNotifierProxyProvider<DeviceProvider, StreamSessionProvider>(
          create: (ctx) => StreamSessionProvider(ctx.read<DeviceProvider>()),
          update: (_, device, previous) =>
              previous ?? StreamSessionProvider(device),
        ),
      ],
      child: MaterialApp(
        title: 'Vision Claw',
        navigatorKey: _navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF0081FB),
            primary: const Color(0xFF0081FB),
          ),
          useMaterial3: true,
        ),
        home: Consumer<DeviceProvider>(
          builder: (context, deviceProvider, _) {
            return Scaffold(
              floatingActionButtonLocation:
                  FloatingActionButtonLocation.endTop,
              floatingActionButton: deviceProvider.isRegistered
                  ? Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: FloatingActionButton.small(
                        heroTag: 'disconnect',
                        backgroundColor: Colors.red.shade700,
                        tooltip: 'Disconnect glasses',
                        onPressed: deviceProvider.disconnect,
                        child:
                            const Icon(Icons.link_off, color: Colors.white),
                      ),
                    )
                  : null,
              body: deviceProvider.isRegistered
                  ? const StreamScreen()
                  : const HomeScreen(),
            );
          },
        ),
      ),
    );
  }
}
