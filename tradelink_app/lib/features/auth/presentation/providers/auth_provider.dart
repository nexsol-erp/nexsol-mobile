import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/storage/storage_service.dart';
import '../../../../shared/models/branch.dart';
import '../../data/auth_repository.dart';
import '../../domain/models/login_request.dart';
import '../../domain/models/user_profile.dart';

// ─── Providers ────────────────────────────────────────────────────────────────

final storageServiceProvider = Provider<StorageService>((ref) {
  throw UnimplementedError('Override in ProviderScope overrides');
});

final apiClientProvider = Provider<ApiClient>((ref) {
  throw UnimplementedError('Override in ProviderScope overrides');
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(storageServiceProvider),
  );
});

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(authRepositoryProvider));
});

// ─── State ────────────────────────────────────────────────────────────────────

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthState {
  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.roles = const [],
    this.branches = const [],
    this.defaultBranch,
    this.errorMessage,
  });

  final AuthStatus status;
  final UserProfile? user;
  final List<String> roles;
  final List<Branch> branches;
  final Branch? defaultBranch;
  final String? errorMessage;

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isLoading => status == AuthStatus.loading;
  bool get isInitial => status == AuthStatus.initial;

  /// True when the user is authenticated but hasn't chosen a branch yet.
  bool get needsBranchSelection =>
      isAuthenticated && branches.isNotEmpty && defaultBranch == null;

  AuthState copyWith({
    AuthStatus? status,
    UserProfile? user,
    List<String>? roles,
    List<Branch>? branches,
    Branch? defaultBranch,
    String? errorMessage,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      roles: roles ?? this.roles,
      branches: branches ?? this.branches,
      defaultBranch: defaultBranch ?? this.defaultBranch,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

// ─── Notifier ─────────────────────────────────────────────────────────────────

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._repository) : super(const AuthState());

  final AuthRepository _repository;

  /// Called at app startup to restore a cached session.
  Future<void> checkSession() async {
    state = state.copyWith(status: AuthStatus.loading);
    try {
      final isAuth = await _repository.isAuthenticated();
      if (isAuth) {
        final profile = _repository.getCachedProfile();
        final roles = _repository.getCachedRoles();
        final branches = _repository.getCachedBranches();
        final defaultBranch = _repository.getCachedDefaultBranch();
        state = AuthState(
          status: AuthStatus.authenticated,
          user: profile,
          roles: roles,
          branches: branches,
          defaultBranch: defaultBranch,
        );
      } else {
        state = const AuthState(status: AuthStatus.unauthenticated);
      }
    } catch (_) {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<void> login(String username, String password) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);
    try {
      final response = await _repository.login(
        LoginRequest(username: username, password: password),
      );
      final profile = UserProfile(
        username: username,
        tenancyId: response.tenancyId,
        roles: response.roles,
      );
      final branches = _repository.getCachedBranches();
      // Auto-select only for single-branch tenants; multi-branch users pick every login
      final defaultBranch = branches.length == 1 ? branches.first : null;
      state = AuthState(
        status: AuthStatus.authenticated,
        user: profile,
        roles: response.roles,
        branches: branches,
        defaultBranch: defaultBranch,
      );
    } on AppError catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: e.message,
      );
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: 'Login failed. Please try again.',
      );
    }
  }

  /// Persists the user's branch choice and updates state so GoRouter
  /// redirects to the dashboard.
  Future<void> setDefaultBranch(Branch branch) async {
    await _repository.saveDefaultBranch(branch);
    state = state.copyWith(defaultBranch: branch);
  }

  Future<void> logout() async {
    await _repository.logout();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  bool hasPermission(String role) => state.roles.contains(role);

  bool hasAnyPermission(List<String> roles) =>
      roles.any((r) => state.roles.contains(r));
}
