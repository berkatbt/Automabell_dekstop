import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

import '../providers/schedule_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/auth_provider.dart';
import 'export_import_screen.dart';
import '../widgets/digital_clock.dart';
import '../widgets/schedule_table.dart';
import '../models/schedule_model.dart';
import '../core/services/audio_service.dart';
import '../core/databases/database_helper.dart';
import '../models/settings_model.dart';
import 'log_screen.dart';
import 'upload_sound_screen.dart';
import 'add_edit_schedule_screen.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DateTime _currentTime = DateTime.now();
  Timer? _timer;
  String _selectedDay = '';
  String _selectedManualAudio = 'audio-default.mp3';

  // Audio List
  List<String> _audioList = [];
  bool _isLoadingAudio = true;

  // Audio
  final AudioService _audioService = AudioService();
  double _volume = 0.8;
  bool _isAudioPlaying = false;

  @override
  void initState() {
    super.initState();
    _selectedDay = DateFormat('EEEE', 'id_ID').format(DateTime.now());
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _currentTime = DateTime.now();
      });
    });
    _loadVolume();
    _checkAudioStatus();
    _loadAudioList();
  }

  void _checkAudioStatus() {
    Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (mounted) {
        setState(() {
          _isAudioPlaying = _audioService.isPlaying;
        });
      }
    });
  }

  Future<void> _loadVolume() async {
    try {
      final db = DatabaseHelper();
      var settings = await db.getSettings();
      if (settings != null) {
        setState(() {
          _volume = settings.volume;
        });
        await _audioService.setVolume(_volume);
      }
    } catch (e) {
      print('Error loading volume: $e');
    }
  }

  Future<void> _saveVolumeToDb(double volume) async {
    try {
      final db = DatabaseHelper();
      var settings = await db.getSettings();
      if (settings != null) {
        var newSettings = SettingsModel(
          isSystemOn: settings.isSystemOn,
          currentMode: settings.currentMode,
          volume: volume,
          darkMode: settings.darkMode,
          defaultSound: settings.defaultSound,
        );
        await db.updateSettings(newSettings);
      }
    } catch (e) {
      print('Error saving volume: $e');
    }
  }

  // ============ AMBIL DAFTAR AUDIO ============
  Future<List<String>> _getAudioList() async {
    List<String> audioFiles = [];

    // 1. BACA DARI AppData
    try {
      final dir = await getApplicationSupportDirectory();
      final audioFolder = Directory('${dir.path}/audio');
      if (await audioFolder.exists()) {
        final files = audioFolder
            .listSync()
            .where((file) =>
                file is File &&
                (file.path.endsWith('.mp3') ||
                    file.path.endsWith('.wav') ||
                    file.path.endsWith('.aac')))
            .map((file) => file.path.split('\\').last)
            .toList();
        audioFiles.addAll(files);
      }
    } catch (e) {
      print('Error loading AppData audio: $e');
    }

    // 2. BACA DARI ASSETS (fallback)
    try {
      final manifest = await rootBundle.loadString('AssetManifest.json');
      final Map<String, dynamic> assetsMap = Map<String, dynamic>.from(
        Uri.parse('data:application/json,$manifest').queryParameters,
      );
      final assetFiles = assetsMap.keys
          .where((key) =>
              key.startsWith('assets/audio/') &&
              (key.endsWith('.mp3') ||
                  key.endsWith('.wav') ||
                  key.endsWith('.aac')))
          .map((key) => key.replaceFirst('assets/audio/', ''))
          .toList();
      audioFiles.addAll(assetFiles);
    } catch (e) {
      // Gagal baca assets, biarkan kosong (tidak pakai fallback hardcode)
    }

    // 3. HAPUS DUPLIKAT & URUTKAN
    audioFiles = audioFiles.toSet().toList();
    audioFiles.sort();

    return audioFiles;
  }

  // ============ LOAD AUDIO LIST ============
  Future<void> _loadAudioList() async {
    setState(() {
      _isLoadingAudio = true;
    });

    final list = await _getAudioList();
    setState(() {
      _audioList = list;
      _isLoadingAudio = false;
      if (_audioList.isNotEmpty) {
        if (!_audioList.contains(_selectedManualAudio)) {
          _selectedManualAudio = _audioList.first;
        }
      }
    });
  }

  // ============ WIDGET NAVIGASI ITEM ============
  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: isActive ? Colors.blueGrey[700] : Colors.transparent,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: isActive ? Colors.white : Colors.grey[400],
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                color: isActive ? Colors.white : Colors.grey[400],
              ),
            ),
            if (isActive) ...[
              const SizedBox(width: 6),
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: Colors.orange,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _audioService.dispose();
    super.dispose();
  }

  // ============ BEL MANUAL ============
  Future<void> _playManualBell() async {
    try {
      String audioFile = _selectedManualAudio;
      await _audioService.play(audioFile);
      setState(() {
        _isAudioPlaying = true;
      });

      final scheduleProvider =
          Provider.of<ScheduleProvider>(context, listen: false);
      await scheduleProvider.addLog(
        'Bel manual diputar',
        details: 'File: $audioFile',
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🔔 Bel manual berbunyi!'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 1),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Gagal memutar bel: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ============ PLAY DEFAULT BELL (untuk user belum login) ============
  Future<void> _playDefaultBell() async {
    try {
      await _audioService.play('audio-default.mp3');
      setState(() {
        _isAudioPlaying = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🔔 Bel berbunyi!'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 1),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Gagal memutar bel: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _stopManualBell() async {
    try {
      await _audioService.stop();
      setState(() {
        _isAudioPlaying = false;
      });

      final scheduleProvider =
          Provider.of<ScheduleProvider>(context, listen: false);
      await scheduleProvider.addLog(
        'Bel manual dihentikan',
        type: 'warning',
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⏹️ Bel dihentikan'),
          backgroundColor: Colors.grey,
          duration: Duration(seconds: 1),
        ),
      );
    } catch (e) {
      print('Error stopping bell: $e');
    }
  }

  // ============ DELETE CONFIRM ============
  void _confirmDelete(BuildContext context, ScheduleModel schedule) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Jadwal?'),
        content: Text('Yakin ingin menghapus "${schedule.label}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              final provider =
                  Provider.of<ScheduleProvider>(context, listen: false);
              await provider.deleteSchedule(schedule.id!);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('🗑️ Jadwal berhasil dihapus!')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  // ============ BUILD ============
  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final isLoggedIn = authProvider.isLoggedIn;
        final isAdmin = authProvider.isAdmin;

        final scheduleProvider = Provider.of<ScheduleProvider>(context);
        final days = scheduleProvider.getAllDays();
        var filteredSchedules =
            scheduleProvider.getSchedulesByDay(_selectedDay);

        return Scaffold(
          appBar: AppBar(
            title: const Text('automaBELL - Dashboard'),
            // ============ TOMBOL LOGOUT (hanya jika login) ============
            leading: isLoggedIn
                ? IconButton(
                    icon: const Icon(Icons.logout),
                    tooltip: 'Logout',
                    onPressed: () async {
                      await authProvider.logout();
                      // Refresh halaman agar UI berubah
                      setState(() {});
                    },
                  )
                : null,
            // ============ ACTION BUTTONS (hanya jika login) ============
            actions: isLoggedIn
                ? [
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Refresh Audio',
                      onPressed: () {
                        _loadAudioList();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('🔄 Daftar audio diperbarui!')),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Reset Status Hari Ini',
                      onPressed: () async {
                        await scheduleProvider.resetTriggerForToday();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('🔄 Status jadwal direset!')),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle, color: Colors.green),
                      tooltip: 'Tambah Jadwal',
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AddEditScheduleScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                  ]
                : null,
            // ============ HEADER MENU ============
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: Container(
                color: Colors.blueGrey[800],
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Beranda (selalu tampil)
                    _buildNavItem(
                      icon: Icons.home,
                      label: 'Beranda',
                      isActive: true,
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('📍 Anda berada di Beranda'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                      },
                    ),

                     _buildNavItem(
                          icon: Icons.settings,
                          label: 'Pengaturan',
                          isActive: false,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const SettingsScreen(),
                              ),
                            );
                          },
                        ),
                    // Menu lain hanya jika login
                    if (isLoggedIn) ...[
                      _buildNavItem(
                        icon: Icons.history,
                        label: 'Log',
                        isActive: false,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const LogScreen(),
                            ),
                          );
                        },
                      ),


                      if (isAdmin) ...[
                        _buildNavItem(
                          icon: Icons.upload_file,
                          label: 'Upload Sound',
                          isActive: false,
                          onTap: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const UploadSoundScreen(),
                              ),
                            );
                            if (result == true) {
                              _loadAudioList();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('🔄 Daftar audio diperbarui!'),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                            }
                          },
                        ),
                        _buildNavItem(
                          icon: Icons.backup,
                          label: 'Data',
                          isActive: false,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const ExportImportScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ),
          body: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ============ KOLOM KIRI (1/3) ============
                Expanded(
                  flex: 1,
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        DigitalClock(time: _currentTime),
                        const SizedBox(height: 16),

                        // ============ CARD UTAMA ============
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14.0),
                            child: Column(
                              children: [
                                // Hari & Tanggal (selalu tampil)
                                Text(
                                  DateFormat('EEEE', 'id_ID')
                                      .format(_currentTime),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  DateFormat('d MMMM y', 'id_ID')
                                      .format(_currentTime),
                                  style: const TextStyle(fontSize: 14),
                                ),
                                const Divider(thickness: 1, height: 16),

                                // Filter Hari (selalu tampil)
                                DropdownButtonFormField<String>(
                                  decoration: const InputDecoration(
                                    labelText: 'Filter Hari',
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    isDense: true,
                                  ),
                                  value: _selectedDay,
                                  items: days.map((day) {
                                    return DropdownMenuItem(
                                      value: day,
                                      child: Text(day),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedDay = value!;
                                    });
                                  },
                                ),

                                // ============ FITUR HANYA JIKA LOGIN ============
                                if (isLoggedIn) ...[
                                  const SizedBox(height: 10),
                                  // Emergency STOP
                                  SizedBox(
                                    width: double.infinity,
                                    height: 40,
                                    child: ElevatedButton.icon(
                                      onPressed: () async {
                                        await scheduleProvider.emergencyStop();
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                                '🚨 EMERGENCY STOP! Semua audio berhenti'),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.stop_circle,
                                          size: 22),
                                      label: const Text(
                                        'EMERGENCY STOP',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.red,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 4),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  // Toggle System
                                  SizedBox(
                                    width: double.infinity,
                                    height: 38,
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        scheduleProvider.toggleSystem();
                                      },
                                      icon: Icon(
                                        scheduleProvider.isSystemOn
                                            ? Icons.power_settings_new
                                            : Icons.power_off,
                                        size: 18,
                                      ),
                                      label: Text(
                                        scheduleProvider.isSystemOn
                                            ? 'Matikan Sistem'
                                            : 'Nyalakan Sistem',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            scheduleProvider.isSystemOn
                                                ? Colors.orange
                                                : Colors.green,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 4),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  // Volume Control
                                  Row(
                                    children: [
                                      Icon(
                                        _volume > 0.5
                                            ? Icons.volume_up
                                            : Icons.volume_down,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 6),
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
                                            _saveVolumeToDb(value);
                                          },
                                        ),
                                      ),
                                      Text(
                                        '${(_volume * 100).round()}%',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  // Status Audio
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: _isAudioPlaying
                                          ? Colors.green.withOpacity(0.15)
                                          : Colors.grey.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: _isAudioPlaying
                                            ? Colors.green
                                            : Colors.grey.shade600,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          _isAudioPlaying
                                              ? Icons.music_note
                                              : Icons.music_off,
                                          color: _isAudioPlaying
                                              ? Colors.green
                                              : Colors.grey,
                                          size: 14,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          _isAudioPlaying
                                              ? '🔊 Audio Active'
                                              : '🔇 Audio Idle',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: _isAudioPlaying
                                                ? Colors.green
                                                : Colors.grey,
                                          ),
                                        ),
                                        if (_isAudioPlaying) ...[
                                          const Spacer(),
                                          ...List.generate(3, (index) {
                                            return Container(
                                              margin:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 1),
                                              width: 3,
                                              height: 6 + (index * 3),
                                              decoration: BoxDecoration(
                                                color: Colors.green,
                                                borderRadius:
                                                    BorderRadius.circular(2),
                                              ),
                                            );
                                          }),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),

                        // ============ BEL MANUAL ============
                        // Versi berbeda berdasarkan status login
                        const SizedBox(height: 12),
                        if (isLoggedIn) ...[
                          // ============ BEL MANUAL LENGKAP (login) ============
                          Card(
                            color: Colors.blueGrey[800],
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '🔔 Bel Manual',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        'Total: ',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),

                                  // Dropdown Pilih Audio
                                  DropdownButtonFormField<String>(
                                    decoration: const InputDecoration(
                                      labelText: 'Pilih Audio',
                                      border: OutlineInputBorder(),
                                      contentPadding: EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      isDense: true,
                                    ),
                                    value: _selectedManualAudio,
                                    items: _isLoadingAudio
                                        ? const [
                                            DropdownMenuItem(
                                              value: 'loading',
                                              child: Text('Loading...'),
                                            ),
                                          ]
                                        : _audioList.map((audio) {
                                            return DropdownMenuItem(
                                              value: audio,
                                              child: Text(audio),
                                            );
                                          }).toList(),
                                    onChanged: _isLoadingAudio
                                        ? null
                                        : (value) {
                                            setState(() {
                                              _selectedManualAudio = value!;
                                            });
                                          },
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Total audio: ${_audioList.length}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey[500],
                                    ),
                                  ),
                                  const SizedBox(height: 8),

                                  // Tombol
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: _isAudioPlaying
                                              ? null
                                              : _playManualBell,
                                          icon: const Icon(
                                              Icons.notifications_active,
                                              size: 20),
                                          label: const Text(
                                            'Putar Bel',
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.orange,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 10),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: _isAudioPlaying
                                              ? _stopManualBell
                                              : null,
                                          icon: Icon(
                                            _isAudioPlaying
                                                ? Icons.stop
                                                : Icons.stop_circle_outlined,
                                            size: 20,
                                          ),
                                          label: Text(
                                            _isAudioPlaying ? 'Stop' : 'Idle',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: _isAudioPlaying
                                                ? Colors.red
                                                : Colors.grey[700],
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 10),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),

                                  // Status audio manual
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: _isAudioPlaying
                                          ? Colors.green.withOpacity(0.2)
                                          : Colors.grey.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          _isAudioPlaying
                                              ? Icons.music_note
                                              : Icons.music_off,
                                          color: _isAudioPlaying
                                              ? Colors.green
                                              : Colors.grey,
                                          size: 14,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            _isAudioPlaying
                                                ? '🔊 Memutar: $_selectedManualAudio'
                                                : '🔇 Bel siap digunakan',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: _isAudioPlaying
                                                  ? Colors.green
                                                  : Colors.grey,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ] else ...[
                          // ============ BEL MANUAL SEDERHANA (belum login) ============
                          Card(
                            color: Colors.blueGrey[800],
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    '🔔 Bel Manual',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  // Hanya tombol play dengan default audio
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: _isAudioPlaying
                                              ? null
                                              : _playDefaultBell,
                                          icon: const Icon(
                                              Icons.notifications_active,
                                              size: 20),
                                          label: const Text(
                                            'Putar Bel',
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.orange,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 10),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: _isAudioPlaying
                                              ? _stopManualBell
                                              : null,
                                          icon: Icon(
                                            _isAudioPlaying
                                                ? Icons.stop
                                                : Icons.stop_circle_outlined,
                                            size: 20,
                                          ),
                                          label: Text(
                                            _isAudioPlaying ? 'Stop' : 'Idle',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: _isAudioPlaying
                                                ? Colors.red
                                                : Colors.grey[700],
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 10),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: _isAudioPlaying
                                          ? Colors.green.withOpacity(0.2)
                                          : Colors.grey.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          _isAudioPlaying
                                              ? Icons.music_note
                                              : Icons.music_off,
                                          color: _isAudioPlaying
                                              ? Colors.green
                                              : Colors.grey,
                                          size: 14,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            _isAudioPlaying
                                                ? '🔊 Memutar default...'
                                                : '🔇 Bel siap digunakan',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: _isAudioPlaying
                                                  ? Colors.green
                                                  : Colors.grey,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(width: 20),

                // ============ KOLOM KANAN (2/3) ============
                Expanded(
                  flex: 2,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '📋 Jadwal Hari $_selectedDay',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Total: ${filteredSchedules.length}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Expanded(
                            child: ScheduleTable(
                              schedules: filteredSchedules,
                              currentDay: _selectedDay,
                              // Edit/Delete hanya jika login
                              onEdit: isLoggedIn
                                  ? (schedule) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              AddEditScheduleScreen(
                                            schedule: schedule,
                                          ),
                                        ),
                                      );
                                    }
                                  : null,
                              onDelete: isLoggedIn
                                  ? (schedule) {
                                      _confirmDelete(context, schedule);
                                    }
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}