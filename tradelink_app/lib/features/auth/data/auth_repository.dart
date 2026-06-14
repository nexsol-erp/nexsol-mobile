import 'dart:convert';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import '../../../core/storage/storage_service.dart';
import '../../../core/utils/jwt_decoder.dart';
import '../../../shared/models/branch.dart';
import '../domain/models/login_request.dart';
import '../domain/models/login_response.dart';
import '../domain/models/user_profile.dart';

class AuthRepository {
  const AuthRepository(this._api, this._storage);

  final ApiClient _api;
  final StorageService _storage;

  /// Authenticates the user and persists the session locally.
  /// Returns [LoginResponse] on success; throws [AppError] on failure.
  Future<LoginResponse> login(LoginRequest request) async {
    final response = await _api.post(
      ApiEndpoints.login,
      data: request.toJson(),
    );

    final loginResponse = LoginResponse.fromJson(response.jsonData);

    if (!loginResponse.success) {
      throw ApiError(loginResponse.message.isNotEmpty
          ? loginResponse.message
          : 'Login failed');
    }

    // Clear any previously cached branch selection so the user always picks
    await _storage.clearDefaultBranch();

    // Persist token and basic profile immediately
    await _storage.saveToken(loginResponse.token);
    await _storage.saveTenantId(loginResponse.tenancyId);
    await _storage.saveRoles(loginResponse.roles);

    final profile = UserProfile(
      username: request.username,
      tenancyId: loginResponse.tenancyId,
      roles: loginResponse.roles,
    );
    await _storage.saveUserProfile(profile.toJson());

    // Fetch and cache branches, filtered to what the JWT allows for this user
    try {
      final allBranches = await _fetchBranches(loginResponse.tenancyId);
      final allowedCodes = JwtDecoder.allowedBranchCodes(loginResponse.token);

      // If the JWT carries explicit branch codes, restrict to those; otherwise keep all
      final allowedUpper = allowedCodes.map((c) => c.toUpperCase()).toSet();
      final branches = allowedCodes.isEmpty
          ? allBranches
          : allBranches
              .where((b) => allowedUpper.contains(b.branchCode.toUpperCase()))
              .toList();

      await _storage.saveBranches(branches);
      // Auto-select only when there is exactly one branch; otherwise the user picks
      if (branches.length == 1) {
        await _storage.saveDefaultBranch(branches.first);
      }
    } catch (_) {
      // Branch fetch failure is non-fatal during login
    }

    return loginResponse;
  }

  Future<List<Branch>> _fetchBranches(String tenantId) async {
    final response = await _api.get(ApiEndpoints.branches(tenantId));
    final data = response.data;

    // The branches endpoint returns a JSON-encoded string on some server versions;
    // handle that alongside a direct list or a wrapped {"data": [...]} envelope.
    List<dynamic> rawList;
    if (data is List) {
      rawList = data;
    } else if (data is String) {
      final decoded = jsonDecode(data);
      rawList = decoded is List ? decoded : [];
    } else if (data is Map) {
      final inner = data['data'] ?? data['branches'] ?? data['content'];
      rawList = inner is List ? inner : [];
    } else {
      rawList = [];
    }

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(Branch.fromJson)
        .toList();
  }

  Future<void> saveDefaultBranch(Branch branch) =>
      _storage.saveDefaultBranch(branch);

  Future<void> logout() => _storage.clearSession();

  Future<bool> isAuthenticated() => _storage.hasActiveSession();

  UserProfile? getCachedProfile() {
    final json = _storage.getUserProfile();
    if (json == null) return null;
    return UserProfile.fromJson(json);
  }

  List<String> getCachedRoles() => _storage.getRoles();
  List<Branch> getCachedBranches() => _storage.getBranches();
  Branch? getCachedDefaultBranch() => _storage.getDefaultBranch();
}
