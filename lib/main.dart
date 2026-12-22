import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/home_screen.dart';
import 'services/ad_service.dart';
import 'services/localization_service.dart';
import 'services/purchase_service.dart';
import 'services/settings_service.dart';
import 'services/telemetry_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Global hata yakalama (Flutter UI & Framework hataları)
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    TelemetryService.sendError(
      event: 'flutter_uncaught_error',
      message: details.exceptionAsString(),
      stackTrace: details.stack,
      metadata: {
        'library': details.library,
        if (details.context != null) 'context': details.context.toString(),
      },
    );
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    TelemetryService.sendError(
      event: 'platform_uncaught_error',
      message: error.toString(),
      stackTrace: stack,
    );
    return true;
  };

  await SettingsService.init();
  await PurchaseService.init();
  await AdService.init();
  await Supabase.initialize(
    url: 'https://brgwnlbgasameiuuoxte.supabase.co',
    publishableKey: 'sb_publishable_dYkNlqj0PL3jZsq2Kt0Yyg_pi1gyIdl',
  );
  await TelemetryService.init();
  await Localization.init();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const OkeyDefteriApp());
}

class OkeyDefteriApp extends StatefulWidget {
  const OkeyDefteriApp({super.key});

  static void restartApp(BuildContext context) {
    context.findAncestorStateOfType<_OkeyDefteriAppState>()?.restartApp();
  }

  @override
  State<OkeyDefteriApp> createState() => _OkeyDefteriAppState();
}

class _OkeyDefteriAppState extends State<OkeyDefteriApp> {
  Key key = UniqueKey();

  void restartApp() {
    setState(() {
      key = UniqueKey();
    });
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: key,
      child: ValueListenableBuilder<AppThemePreferences>(
        valueListenable: SettingsService.themeNotifier,
        builder: (context, themePrefs, _) {
          return DynamicColorBuilder(
            builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
              final lightScheme = AppTheme.buildColorScheme(
                brightness: Brightness.light,
                useDynamicColor: themePrefs.useDynamicColor,
                seedPalette: themePrefs.seedPalette,
                dynamicScheme: lightDynamic,
              );
              final darkScheme = AppTheme.buildColorScheme(
                brightness: Brightness.dark,
                useDynamicColor: themePrefs.useDynamicColor,
                seedPalette: themePrefs.seedPalette,
                dynamicScheme: darkDynamic,
              );

              return MaterialApp(
                title: Localization.t('app.name'),
                debugShowCheckedModeBanner: false,
                themeMode: themePrefs.themeMode,
                theme: AppTheme.buildTheme(lightScheme),
                darkTheme: AppTheme.buildTheme(darkScheme),
                builder: (context, child) {
                  final theme = Theme.of(context);
                  final isDark = theme.brightness == Brightness.dark;
                  return AnnotatedRegion<SystemUiOverlayStyle>(
                    value: SystemUiOverlayStyle(
                      statusBarColor: Colors.transparent,
                      statusBarIconBrightness:
                          isDark ? Brightness.light : Brightness.dark,
                      statusBarBrightness:
                          isDark ? Brightness.dark : Brightness.light,
                      systemNavigationBarColor: Colors.transparent,
                      systemNavigationBarIconBrightness:
                          isDark ? Brightness.light : Brightness.dark,
                    ),
                    child: child ?? const SizedBox.shrink(),
                  );
                },
                home: const HomeScreen(),
              );
            },
          );
        },
      ),
    );
  }
}
