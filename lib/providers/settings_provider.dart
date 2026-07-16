import 'package:flutter/material.dart';
import '../models/settings_model.dart';
import '../core/databases/database_helper.dart';

class SettingsProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();
  SettingsModel _settings = SettingsModel();
  
  SettingsModel get settings => _settings;
  
  SettingsProvider() {
    loadSettings();
  }
  
  Future<void> loadSettings() async {
    try {
      var data = await _db.getSettings();
      if (data != null) {
        _settings = data;
        notifyListeners();
      }
    } catch (e) {
      print('Error loading settings: $e');
    }
  }
  
  Future<void> updateSettings(SettingsModel newSettings) async {
    _settings = newSettings;
    await _db.updateSettings(newSettings);
    notifyListeners();
  }
}