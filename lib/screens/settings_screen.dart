import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/schedule_provider.dart';
import '../providers/settings_provider.dart';
import '../core/services/audio_service.dart';
import '../core/theme.dart';
import '../models/settings_model.dart';
import 'admin_login_screen.dart';

/// Aksen merah konsisten dengan dashboard (maroon brand automaBELL).
const Color _accent = Palette.primary; // 0xFF8E1616

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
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

  // ============ LOGOUT ============
  Future<void> _logout() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.logout();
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
                style: TextStyle(fontWeight: FontWeight.bold),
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
        child: isLoggedIn ? _buildSettings() : _buildLoginPrompt(),
      ),
    );
  }

  // ============================================================
  // BELUM LOGIN: ARAHKAN KE HALAMAN LOGIN ADMIN
  // ============================================================
  Widget _buildLoginPrompt() {
    return Center(
      child: Card(
        color: Colors.grey[50],
        child: Padding(
          padding: const EdgeInsets.all(28.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 48, color: _accent),
              const SizedBox(height: 12),
              const Text(
                '🔐 Login untuk mengakses pengaturan',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Fitur ini khusus administrator. Silakan masuk terlebih dahulu melalui halaman login admin.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: 240,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AdminLoginScreen()),
                    );
                  },
                  icon: const Icon(Icons.login, size: 18),
                  label: const Text('Login Admin', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SUDAH LOGIN: TAMPILKAN SETTINGS
  // ============================================================
  Widget _buildSettings() {
    return Column(
      children: [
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
              backgroundColor: _accent,
              foregroundColor: Colors.white,
            ),
            child: const Text('💾 Simpan Pengaturan', style: TextStyle(fontSize: 16)),
          ),
        ),
      ],
    );
  }
}
