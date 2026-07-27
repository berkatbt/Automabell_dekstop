import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/schedule_provider.dart';
import '../providers/settings_provider.dart';
import '../core/services/audio_service.dart';
import '../models/settings_model.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // ============ LOGIN FORM ============
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoadingLogin = false;
  String _loginError = '';

  // ============ SETTINGS ============
  late bool _isSystemOn;
  late String _currentMode;
  late double _volume;
  late bool _darkMode;
  late String _defaultSound;
  final AudioService _audioService = AudioService();

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settingsProvider = Provider.of<SettingsProvider>(context, listen: false);
    final scheduleProvider = Provider.of<ScheduleProvider>(context, listen: false);
    
    setState(() {
      _isSystemOn = scheduleProvider.isSystemOn;
      _currentMode = scheduleProvider.currentMode;
      _volume = settingsProvider.settings.volume;
      _darkMode = settingsProvider.settings.darkMode;
      _defaultSound = settingsProvider.settings.defaultSound;
    });
  }

  // ============ LOGIN ============
  Future<void> _login() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      setState(() {
        _loginError = 'Username dan password harus diisi!';
      });
      return;
    }

    setState(() {
      _isLoadingLogin = true;
      _loginError = '';
    });

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.login(username, password);

    setState(() {
      _isLoadingLogin = false;
    });

    if (success) {
      _usernameController.clear();
      _passwordController.clear();
      setState(() {
        _loginError = '';
      });
      _loadSettings();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Login berhasil!')),
      );
      Navigator.pop(context);
    } else {
      setState(() {
        _loginError = 'Username atau password salah!';
      });
    }
  }

  // ============ LOGOUT ============
  Future<void> _logout() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.logout();
    _usernameController.clear();
    _passwordController.clear();
    setState(() {
      _loginError = '';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('🔓 Logout berhasil')),
    );
  }

  // ============ SAVE SETTINGS ============
  Future<void> _saveSettings() async {
    final settingsProvider = Provider.of<SettingsProvider>(context, listen: false);
    final scheduleProvider = Provider.of<ScheduleProvider>(context, listen: false);
    
    var newSettings = SettingsModel(
      isSystemOn: _isSystemOn,
      currentMode: _currentMode,
      volume: _volume,
      darkMode: _darkMode,
      defaultSound: _defaultSound,
    );
    await settingsProvider.updateSettings(newSettings);
    
    await scheduleProvider.setMode(_currentMode);
    await _audioService.setVolume(_volume);
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('✅ Pengaturan berhasil disimpan!')),
    );
  }

  @override
  void dispose() {
    _audioService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isLoggedIn = authProvider.isLoggedIn;

    return Scaffold(
      appBar: AppBar(
        title: const Text('⚙️ Pengaturan'),
        actions: [
          if (isLoggedIn) ...[
            TextButton(
              onPressed: _saveSettings,
              child: const Text(
                'Simpan',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            TextButton(
              onPressed: _logout,
              child: const Text(
                'Logout',
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            // ============================================================
            // KALAU BELUM LOGIN: TAMPILKAN FORM LOGIN
            // ============================================================
            if (!isLoggedIn) ...[
              Card(
                color: Colors.blueGrey[800],
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.lock, color: Colors.orange),
                          SizedBox(width: 8),
                          Text(
                            '🔐 Login untuk mengakses pengaturan',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _usernameController,
                        decoration: const InputDecoration(
                          labelText: 'Username',
                          prefixIcon: Icon(Icons.person),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword ? Icons.visibility : Icons.visibility_off,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                        ),
                      ),
                      if (_loginError.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          _loginError,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ],
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 45,
                        child: ElevatedButton(
                          onPressed: _isLoadingLogin ? null : _login,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                          ),
                          child: _isLoadingLogin
                              ? const CircularProgressIndicator(color: Colors.white)
                              : const Text('Login', style: TextStyle(fontSize: 16)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Default: admin / admin123',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // ============================================================
            // KALAU SUDAH LOGIN: TAMPILKAN SETTINGS
            // ============================================================
            if (isLoggedIn) ...[
              // Mode Sistem
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '📋 Mode Sistem',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      RadioListTile<String>(
                        title: const Text('🟢 Normal'),
                        subtitle: const Text('Semua jadwal berjalan normal'),
                        value: 'normal',
                        groupValue: _currentMode,
                        onChanged: (value) {
                          setState(() {
                            _currentMode = value!;
                            _isSystemOn = true;
                          });
                        },
                      ),
                      RadioListTile<String>(
                        title: const Text('📝 Ujian'),
                        subtitle: const Text('Bel otomatis dimatikan'),
                        value: 'ujian',
                        groupValue: _currentMode,
                        onChanged: (value) {
                          setState(() {
                            _currentMode = value!;
                            _isSystemOn = true;
                          });
                        },
                      ),
                      RadioListTile<String>(
                        title: const Text('🏖️ Libur'),
                        subtitle: const Text('Sistem dimatikan total'),
                        value: 'libur',
                        groupValue: _currentMode,
                        onChanged: (value) {
                          setState(() {
                            _currentMode = value!;
                            _isSystemOn = false;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Volume
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('🔊 Volume', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(_volume > 0.5 ? Icons.volume_up : Icons.volume_down, size: 24),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Slider(
                              value: _volume,
                              min: 0,
                              max: 1,
                              divisions: 10,
                              label: '${(_volume * 100).round()}%',
                              onChanged: (value) {
                                setState(() => _volume = value);
                                _audioService.setVolume(value);
                              },
                            ),
                          ),
                          Text('${(_volume * 100).round()}%', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Tema
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: SwitchListTile(
                    title: const Text('🎨 Mode Gelap'),
                    subtitle: Text(_darkMode ? 'Aktif' : 'Nonaktif'),
                    value: _darkMode,
                    onChanged: (value) {
                      setState(() => _darkMode = value);
                    },
                    secondary: Icon(_darkMode ? Icons.dark_mode : Icons.light_mode),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Default Sound
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('🎵 Default Sound', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      TextFormField(
                        decoration: const InputDecoration(
                          labelText: 'Nama File Default',
                          border: OutlineInputBorder(),
                          suffixIcon: Icon(Icons.audiotrack),
                        ),
                        initialValue: _defaultSound,
                        onChanged: (value) => _defaultSound = value,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '💡 File audio default jika file tidak ditemukan',
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _saveSettings,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('💾 Simpan Pengaturan', style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}