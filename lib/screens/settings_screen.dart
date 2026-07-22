import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
  late bool _isSystemOn;
  late String _currentMode;
  late double _volume;                                  //aku capek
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

  Future<void> _saveSettings() async {
  try {
    final settingsProvider = Provider.of<SettingsProvider>(context, listen: false);
    final scheduleProvider = Provider.of<ScheduleProvider>(context, listen: false);
    
    // Update settings
    var newSettings = SettingsModel(
      isSystemOn: _isSystemOn,
      currentMode: _currentMode,
      volume: _volume,
      darkMode: _darkMode,
      defaultSound: _defaultSound,
    );
    await settingsProvider.updateSettings(newSettings);
    
    // ============ UPDATE MODE ============
    await scheduleProvider.setMode(_currentMode);
    // ====================================
    
    // Set volume
    await _audioService.setVolume(_volume);
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('✅ Pengaturan berhasil disimpan!')),
    );
    
    Navigator.pop(context);
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('❌ Gagal menyimpan: $e'),
        backgroundColor: Colors.red,
      ),
    );
  }
}
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('⚙️ Pengaturan'),
        actions: [
          TextButton(
            onPressed: _saveSettings,
            child: const Text(
              'Simpan',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            // ============ MODE SISTEM ============
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '📋 Mode Sistem',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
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
            
            // ============ VOLUME ============
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '🔊 Volume',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    Row(
                      children: [
                        Icon(
                          _volume > 0.5 ? Icons.volume_up : Icons.volume_down,
                          size: 24,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Slider(
                            value: _volume,
                            min: 0,
                            max: 1,
                            divisions: 10,
                            label: '${(_volume * 100).round()}%',
                            onChanged: (value) {
                              setState(() {
                                _volume = value;
                              });
                              _audioService.setVolume(value);
                            },
                          ),
                        ),
                        Text(
                          '${(_volume * 100).round()}%',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // ============ TEMA ============
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '🎨 Tema',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    SwitchListTile(
                      title: const Text('Mode Gelap'),
                      subtitle: Text(_darkMode ? 'Aktif' : 'Nonaktif'),
                      value: _darkMode,
                      onChanged: (value) {
                        setState(() {
                          _darkMode = value;
                        });
                      },
                      secondary: Icon(
                        _darkMode ? Icons.dark_mode : Icons.light_mode,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // ============ DEFAULT SOUND ============
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '🎵 Default Sound',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    TextFormField(
                      decoration: const InputDecoration(
                        labelText: 'Nama File Default',
                        border: OutlineInputBorder(),
                        suffixIcon: Icon(Icons.audiotrack),
                      ),
                      initialValue: _defaultSound,
                      onChanged: (value) {
                        setState(() {
                          _defaultSound = value;
                        });
                      },
                    ),
                    
                    const SizedBox(height: 8),
                    Text(
                      '💡 File audio default jika file tidak ditemukan',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // ============ TOMBOL SAVE ============
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _saveSettings,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                child: const Text(
                  '💾 Simpan Pengaturan',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _audioService.dispose();
    super.dispose();
  }
}