import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:async';

import '../providers/schedule_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/digital_clock.dart';
import '../widgets/schedule_table.dart';
import '../models/schedule_model.dart';
import '../core/services/audio_service.dart';
import '../core/databases/database_helper.dart';
import '../models/settings_model.dart';
import 'add_edit_schedule_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DateTime _currentTime = DateTime.now();
  Timer? _timer;
  String _selectedDay = '';
  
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

  @override
  void dispose() {
    _timer?.cancel();
    _audioService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheduleProvider = Provider.of<ScheduleProvider>(context);
    final days = scheduleProvider.getAllDays();
    var filteredSchedules = scheduleProvider.getSchedulesByDay(_selectedDay);

    return Scaffold(
      appBar: AppBar(
        title: const Text('automaBELL - Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reset Status Hari Ini',
            onPressed: () async {
              await scheduleProvider.resetTriggerForToday();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('🔄 Status jadwal direset!')),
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
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ============ KOLOM KIRI (1/3) - DENGAN SCROLL ============
            Expanded(
              flex: 1,
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    DigitalClock(time: _currentTime),
                    const SizedBox(height: 16),
                    
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14.0),
                        child: Column(
                          children: [
                            // Hari & Tanggal
                            Text(
                              DateFormat('EEEE', 'id_ID').format(_currentTime),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              DateFormat('d MMMM y', 'id_ID').format(_currentTime),
                              style: const TextStyle(fontSize: 14),
                            ),
                            const Divider(thickness: 1, height: 16),
                            
                            // Dropdown Filter Hari
                            DropdownButtonFormField<String>(
                              decoration: const InputDecoration(
                                labelText: 'Filter Hari',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                            
                            const SizedBox(height: 10),
                            
                            // Emergency STOP
                            SizedBox(
                              width: double.infinity,
                              height: 40,
                              child: ElevatedButton.icon(
                                onPressed: () async {
                                  await scheduleProvider.emergencyStop();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('🚨 EMERGENCY STOP! Semua audio berhenti'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.stop_circle, size: 22),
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
                                  padding: const EdgeInsets.symmetric(vertical: 4),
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
                                  backgroundColor: scheduleProvider.isSystemOn
                                      ? Colors.orange
                                      : Colors.green,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                ),
                              ),
                            ),
                            
                            const SizedBox(height: 6),
                            
                            // Volume Control
                            Row(
                              children: [
                                Icon(
                                  _volume > 0.5 ? Icons.volume_up : Icons.volume_down,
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
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: _isAudioPlaying ? Colors.green.withOpacity(0.15) : Colors.grey.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: _isAudioPlaying ? Colors.green : Colors.grey.shade600,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _isAudioPlaying ? Icons.music_note : Icons.music_off,
                                    color: _isAudioPlaying ? Colors.green : Colors.grey,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _isAudioPlaying ? '🔊 Audio Active' : '🔇 Audio Idle',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: _isAudioPlaying ? Colors.green : Colors.grey,
                                    ),
                                  ),
                                  if (_isAudioPlaying) ...[
                                    const Spacer(),
                                    ...List.generate(3, (index) {
                                      return Container(
                                        margin: const EdgeInsets.symmetric(horizontal: 1),
                                        width: 3,
                                        height: 6 + (index * 3),
                                        decoration: BoxDecoration(
                                          color: Colors.green,
                                          borderRadius: BorderRadius.circular(2),
                                        ),
                                      );
                                    }),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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
                          onEdit: (schedule) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => AddEditScheduleScreen(
                                  schedule: schedule,
                                ),
                              ),
                            );
                          },
                          onDelete: (schedule) {
                            _confirmDelete(context, schedule);
                          },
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
  }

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
              final provider = Provider.of<ScheduleProvider>(context, listen: false);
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
}