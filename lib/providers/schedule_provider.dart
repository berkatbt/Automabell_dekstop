import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/schedule_model.dart';
import '../models/settings_model.dart';  
import '../core/databases/database_helper.dart';
import '../core/services/audio_service.dart';
import '../core/utils/time_utils.dart';

class ScheduleProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();
  final AudioService _audio = AudioService();
  
  List<ScheduleModel> _schedules = [];
  List<ScheduleModel> get schedules => _schedules;
  
  bool _isSystemOn = true;
  bool get isSystemOn => _isSystemOn;

  bool _isDataLoaded = false;
  bool get isDataLoaded => _isDataLoaded;
  
  String _currentMode = 'normal';
  String get currentMode => _currentMode;
  
  Map<String, bool> _triggeredMap = {};
  Timer? _timer;
  
  ScheduleProvider() {
    loadData();
    startTimer();
  }
  
  // ============ LOAD DATA ============
  Future<void> loadData() async {
    await _refreshData();
  }

  Future<void> _refreshData() async {
    try {
      _schedules = await _db.getAllSchedules();
      var settings = await _db.getSettings();
      if (settings != null) {
        _isSystemOn = settings.isSystemOn;
        _currentMode = settings.currentMode;
      }
      _isDataLoaded = true;
      notifyListeners();
    } catch (e) {
      print('Error loading data: $e');
    }
  }

  Future<void> refreshData() async {
    await _refreshData();
  }
  
  // ============ TIMER ============
  void startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _checkSchedule();
    });
  }
  
  Future<void> _checkSchedule() async {
    if (!_isSystemOn) return;
    if (_currentMode == 'ujian' || _currentMode == 'libur') return;
    
    DateTime now = DateTime.now();
    String today = TimeUtils.getDayName(now.weekday);
    
    var todaySchedules = _schedules
        .where((s) => s.day == today && s.isActive)
        .toList();
    
    for (var schedule in todaySchedules) {
      if (TimeUtils.isTimeMatch(now, schedule.time)) {
        String key = '${schedule.id}_${now.toIso8601String().substring(0, 16)}';
        if (_triggeredMap.containsKey(key)) continue;
        
        _triggeredMap[key] = true;
        await _triggerBell(schedule);
        
        Future.delayed(const Duration(minutes: 1), () {
          _triggeredMap.remove(key);
        });
      }
    }
  }
  
  Future<void> _triggerBell(ScheduleModel schedule) async {
    try {
      var updatedSchedule = ScheduleModel(
        id: schedule.id,
        day: schedule.day,
        time: schedule.time,
        label: schedule.label,
        audioFile: schedule.audioFile,
        isActive: schedule.isActive,
        isTriggered: true,
        mode: schedule.mode,
      );
      await _db.updateSchedule(updatedSchedule);
      
      int index = _schedules.indexWhere((s) => s.id == schedule.id);
      if (index != -1) {
        _schedules[index] = updatedSchedule;
      }
      
      await _audio.play(schedule.audioFile);
      
      await _db.addLog(
        'Bel berbunyi',
        details: '${schedule.label} pada ${schedule.time}',
      );
      
      notifyListeners();
      
    } catch (e) {
      print('Trigger bell error: $e');
      await _db.addLog(
        'Error trigger bel',
        details: e.toString(),
        type: 'error',
      );
    }
  }
  
  // ============ EMERGENCY STOP ============
  Future<void> emergencyStop() async {
    await _audio.stop();
    await _db.addLog('Emergency Stop', type: 'warning');
    notifyListeners();
  }
  
  // ============ CRUD ============
  Future<void> addSchedule(ScheduleModel schedule) async {
    bool duplicate = _schedules.any((s) =>
        s.day == schedule.day &&
        s.time == schedule.time &&
        s.id != schedule.id
    );
    
    if (duplicate) {
      throw Exception('Jadwal sudah ada di jam tersebut!');
    }
    
    int id = await _db.insertSchedule(schedule);
    var newSchedule = ScheduleModel(
      id: id,
      day: schedule.day,
      time: schedule.time,
      label: schedule.label,
      audioFile: schedule.audioFile,
    );
    _schedules.add(newSchedule);
    await _db.addLog('Jadwal ditambahkan', details: schedule.label);
    notifyListeners();
  }
  
  Future<void> updateSchedule(ScheduleModel schedule) async {
    await _db.updateSchedule(schedule);
    int index = _schedules.indexWhere((s) => s.id == schedule.id);
    if (index != -1) {
      _schedules[index] = schedule;
    }
    await _db.addLog('Jadwal diupdate', details: schedule.label);
    notifyListeners();
  }
  
  Future<void> deleteSchedule(int id) async {
    var schedule = _schedules.firstWhere((s) => s.id == id);
    await _db.deleteSchedule(id);
    _schedules.removeWhere((s) => s.id == id);
    await _db.addLog('Jadwal dihapus', details: schedule.label);
    notifyListeners();
  }
  
  // ============ TOGGLE SYSTEM ============
  Future<void> toggleSystem() async {
    _isSystemOn = !_isSystemOn;
    var settings = await _db.getSettings();
    if (settings != null) {
      var newSettings = SettingsModel(
        isSystemOn: _isSystemOn,
        currentMode: settings.currentMode,
        volume: settings.volume,
        darkMode: settings.darkMode,
        defaultSound: settings.defaultSound,
      );
      await _db.updateSettings(newSettings);
    }
    await _db.addLog(
      'Sistem ${_isSystemOn ? "ON" : "OFF"}',
      type: _isSystemOn ? 'info' : 'warning',
    );
    notifyListeners();
  }

  Future<void> toggleSystemOn() async {
    _isSystemOn = true;
    var settings = await _db.getSettings();
    if (settings != null) {
      var newSettings = SettingsModel(
        isSystemOn: true,
        currentMode: _currentMode,
        volume: settings.volume,
        darkMode: settings.darkMode,
        defaultSound: settings.defaultSound,
      );
      await _db.updateSettings(newSettings);
    }
    await _db.addLog('Sistem ON', type: 'info');
    notifyListeners();
  }

  Future<void> toggleSystemOff() async {
    _isSystemOn = false;
    var settings = await _db.getSettings();
    if (settings != null) {
      var newSettings = SettingsModel(
        isSystemOn: false,
        currentMode: _currentMode,
        volume: settings.volume,
        darkMode: settings.darkMode,
        defaultSound: settings.defaultSound,
      );
      await _db.updateSettings(newSettings);
    }
    await _db.addLog('Sistem OFF', type: 'warning');
    notifyListeners();
  }
  
  // ============ SET MODE ============
  Future<void> setMode(String mode) async {
    _currentMode = mode;
    if (mode == 'libur') {
      _isSystemOn = false;
    } else {
      _isSystemOn = true;
    }
    
    var settings = await _db.getSettings();
    if (settings != null) {
      var newSettings = SettingsModel(
        isSystemOn: _isSystemOn,
        currentMode: mode,
        volume: settings.volume,
        darkMode: settings.darkMode,
        defaultSound: settings.defaultSound,
      );
      await _db.updateSettings(newSettings);
    }
    
    await _db.addLog('Mode diubah menjadi $mode', type: 'info');
    notifyListeners();
  }
  
  // ============ FILTER ============
  List<ScheduleModel> getSchedulesByDay(String day) {
    return _schedules
        .where((s) => s.day == day && s.isActive)
        .toList()
      ..sort((a, b) => a.time.compareTo(b.time));
  }

  List<String> getAllDays() {
    const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    return days;
  }
  
  // ============ RESET TRIGGER ============
  Future<void> resetTriggerForToday() async {
    String today = TimeUtils.getDayName(DateTime.now().weekday);
    var todaySchedules = _schedules.where((s) => s.day == today).toList();
    
    for (var schedule in todaySchedules) {
      if (schedule.isTriggered) {
        var updated = ScheduleModel(
          id: schedule.id,
          day: schedule.day,
          time: schedule.time,
          label: schedule.label,
          audioFile: schedule.audioFile,
          isActive: schedule.isActive,
          isTriggered: false,
          mode: schedule.mode,
        );
        await _db.updateSchedule(updated);
        int index = _schedules.indexWhere((s) => s.id == schedule.id);
        if (index != -1) {
          _schedules[index] = updated;
        }
      }
    }
    notifyListeners();
  }
  
  // ============ LOG ============
  Future<void> addLog(String event, {String? details, String type = 'info'}) async {
    await _db.addLog(event, details: details, type: type);
  }
  
  // ============ EXPORT DATA ============
  Future<String?> exportSchedules() async {
    try {
      final allSchedules = await _db.getAllSchedules();
      final jsonData = allSchedules.map((s) => s.toMap()).toList();
      final jsonString = jsonEncode(jsonData);
      
      String? outputFile = await FilePicker.platform.saveFile(
        dialogTitle: 'Simpan Data Jadwal',
        fileName: 'jadwal_backup_${DateTime.now().toIso8601String().substring(0,10)}.json',
      );
      
      if (outputFile == null) {
        return null;
      }
      
      final file = File(outputFile);
      await file.writeAsString(jsonString);
      
      await addLog('Export data berhasil', details: 'File: ${file.path}');
      return file.path;
    } catch (e) {
      print('Error exporting: $e');
      await addLog('Export gagal', details: e.toString(), type: 'error');
      return null;
    }
  }
  
  // ============ IMPORT DATA ============
  Future<int> importSchedules() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        dialogTitle: 'Pilih file backup jadwal',
      );
      
      if (result == null) {
        return -1;
      }
      
      final filePath = result.files.single.path;
      if (filePath == null) {
        return -2;
      }
      
      final file = File(filePath);
      final jsonString = await file.readAsString();
      final List<dynamic> jsonData = jsonDecode(jsonString);
      
      int successCount = 0;
      for (var data in jsonData) {
        try {
          final schedule = ScheduleModel.fromMap(data.cast<String, dynamic>());
          await _db.insertSchedule(schedule);
          successCount++;
        } catch (e) {
          print('Error importing schedule: $e');
        }
      }
      
      await _refreshData();
      await addLog('Import data berhasil', details: 'Jumlah: $successCount jadwal');
      return successCount;
    } catch (e) {
      print('Error importing: $e');
      await addLog('Import gagal', details: e.toString(), type: 'error');
      return -3;
    }
  }
  
  // ============ DISPOSE ============
  @override
  void dispose() {
    _timer?.cancel();
    _audio.dispose();
    super.dispose();
  }
}