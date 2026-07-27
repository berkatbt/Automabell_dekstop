import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/databases/database_helper.dart';
import '../models/user_model.dart';

class AuthProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();
  UserModel? _currentUser;
  bool _isLoggedIn = false;
  bool _isLoading = true;

  UserModel? get currentUser => _currentUser;
  bool get isLoggedIn => _isLoggedIn;
  bool get isAdmin => _currentUser?.role == 'admin';

  AuthProvider() {
    _loadSession();
  }

Future<void> _loadSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final username = prefs.getString('username');
      if (username != null) {
        final userData = await _db.getUserByUsername(username);
        if (userData != null) {
          _currentUser = UserModel.fromMap(userData);
          _isLoggedIn = true;
        }
      }
    } catch (e) {
      print('Error loading session: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String username, String password) async {
    final userData = await _db.getUser(username, password);
    if (userData != null) {
      _currentUser = UserModel.fromMap(userData);
      _isLoggedIn = true;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('username', username);

      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> logout() async {
    _currentUser = null;
    _isLoggedIn = false;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('username');

    notifyListeners();
  }
}