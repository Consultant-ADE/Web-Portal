import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthService extends ChangeNotifier {
  String? _accessToken;
  List<String> _roles = [];

  String? get accessToken => _accessToken;
  List<String> get roles => List.unmodifiable(_roles);
  bool get isLoggedIn => _accessToken != null;

  static const _tokenKey = 'access_token';

  final String _baseUrl =
      "http://localhost:8080/realms/web-portal/protocol/openid-connect";

  // ─── Inisialisasi: load token dari storage saat app start ───────────────────
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_tokenKey);
    if (saved != null) {
      _accessToken = saved;
      _roles = _extractRoles(saved);
      notifyListeners();
    }
  }

  // ─── Login ke Keycloak ──────────────────────────────────────────────────────
  Future<String?> login(String username, String password) async {
    try {
      final response = await http.post(
        Uri.parse("$_baseUrl/token"),
        headers: {"Content-Type": "application/x-www-form-urlencoded"},
        body: {
          "client_id": "flutter-portal",
          "grant_type": "password",
          "username": username,
          "password": password,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final token = data["access_token"] as String;

        _accessToken = token;
        _roles = _extractRoles(token);

        // Simpan token ke local storage
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_tokenKey, token);

        notifyListeners();
        return null; // null = sukses, tidak ada error
      }

      final error = jsonDecode(response.body);
      return error["error_description"] ?? "Login gagal";
    } catch (e) {
      return "Tidak bisa terhubung ke server: $e";
    }
  }

  // ─── Logout ─────────────────────────────────────────────────────────────────
  Future<void> logout() async {
    _accessToken = null;
    _roles = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    notifyListeners();
  }

  // ─── Cek apakah user punya role tertentu ────────────────────────────────────
  bool hasRole(String role) => _roles.contains(role);

  bool hasAnyRole(List<String> allowedRoles) {
    if (allowedRoles.isEmpty) return false;
    return allowedRoles.any((role) => hasRole(role));
  }

  // ─── Decode JWT payload dan ambil roles dari resource_access ────────────────
  List<String> _extractRoles(String token) {
    try {
      final parts = token.split('.');
      if (parts.length < 2) return [];

      // Base64url decode payload
      String payload = parts[1];
      payload = payload.replaceAll('-', '+').replaceAll('_', '/');
      final padding = payload.length % 4;
      if (padding == 2) payload += '==';
      if (padding == 3) payload += '=';

      final decoded = utf8.decode(base64.decode(payload));
      final map = jsonDecode(decoded) as Map<String, dynamic>;

      // Ambil roles dari resource_access["flutter-portal"]["roles"]
      final resourceAccess = map['resource_access'] as Map<String, dynamic>?;
      final portalAccess = resourceAccess?['flutter-portal'] as Map<String, dynamic>?;
      final roleList = portalAccess?['roles'] as List<dynamic>?;

      return roleList?.map((r) => r.toString()).toList() ?? [];
    } catch (e) {
      debugPrint('Error parsing JWT roles: $e');
      return [];
    }
  }
}