import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:property_operation_executive_app/screens/splash_screen.dart';
import 'package:provider/provider.dart';
import 'core/app_theme.dart';
import 'core/dio_client.dart';
import 'providers/auth_provider.dart';
import 'screens/main_shell.dart';
import 'services/building_service.dart';
import 'services/global_service.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'services/request_service.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await StorageService.create();
  final client = DioClient(storage);
  final auth = AuthProvider(AuthService(client), storage);

  // Expired or invalid token: sign out and return to login.
  client.onUnauthorized = () async {
    await auth.logout();
    navigatorKey.currentState?.popUntil((r) => r.isFirst);
  };

  runApp(MultiProvider(providers: [
    ChangeNotifierProvider.value(value: auth),
    Provider.value(value: client),
    Provider.value(value: BuildingService(client)),
    Provider.value(value: RequestService(client)),
    Provider.value(value: BrokerNotificationService(client)),
    Provider.value(value: GlobalService(client)),
  ], child: const MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MALAZ 360',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: AppTheme.light,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: GestureDetector(
            // iOS number pad has no Done key, so tap outside to close it.
            onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
            child: child,
          ),
        ),
      ),
      // home: Selector<AuthProvider, bool>(
      //   selector: (_, a) => a.isLoggedIn,
      //   builder: (_, loggedIn, _) =>
      //       loggedIn ? const MainShell() : const LoginScreen(),
      // ),
      home: SplashScreen(
  child: Selector<AuthProvider, bool>(
    selector: (_, a) => a.isLoggedIn,
    builder: (_, loggedIn, _) =>
        loggedIn ? const MainShell() : const LoginScreen(),
  ),
),
    );
  }
}