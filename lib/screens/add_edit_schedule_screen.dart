import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';

import '../models/schedule_model.dart';
import '../providers/schedule_provider.dart';
import '../core/services/audio_service.dart';

class AddEditScheduleScreen extends StatefulWidget {
  final ScheduleModel? schedule;
  
  const AddEditScheduleScreen({super.key, this.schedule});

  @override
  State<AddEditScheduleScreen> createState() => _AddEditScheduleScreenState();
}

class _AddEditScheduleScreenState extends State<AddEditScheduleScreen> {
  final _formKey = GlobalKey<FormState>();
  
  late String _selectedDay;
  late String _selectedTime;
  late String _label;
  late String _audioFile;
  late bool _isActive;
  
  final TextEditingController _timeController = TextEditingController();
  bool _useCustomTime = false;
  
  // Audio
  final AudioService _audioService = AudioService();
  bool _isAudioPlaying = false;
  
  final List<String> _days = [
    'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'
  ];
  
  final List<String> _presetTimes = [
    '00:00', '00:30', '01:00', '01:30', '02:00', '02:30', '03:00', '03:30',
    '04:00', '04:30', '05:00', '05:30', '06:00', '06:30', '07:00', '07:30',
    '08:00', '08:30', '09:00', '09:30', '10:00', '10:30', '11:00', '11:30',
    '12:00', '12:30', '13:00', '13:30', '14:00', '14:30', '15:00', '15:30',
    '16:00', '16:30', '17:00', '17:30', '18:00', '18:30', '19:00', '19:30',
    '20:00', '20:30', '21:00', '21:30', '22:00', '22:30', '23:00', '23:30',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.schedule != null) {
      _selectedDay = widget.schedule!.day;
      _selectedTime = widget.schedule!.time;
      _label = widget.schedule!.label;
      _audioFile = widget.schedule!.audioFile;
      _isActive = widget.schedule!.isActive;
      _timeController.text = widget.schedule!.time;
      _useCustomTime = !_presetTimes.contains(widget.schedule!.time);
    } else {
      _selectedDay = _days.first;
      _selectedTime = '07:00';
      _label = '';
      _audioFile = 'default_bell.mp3';
      _isActive = true;
      _timeController.text = '07:00';
      _useCustomTime = false;
    }
  }

  @override
  void dispose() {
    _timeController.dispose();
    _audioService.dispose();
    super.dispose();
  }

  @override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      title: Text(widget.schedule == null ? 'Tambah Jadwal' : 'Edit Jadwal'),
      actions: [
        if (widget.schedule != null)
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: _confirmDelete,
          ),
      ],
    ),
    body: SingleChildScrollView(  // <-- TAMBAHKAN INI!
      padding: const EdgeInsets.all(24.0),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            // ============ PILIH HARI ============
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'Hari',
                border: OutlineInputBorder(),
              ),
              value: _selectedDay,
              items: _days.map((day) {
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
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Pilih hari';
                }
                return null;
              },
            ),
            
            const SizedBox(height: 16),
            
            // ============ PILIH JAM ============
            Card(
              color: Colors.grey[850],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '🕐 Pengaturan Jam',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    Row(
                      children: [
                        Expanded(
                          child: RadioListTile<bool>(
                            title: const Text('Preset Jam'),
                            value: false,
                            groupValue: _useCustomTime,
                            onChanged: (value) {
                              setState(() {
                                _useCustomTime = false;
                                _selectedTime = _presetTimes.first;
                                _timeController.text = _selectedTime;
                              });
                            },
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                        Expanded(
                          child: RadioListTile<bool>(
                            title: const Text('Custom Jam'),
                            value: true,
                            groupValue: _useCustomTime,
                            onChanged: (value) {
                              setState(() {
                                _useCustomTime = true;
                              });
                            },
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 8),
                    
                    if (!_useCustomTime)
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                          labelText: 'Pilih Jam',
                          border: OutlineInputBorder(),
                        ),
                        value: _selectedTime,
                        items: _presetTimes.map((time) {
                          return DropdownMenuItem(
                            value: time,
                            child: Text(time),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedTime = value!;
                            _timeController.text = _selectedTime;
                          });
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Pilih jam';
                          }
                          return null;
                        },
                      ),
                    
                    if (_useCustomTime)
                      TextFormField(
                        controller: _timeController,
                        decoration: const InputDecoration(
                          labelText: 'Masukkan Jam (format: HH:MM)',
                          hintText: 'Contoh: 07:30 atau 13:45',
                          border: OutlineInputBorder(),
                          suffixIcon: Icon(Icons.access_time),
                        ),
                        onChanged: (value) {
                          _selectedTime = value;
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Masukkan jam';
                          }
                          final RegExp timeRegex = RegExp(r'^([0-1]?[0-9]|2[0-3]):[0-5][0-9]$');
                          if (!timeRegex.hasMatch(value)) {
                            return 'Format harus HH:MM (contoh: 07:30)';
                          }
                          return null;
                        },
                      ),
                    
                    const SizedBox(height: 8),
                    Text(
                      '💡 Format: HH:MM (24 jam)',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // ============ INPUT LABEL ============
            TextFormField(
              decoration: const InputDecoration(
                labelText: 'Kegiatan (contoh: Jam ke 1)',
                border: OutlineInputBorder(),
              ),
              initialValue: _label,
              onChanged: (value) {
                _label = value;
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Masukkan nama kegiatan';
                }
                return null;
              },
            ),
            
            const SizedBox(height: 16),
            
            // ============ AUDIO FILE (DENGAN PREVIEW) ============
            Card(
              color: Colors.grey[850],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '🔊 File Audio',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    // Input Nama File
                    TextFormField(
                      decoration: const InputDecoration(
                        labelText: 'Nama File Audio',
                        hintText: 'contoh: bel_1.mp3',
                        border: OutlineInputBorder(),
                        suffixIcon: Icon(Icons.audiotrack),
                      ),
                      initialValue: _audioFile,
                      onChanged: (value) {
                        _audioFile = value;
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Masukkan nama file audio';
                        }
                        return null;
                      },
                    ),
                    
                    const SizedBox(height: 12),
                    
                    // Tombol Pilih File & Preview
                    Row(
                      children: [
                        // Tombol Pilih File
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickAudioFile,
                            icon: const Icon(Icons.folder_open),
                            label: const Text('Pilih File Audio'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        
                        // Tombol Preview Audio
                        ElevatedButton.icon(
                          onPressed: _previewAudio,
                          icon: Icon(
                            _isAudioPlaying ? Icons.stop : Icons.play_arrow,
                          ),
                          label: Text(
                            _isAudioPlaying ? 'Stop' : 'Preview',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isAudioPlaying ? Colors.red : Colors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 8),
                    
                    // Visual feedback audio
                    if (_isAudioPlaying)
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.music_note, color: Colors.green),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '🔊 Memutar: $_audioFile',
                                style: const TextStyle(color: Colors.green),
                              ),
                            ),
                            // Animasi bar
                            ...List.generate(5, (index) {
                              return Container(
                                margin: const EdgeInsets.symmetric(horizontal: 1),
                                width: 4,
                                height: 8 + (index * 4),
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                                child: const SizedBox(),
                              );
                            }),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // ============ CHECKBOX ACTIVE ============
            CheckboxListTile(
              title: const Text('Aktif'),
              value: _isActive,
              onChanged: (value) {
                setState(() {
                  _isActive = value!;
                });
              },
              controlAffinity: ListTileControlAffinity.leading,
            ),
            
            const SizedBox(height: 24), // Spacer
        
            // ============ TOMBOL SIMPAN ============
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _saveSchedule,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                child: Text(
                  widget.schedule == null ? 'Tambah Jadwal' : 'Simpan Perubahan',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
            
            const SizedBox(height: 16), // Bottom padding
          ],
        ),
      ),
    ),
  );
}

  // ============ AUDIO METHODS ============
  
  Future<void> _pickAudioFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
      );
      
      if (result != null) {
        String fileName = result.files.single.name;
        String filePath = result.files.single.path!;
        
        setState(() {
          _audioFile = fileName;
        });
        
        // Test play file yang dipilih
        await _audioService.playFile(filePath);
        setState(() {
          _isAudioPlaying = true;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('✅ File dipilih: $fileName')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Gagal pilih file: $e')),
      );
    }
  }

  Future<void> _previewAudio() async {
    if (_isAudioPlaying) {
      // Stop audio
      await _audioService.stop();
      setState(() {
        _isAudioPlaying = false;
      });
    } else {
      // Play audio
      try {
        // Coba play dari assets
        await _audioService.play(_audioFile);
        setState(() {
          _isAudioPlaying = true;
        });
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Gagal preview audio: $e')),
        );
      }
    }
  }

  // ============ SAVE & DELETE ============

  void _saveSchedule() async {
    if (_formKey.currentState!.validate()) {
      try {
        final provider = Provider.of<ScheduleProvider>(context, listen: false);
        
        if (_useCustomTime) {
          _selectedTime = _timeController.text.trim();
        }
        
        var schedule = ScheduleModel(
          id: widget.schedule?.id,
          day: _selectedDay,
          time: _selectedTime,
          label: _label,
          audioFile: _audioFile,
          isActive: _isActive,
        );
        
        if (widget.schedule == null) {
          await provider.addSchedule(schedule);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ Jadwal berhasil ditambahkan!')),
          );
        } else {
          await provider.updateSchedule(schedule);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ Jadwal berhasil diupdate!')),
          );
        }
        
        // Stop audio sebelum keluar
        await _audioService.stop();
        Navigator.pop(context);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Error: $e')),
        );
      }
    }
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Jadwal?'),
        content: Text('Yakin ingin menghapus "${widget.schedule?.label}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              final provider = Provider.of<ScheduleProvider>(context, listen: false);
              await provider.deleteSchedule(widget.schedule!.id!);
              await _audioService.stop();
              Navigator.pop(context);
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