import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config/constants.dart';
import 'core/api/api_client.dart';
import 'core/storage/storage_service.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'router/app_router.dart';
import 'shared/widgets/app_error_view.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // SharedPreferences must be initialized before StorageService uses it
  await SharedPreferences.getInstance();

  final storage = await StorageService.init();
  final apiClient = ApiClient.init(storage);

  runApp(
    ProviderScope(
      overrides: [
        storageServiceProvider.overrideWithValue(storage),
        apiClientProvider.overrideWithValue(apiClient),
      ],
      child: const AppErrorBoundary(child: TradeLinkApp()),
    ),
  );
}

class TradeLinkApp extends ConsumerStatefulWidget {
  const TradeLinkApp({super.key});

  @override
  ConsumerState<TradeLinkApp> createState() => _TradeLinkAppState();
}

class _TradeLinkAppState extends ConsumerState<TradeLinkApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Restore cached session on launch
      ref.read(authNotifierProvider.notifier).checkSession();

      // Wire 401 → force logout
      ref.read(apiClientProvider).setUnauthorizedCallback(() {
        ref.read(authNotifierProvider.notifier).logout();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final themeMode = _resolveThemeMode(
      ref.read(storageServiceProvider).getThemeMode(),
    );

    return MaterialApp.router(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }

  ThemeMode _resolveThemeMode(String stored) {
    switch (stored) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }
}
