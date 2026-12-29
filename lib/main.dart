import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'controllers/masroofi_controller.dart';
import 'core/theme/app_theme.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  final controller = MasroofiController();
  await controller.load();
  runApp(MasroofiApp(controller: controller));
}

class MasroofiApp extends StatefulWidget {
  final MasroofiController controller;
  final bool showSplash;

  const MasroofiApp({
    super.key,
    required this.controller,
    this.showSplash = true,
  });

  @override
  State<MasroofiApp> createState() => _MasroofiAppState();
}

class _MasroofiAppState extends State<MasroofiApp> {
  late bool _showingSplash;

  @override
  void initState() {
    super.initState();
    _showingSplash = widget.showSplash;
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<MasroofiController>.value(
      value: widget.controller,
      child: Consumer<MasroofiController>(
        builder: (context, ctrl, _) {
          final isDark = ctrl.isDarkMode;
          SystemChrome.setSystemUIOverlayStyle(
            SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness:
                  isDark ? Brightness.light : Brightness.dark,
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarIconBrightness:
                  isDark ? Brightness.light : Brightness.dark,
            ),
          );

          final Widget homeWidget;
          if (_showingSplash) {
            homeWidget = SplashScreen(
              onFinished: () {
                if (mounted) setState(() => _showingSplash = false);
              },
            );
          } else if (!ctrl.hasCompletedOnboarding) {
            homeWidget = OnboardingScreen(
              onCompleted: () {
                if (mounted) setState(() {});
              },
            );
          } else {
            homeWidget = const MainShell();
          }

          return MaterialApp(
            title: 'مصروفي',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
            locale: const Locale('ar', 'IQ'),
            supportedLocales: const [
              Locale('ar', 'IQ'),
              Locale('ar'),
              Locale('en'),
            ],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            builder: (context, child) {
              return Directionality(
                textDirection: TextDirection.rtl,
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: homeWidget,
          );
        },
      ),
    );
  }
}
