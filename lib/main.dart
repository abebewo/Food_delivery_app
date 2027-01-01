import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_config.dart';
import 'core/constants/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/user_data_scope.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/delivery_provider.dart';
import 'providers/order_provider.dart';
import 'providers/restaurant_provider.dart';
import 'providers/review_provider.dart';
import 'screens/auth/auth_gate.dart';

/// App entry point.
///
/// Startup order:
/// 1. Prepare Flutter bindings
/// 2. Try to initialize Firebase (optional until you configure a project)
/// 3. Create AuthProvider and restore any existing session
/// 4. Show AuthGate (Welcome vs Home)
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initializeFirebaseIfConfigured();
  runApp(const FoodDeliveryApp());
}

Future<void> _initializeFirebaseIfConfigured() async {
  try {
    if (DefaultFirebaseOptions.isPlaceholder) {
      AppConfig.useFirebase = false;
      debugPrint(
        'Firebase options are placeholders. Running in local demo auth mode.',
      );
      return;
    }

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    AppConfig.useFirebase = true;
    debugPrint('Firebase initialized. Cloud auth is enabled.');
  } catch (error) {
    AppConfig.useFirebase = false;
    debugPrint('Firebase init failed ($error). Using local demo auth mode.');
  }
}

class FoodDeliveryApp extends StatelessWidget {
  const FoodDeliveryApp({super.key});

  @override
  Widget build(BuildContext context) {
    // MultiProvider lets us share providers with every screen below.
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          lazy: false,
          create: (_) => AuthProvider()..initialize(),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (_) => RestaurantProvider()..loadData(),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (_) => CartProvider()..loadCart(),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (_) => OrderProvider(),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (_) => ReviewProvider(),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (_) => DeliveryProvider(),
        ),
      ],
      child: UserDataScope(
        child: MaterialApp(
          title: AppStrings.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: const AuthGate(),
        ),
      ),
    );
  }
}
