import 'dart:io';
import 'package:flutter/material.dart';
import 'package:system_tray/system_tray.dart';

class SystemTrayService {
  static final SystemTrayService _instance = SystemTrayService._internal();
  factory SystemTrayService() => _instance;
  SystemTrayService._internal();

  final SystemTray _systemTray = SystemTray();
  bool _isInitialized = false;

  Future<void> init(BuildContext context) async {
    if (_isInitialized) return;
    if (!Platform.isWindows && !Platform.isMacOS && !Platform.isLinux) return;

    try {
      // ============ INISIALISASI ============
      await _systemTray.init(
        icon: await _getTrayIcon(),
        toolTip: 'automaBELL',
        onLeftClick: () {
          _showWindow();
        },
      );

      // ============ SET MENU (TANPA SEPARATOR) ============
      await _systemTray.setContextMenu([
        MenuItem(
          label: 'Tampilkan Aplikasi',
          onClick: () => _showWindow(),
        ),
        // MenuItem.separator() <-- HAPUS INI!
        MenuItem(
          label: '---',  // <-- PAKE INI BUAT GARIS
          onClick: () {},
        ),
        MenuItem(
          label: '🔊 Status: ON',
          onClick: () {
            _systemTray.setToolTip('automaBELL - ON');
          },
        ),
        MenuItem(
          label: '⏹️ Stop Bel',
          onClick: () {
            // Emergency stop
          },
        ),
        MenuItem(
          label: '---',
          onClick: () {},
        ),
        MenuItem(
          label: '❌ Keluar',
          onClick: () {
            _exitApp();
          },
        ),
      ]);

      _isInitialized = true;
      print('✅ System Tray initialized');
    } catch (e) {
      print('❌ System Tray error: $e');
    }
  }

  Future<String> _getTrayIcon() async {
    try {
      return 'assets/images/app_icon.ico';
    } catch (e) {
      return ''; // default icon
    }
  }

  void _showWindow() {
    print('📌 Show window');
    // Nanti kita hubungkan dengan window_manager
  }

  void _exitApp() async {
    try {
      await _systemTray.destroy();
    } catch (e) {
      print('Error destroying tray: $e');
    }
    exit(0);
  }

  // ============ PUBLIC METHODS ============

  Future<void> setStatus(String status) async {
    try {
      await _systemTray.setToolTip('automaBELL - $status');
    } catch (e) {
      print('Error setting status: $e');
    }
  }

  Future<void> destroy() async {
    if (_isInitialized) {
      try {
        await _systemTray.destroy();
        _isInitialized = false;
      } catch (e) {
        print('Error destroying tray: $e');
      }
    }
  }

  // ============ UPDATE MENU ============
  Future<void> updateStatus(String status, bool isSystemOn) async {
    try {
      await _systemTray.setToolTip('automaBELL - $status');
      
      await _systemTray.setContextMenu([
        MenuItem(
          label: 'Tampilkan Aplikasi',
          onClick: () => _showWindow(),
        ),
        MenuItem(
          label: '---',
          onClick: () {},
        ),
        MenuItem(
          label: isSystemOn ? '🟢 Status: ON' : '🔴 Status: OFF',
          onClick: () {},
        ),
        MenuItem(
          label: '⏹️ Stop Bel',
          onClick: () {},
        ),
        MenuItem(
          label: '---',
          onClick: () {},
        ),
        MenuItem(
          label: '❌ Keluar',
          onClick: () {
            _exitApp();
          },
        ),
      ]);
    } catch (e) {
      print('Error updating menu: $e');
    }
  }
}