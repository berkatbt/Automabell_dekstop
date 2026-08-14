import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart';

class AudioService {
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;
  double _volume = 0.8;
  String? _currentFile;

  bool get isPlaying => _isPlaying;
  double get volume => _volume;
  String? get currentFile => _currentFile;

  AudioService() {
    _player.setVolume(_volume);
  }

  // ============ CEK FILE DI AppData ============
  Future<String?> _getLocalAudioPath(String fileName) async {
    try {
      final dir = await getApplicationSupportDirectory();
      final filePath = '${dir.path}/audio/$fileName';
      if (File(filePath).existsSync()) {
        return filePath;
      }
      return null;
    } catch (e) {
      if (kDebugMode) print('Error getting local audio path: $e');
      return null;
    }
  }

  // ============ PLAY AUDIO (Otomatis cari di AppData lalu Assets) ============
  Future<void> play(String fileName) async {
    try {
      await _stopPlayerSafely();
      _isPlaying = true;
      _currentFile = fileName;

      // 1. COBA DARI AppData
      String? localPath = await _getLocalAudioPath(fileName);
      if (localPath != null) {
        await _player.play(DeviceFileSource(localPath));
        if (kDebugMode) print('🔊 Playing from AppData: $localPath');
      } else {
        // 2. FALLBACK KE ASSETS
        try {
          await _player.play(AssetSource('audio/$fileName'));
          if (kDebugMode) print('🔊 Playing from assets: audio/$fileName');
        } catch (e) {
          // 3. FALLBACK KE DEFAULT
          if (kDebugMode) print('⚠️ File not found, trying defaults...');
          await _tryFallbackAudio();
        }
      }

      _player.onPlayerComplete.listen((event) {
        _isPlaying = false;
        _currentFile = null;
      });

    } catch (e) {
      if (kDebugMode) print('❌ Audio error: $e');
      _isPlaying = false;
      _currentFile = null;
    }
  }

  // ============ FALLBACK KE BEBERAPA DEFAULT ============
  Future<void> _tryFallbackAudio() async {
    List<String> fallbacks = [
      'audio-default.mp3',
      'default_bell.mp3',
      'default.mp3',
      'bel_1.mp3',
    ];

    for (var fallback in fallbacks) {
      try {
        // Coba dari AppData dulu
        String? localPath = await _getLocalAudioPath(fallback);
        if (localPath != null) {
          await _player.play(DeviceFileSource(localPath));
          _currentFile = fallback;
          if (kDebugMode) print('🔊 Fallback from AppData: $fallback');
          return;
        }

        // Coba dari Assets
        await _player.play(AssetSource('audio/$fallback'));
        _currentFile = fallback;
        if (kDebugMode) print('🔊 Fallback from assets: $fallback');
        return;
      } catch (e) {
        // Lanjut ke fallback berikutnya
      }
    }

    // Kalau semua gagal
    throw Exception('No audio file found');
  }

  // ============ PLAY FILE LOKAL (Manual) ============
  Future<void> playFile(String filePath) async {
    try {
      await _stopPlayerSafely();
      _isPlaying = true;
      _currentFile = filePath;

      await _player.play(DeviceFileSource(filePath));

      _player.onPlayerComplete.listen((event) {
        _isPlaying = false;
        _currentFile = null;
      });

    } catch (e) {
      if (kDebugMode) print('❌ Play file error: $e');
      _isPlaying = false;
      _currentFile = null;
    }
  }

  // ============ DURASI FILE ============
  /// Durasi file audio dari AppData lalu assets (fallback default).
  /// Mengembalikan null jika tidak dapat ditentukan.
  Future<Duration?> getDuration(String fileName) async {
    try {
      // 1. COBA DARI AppData
      String? localPath = await _getLocalAudioPath(fileName);
      if (localPath != null) {
        final d = await _readDuration(DeviceFileSource(localPath));
        if (d != null && d > Duration.zero) return d;
      }
      // 2. COBA DARI ASSETS
      try {
        final d = await _readDuration(AssetSource('audio/$fileName'));
        if (d != null && d > Duration.zero) return d;
      } catch (e) {
        if (kDebugMode) print('Asset duration error: $e');
      }
      // 3. FALLBACK KE DEFAULT
      for (var fallback in ['audio-default.mp3', 'default_bell.mp3', 'default.mp3', 'bel_1.mp3']) {
        try {
          final d = await _readDuration(AssetSource('audio/$fallback'));
          if (d != null && d > Duration.zero) return d;
        } catch (e) {
          // Lanjut ke fallback berikutnya
        }
      }
    } catch (e) {
      if (kDebugMode) print('Error getting duration: $e');
    }
    return null;
  }

  /// Durasi file audio lokal (hasil file picker).
  Future<Duration?> getFileDuration(String filePath) async {
    try {
      final d = await _readDuration(DeviceFileSource(filePath));
      return (d != null && d > Duration.zero) ? d : null;
    } catch (e) {
      if (kDebugMode) print('Error getting file duration: $e');
      return null;
    }
  }

  Future<Duration?> _readDuration(Source source) async {
    await _player.setSource(source);
    return _player.getDuration();
  }

  // ============ STOP ============
  Future<void> stop() async {
    await _stopPlayerSafely();
  }

  Future<void> _stopPlayerSafely() async {
    try {
      await _player.stop();
      _isPlaying = false;
      _currentFile = null;
    } catch (e) {
      if (kDebugMode) print('❌ Stop error: $e');
    }
  }

  // ============ VOLUME ============
  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 1.0);
    try {
      await _player.setVolume(_volume);
    } catch (e) {
      if (kDebugMode) print('❌ Volume error: $e');
    }
  }

  // ============ DISPOSE ============
  void dispose() {
    try {
      _player.dispose();
    } catch (e) {
      if (kDebugMode) print('❌ Dispose error: $e');
    }
  }
}