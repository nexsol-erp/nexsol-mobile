import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/constants.dart';
import '../../shared/models/branch.dart';

/// Abstracts all local persistence.
/// - JWT token → flutter_secure_storage (hardware-backed on Android/iOS).
/// - Everything else → SharedPreferences.
class StorageService {
  StorageService._(this._secure, this._prefs);

  final FlutterSecureStorage _secure;
  final SharedPreferences _prefs;

  static StorageService? _instance;

  static Future<StorageService> init() async {
    if (_instance != null) return _instance!;
    const secure = FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
      iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
    );
    final prefs = await SharedPreferences.getInstance();
    _instance = StorageService._(secure, prefs);
    return _instance!;
  }

  // ─── JWT token ─────────────────────────────────────────────────────────────

  Future<void> saveToken(String token) =>
      _secure.write(key: StorageKeys.authToken, value: token);

  Future<String?> getToken() =>
      _secure.read(key: StorageKeys.authToken);

  Future<void> deleteToken() =>
      _secure.delete(key: StorageKeys.authToken);

  // ─── Tenant ID ─────────────────────────────────────────────────────────────

  Future<void> saveTenantId(String id) async =>
      _prefs.setString(StorageKeys.tenantId, id);

  String? getTenantId() => _prefs.getString(StorageKeys.tenantId);

  // ─── Roles ─────────────────────────────────────────────────────────────────

  Future<void> saveRoles(List<String> roles) async =>
      _prefs.setStringList(StorageKeys.userRoles, roles);

  List<String> getRoles() =>
      _prefs.getStringList(StorageKeys.userRoles) ?? [];

  bool hasRole(String role) => getRoles().contains(role);

  bool hasAnyRole(List<String> roles) =>
      roles.any((r) => hasRole(r));

  // ─── User profile ──────────────────────────────────────────────────────────

  Future<void> saveUserProfile(Map<String, dynamic> profile) async =>
      _prefs.setString(StorageKeys.userProfile, jsonEncode(profile));

  Map<String, dynamic>? getUserProfile() {
    final raw = _prefs.getString(StorageKeys.userProfile);
    if (raw == null) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  // ─── Branches ──────────────────────────────────────────────────────────────

  Future<void> saveBranches(List<Branch> branches) async =>
      _prefs.setString(
        StorageKeys.userBranches,
        jsonEncode(branches.map((b) => b.toJson()).toList()),
      );

  List<Branch> getBranches() {
    final raw = _prefs.getString(StorageKeys.userBranches);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => Branch.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveDefaultBranch(Branch branch) async =>
      _prefs.setString(StorageKeys.defaultBranch, jsonEncode(branch.toJson()));

  Future<void> clearDefaultBranch() async =>
      _prefs.remove(StorageKeys.defaultBranch);

  Branch? getDefaultBranch() {
    final raw = _prefs.getString(StorageKeys.defaultBranch);
    if (raw == null) return null;
    return Branch.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  // ─── Receipt modes ─────────────────────────────────────────────────────────

  Future<void> saveReceiptModes(List<Map<String, dynamic>> modes) async =>
      _prefs.setString(StorageKeys.receiptModes, jsonEncode(modes));

  List<Map<String, dynamic>>? getReceiptModes() {
    final raw = _prefs.getString(StorageKeys.receiptModes);
    if (raw == null) return null;
    final list = jsonDecode(raw) as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  // ─── Theme ─────────────────────────────────────────────────────────────────

  Future<void> saveThemeMode(String mode) async =>
      _prefs.setString(StorageKeys.themeMode, mode);

  String getThemeMode() =>
      _prefs.getString(StorageKeys.themeMode) ?? 'system';

  // ─── Session management ────────────────────────────────────────────────────

  Future<void> clearSession() async {
    await deleteToken();
    await _prefs.remove(StorageKeys.tenantId);
    await _prefs.remove(StorageKeys.userProfile);
    await _prefs.remove(StorageKeys.userRoles);
    await _prefs.remove(StorageKeys.userBranches);
    await _prefs.remove(StorageKeys.defaultBranch);
  }

  Future<bool> hasActiveSession() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }
}
