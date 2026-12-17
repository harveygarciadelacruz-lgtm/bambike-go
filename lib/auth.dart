import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AccountRole { rider, staff }

class AppUser {
  const AppUser({required this.name, required this.email, required this.role});
  final String name;
  final String email;
  final AccountRole role;

  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'role': role.name,
  };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    name: json['name'] as String,
    email: json['email'] as String,
    role: AccountRole.values.firstWhere(
      (role) => role.name == json['role'],
      orElse: () => AccountRole.rider,
    ),
  );
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Local-only authentication for the class prototype.
/// Replace this service with a real identity provider before deployment.
class LocalAuthService {
  static const _accountsKey = 'bambike_local_accounts_v1';
  static const _sessionKey = 'bambike_local_session_v1';
  static const demoStaffEmail = 'staff@gmail.com';
  static const demoStaffPassword = 'Staff2026';

  /// Adds the requested staff demo account on startup. This is local demo
  /// authentication only; never ship a shared password in a real app.
  Future<void> ensureDemoStaffAccount() async {
    final accounts = await _accounts();
    const user = AppUser(
      name: 'Bambike Staff',
      email: demoStaffEmail,
      role: AccountRole.staff,
    );
    final salt = base64UrlEncode(
      List<int>.generate(16, (_) => Random.secure().nextInt(256)),
    );
    final record = {
      ...user.toJson(),
      'salt': salt,
      'passwordHash': _passwordHash(demoStaffPassword, salt),
    };
    final index = accounts.indexWhere(
      (account) => account['email'] == demoStaffEmail,
    );
    if (index >= 0) {
      accounts[index] = record;
    } else {
      accounts.add(record);
    }
    await _saveAccounts(accounts);
  }

  Future<List<Map<String, dynamic>>> _accounts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_accountsKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((account) => Map<String, dynamic>.from(account as Map))
        .toList();
  }

  Future<AppUser?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    if (raw == null) return null;
    return AppUser.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
  }

  Future<AppUser> createAccount({
    required String name,
    required String email,
    required String password,
    required AccountRole role,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final accounts = await _accounts();
    if (accounts.any((account) => account['email'] == normalizedEmail)) {
      throw const AuthFailure('An account with this email already exists.');
    }
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final saltText = base64UrlEncode(salt);
    final user = AppUser(name: name.trim(), email: normalizedEmail, role: role);
    accounts.add({
      ...user.toJson(),
      'salt': saltText,
      'passwordHash': _passwordHash(password, saltText),
    });
    await _saveAccounts(accounts);
    await _saveSession(user);
    return user;
  }

  Future<AppUser> signIn({
    required String email,
    required String password,
    required AccountRole role,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final accounts = await _accounts();
    for (final account in accounts) {
      if (account['email'] != normalizedEmail || account['role'] != role.name) {
        continue;
      }
      final salt = account['salt'] as String? ?? '';
      if (account['passwordHash'] != _passwordHash(password, salt)) break;
      final user = AppUser.fromJson(account);
      await _saveSession(user);
      return user;
    }
    throw const AuthFailure(
      'Email or password is incorrect for this sign-in type.',
    );
  }

  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  Future<void> _saveAccounts(List<Map<String, dynamic>> accounts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accountsKey, jsonEncode(accounts));
  }

  Future<void> _saveSession(AppUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, jsonEncode(user.toJson()));
  }

  String _passwordHash(String password, String salt) =>
      Hmac(sha256, utf8.encode(salt)).convert(utf8.encode(password)).toString();
}
