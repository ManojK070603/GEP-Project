import 'package:flutter/material.dart';
import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import 'routes.dart';
import '../screens/splash_screen.dart';
import '../features/auth/invite_validation_gate.dart';
import 'package:app_links/app_links.dart';
import 'dart:async';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class GEPPartnerApp extends StatefulWidget {
  const GEPPartnerApp({super.key});

  @override
  State<GEPPartnerApp> createState() => _GEPPartnerAppState();
}

class _GEPPartnerAppState extends State<GEPPartnerApp> {
  StreamSubscription? _sub;
  late final AppLinks _appLinks;

  @override
  void initState() {
    super.initState();
    _appLinks = AppLinks();
    initDeepLink();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> initDeepLink() async {
    // 1. Handle initial link if app is started from closed state
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        _handleUri(initialUri);
      }
    } catch (e) {
      debugPrint("Deep link initial error: $e");
    }

    // 2. Listen for incoming links while app is in background/foreground
    _sub = _appLinks.uriLinkStream.listen((Uri uri) {
      _handleUri(uri);
    }, onError: (err) {
      debugPrint("Deep link stream error: $err");
    });
  }

  void _handleUri(Uri uri) {
    try {
      if (uri.host == 'accept-invite') {
        final token = uri.queryParameters['token'];
        final email = uri.queryParameters['email'];

        if (token != null && email != null) {
          navigatorKey.currentState?.push(
            MaterialPageRoute(
              builder: (_) => InviteValidationGate(
                token: token,
                email: email,
              ),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint("Error parsing deep link: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: '/',
      routes: {
        '/': (_) => const SplashScreen(),
        ...AppRoutes.routes,
      },
      builder: (context, child) {
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white, Color(0xFFF5F5F7), Colors.white],
              stops: [0.0, 0.5, 1.0],
            ),
          ),
          child: child,
        );
      },
    );
  }
}
