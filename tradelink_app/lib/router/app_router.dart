import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../config/constants.dart';
import '../features/auth/presentation/providers/auth_provider.dart';
import '../features/auth/presentation/screens/branch_selection_screen.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../features/pos/domain/models/save_bill_request.dart';
import '../features/pos/presentation/screens/barcode_scanner_screen.dart';
import '../features/pos/presentation/screens/bill_preview_screen.dart';
import '../features/pos/presentation/screens/pos_screen.dart';
import '../features/reports/presentation/screens/branch_inventory_screen.dart';
import '../features/reports/presentation/screens/cash_collection_screen.dart';
import '../features/reports/presentation/screens/reports_menu_screen.dart';
import '../features/reports/presentation/screens/sales_report_screen.dart';
import '../features/reports/presentation/screens/stock_report_screen.dart';
import '../features/expiry_scanner/presentation/screens/expiry_scanner_screen.dart';
import '../features/physical_stock/presentation/screens/physical_stock_screen.dart';
import '../features/settings/presentation/screens/printer_settings_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import '../features/splash/presentation/screens/splash_screen.dart';
import '../shared/widgets/permission_guard.dart';

// ─── Route paths ─────────────────────────────────────────────────────────────

class AppRoutes {
  const AppRoutes._();

  static const splash = '/';
  static const login = '/login';
  static const branchSelect = '/branch-select';
  static const dashboard = '/dashboard';
  static const pos = '/pos';
  static const barcodeScanner = '/pos/scan';
  static const billPreview = '/pos/bill-preview';
  static const reportsMenu = '/reports';
  static const salesReport = '/reports/sales';
  static const stockReport = '/reports/stock';
  static const cashCollection = '/reports/cash-collection';
  static const branchInventory = '/reports/branch-inventory';
  static const physicalStock = '/physical-stock';
  static const expiryScanner = '/expiry-scanner';
  static const settings = '/settings';
  static const printerSettings = '/settings/printer';
}

// ─── Router notifier (bridges Riverpod → GoRouter refresh) ───────────────────

class _RouterNotifier extends ChangeNotifier {
  _RouterNotifier(this._ref) {
    _ref.listen<AuthState>(authNotifierProvider, (_, __) => notifyListeners());
  }

  final Ref _ref;

  String? redirect(BuildContext context, GoRouterState state) {
    final auth = _ref.read(authNotifierProvider);
    final loc = state.matchedLocation;

    // While checking session — stay on splash
    if (auth.isInitial || auth.isLoading) {
      return loc == AppRoutes.splash ? null : AppRoutes.splash;
    }

    // Not authenticated → must log in
    if (!auth.isAuthenticated) {
      return loc == AppRoutes.login ? null : AppRoutes.login;
    }

    // Authenticated but must choose a branch first
    if (auth.needsBranchSelection) {
      return loc == AppRoutes.branchSelect ? null : AppRoutes.branchSelect;
    }

    // Fully authenticated — bounce away from auth-only screens
    if (loc == AppRoutes.login ||
        loc == AppRoutes.splash ||
        loc == AppRoutes.branchSelect) {
      return AppRoutes.dashboard;
    }

    // Route-level permission guard — redirect to dashboard if unauthorized
    final checker = _ref.read(permissionCheckerProvider);
    final requiredPermissions = _routePermissions[loc];
    if (requiredPermissions != null && !checker.hasAny(requiredPermissions)) {
      return AppRoutes.dashboard;
    }

    return null;
  }

  /// Maps protected routes to their required permission.
  static const _routePermissions = <String, List<String>>{
    AppRoutes.reportsMenu: [Permissions.purchaseReport, Permissions.salesReport, Permissions.stockReport],
    AppRoutes.pos: [Permissions.posBilling],
    AppRoutes.salesReport: [Permissions.salesReport, Permissions.purchaseReport],
    AppRoutes.stockReport: [Permissions.stockReport, Permissions.purchaseReport],
    AppRoutes.cashCollection: [Permissions.salesReport, Permissions.purchaseReport],
    AppRoutes.branchInventory: [Permissions.stockReport, Permissions.purchaseReport],
    AppRoutes.physicalStock: [Permissions.physicalStock, Permissions.admin],
  };
}

// ─── Router provider ──────────────────────────────────────────────────────────

final routerNotifierProvider =
    ChangeNotifierProvider<_RouterNotifier>((ref) => _RouterNotifier(ref));

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = ref.watch(routerNotifierProvider);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: notifier,
    redirect: notifier.redirect,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.branchSelect,
        name: 'branch-select',
        builder: (_, __) => const BranchSelectionScreen(),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        name: 'dashboard',
        builder: (_, __) => const DashboardScreen(),
      ),
      // Placeholders — fully implemented in later phases
      GoRoute(
        path: AppRoutes.pos,
        name: 'pos',
        builder: (_, __) => const PosScreen(),
      ),
      GoRoute(
        path: AppRoutes.barcodeScanner,
        name: 'barcode-scanner',
        builder: (_, __) => const BarcodeScannerScreen(),
      ),
      GoRoute(
        path: AppRoutes.billPreview,
        name: 'bill-preview',
        builder: (context, state) {
          final bill = state.extra as SavedBillResult;
          return BillPreviewScreen(bill: bill);
        },
      ),
      GoRoute(
        path: AppRoutes.reportsMenu,
        name: 'reports',
        builder: (_, __) => const ReportsMenuScreen(),
      ),
      GoRoute(
        path: AppRoutes.salesReport,
        name: 'sales-report',
        builder: (_, __) => const SalesReportScreen(),
      ),
      GoRoute(
        path: AppRoutes.stockReport,
        name: 'stock-report',
        builder: (_, __) => const StockReportScreen(),
      ),
      GoRoute(
        path: AppRoutes.cashCollection,
        name: 'cash-collection',
        builder: (_, __) => const CashCollectionScreen(),
      ),
      GoRoute(
        path: AppRoutes.branchInventory,
        name: 'branch-inventory',
        builder: (_, __) => const BranchInventoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.physicalStock,
        name: 'physical-stock',
        builder: (_, __) => const PhysicalStockScreen(),
      ),
      GoRoute(
        path: AppRoutes.expiryScanner,
        name: 'expiry-scanner',
        builder: (_, __) => const ExpiryScannerScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        name: 'settings',
        builder: (_, __) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.printerSettings,
        name: 'printer-settings',
        builder: (_, __) => const PrinterSettingsScreen(),
      ),
    ],
    errorBuilder: (_, state) => Scaffold(
      body: Center(child: Text('Page not found: ${state.error}')),
    ),
  );
});
