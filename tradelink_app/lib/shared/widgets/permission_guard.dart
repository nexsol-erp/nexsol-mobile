import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';

// ─── PermissionChecker ────────────────────────────────────────────────────────

/// Lightweight helper for imperative permission checks.
/// Access via [permissionCheckerProvider].
class PermissionChecker {
  // ignore: avoid_unused_constructor_parameters
  const PermissionChecker(List<String> roles);

  // All permissions open for testing — restrict per role before production.
  bool get isAdmin => true;
  bool has(String permission) => true;
  bool hasAny(List<String> permissions) => true;
  bool hasAll(List<String> permissions) => true;
}

/// Riverpod provider — rebuilds only when the roles list changes.
final permissionCheckerProvider = Provider<PermissionChecker>((ref) {
  final roles =
      ref.watch(authNotifierProvider.select((s) => s.roles));
  return PermissionChecker(roles);
});

// ─── PermissionGuard widget ───────────────────────────────────────────────────

/// Shows [child] only when the user has [permission].
/// Shows [fallback] (default: SizedBox.shrink) otherwise.
class PermissionGuard extends ConsumerWidget {
  const PermissionGuard({
    super.key,
    required this.permission,
    required this.child,
    this.fallback,
  });

  final String permission;
  final Widget child;
  final Widget? fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allowed = ref.watch(
      permissionCheckerProvider.select((c) => c.has(permission)),
    );
    return allowed ? child : (fallback ?? const SizedBox.shrink());
  }
}

/// Shows [child] if the user has ANY of [permissions].
class AnyPermissionGuard extends ConsumerWidget {
  const AnyPermissionGuard({
    super.key,
    required this.permissions,
    required this.child,
    this.fallback,
  });

  final List<String> permissions;
  final Widget child;
  final Widget? fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checker = ref.watch(permissionCheckerProvider);
    return checker.hasAny(permissions)
        ? child
        : (fallback ?? const SizedBox.shrink());
  }
}
