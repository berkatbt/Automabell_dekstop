import 'package:audioplayers/audioplayers.dart';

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
  
  // Play audio dari asset
  Future<void> play(String fileName) async {
    try {
      await _player.stop();
      _isPlaying = true;
      _currentFile = fileName;
      
      try {
        await _player.play(AssetSource('audio/$fileName'));
        print('🔊 Playing: audio/$fileName');
      } catch (e) {
        // Fallback ke default
        print('⚠️ File not found, trying default...');
        await _player.play(AssetSource('audio/default_bell.mp3'));
        _currentFile = 'default_bell.mp3';
      }
      
      _player.onPlayerComplete.listen((event) {
        _isPlaying = false;
        _currentFile = null;
      });
      
    } catch (e) {
      print('❌ Audio error: $e');
      _isPlaying = false;
      _currentFile = null;
    }
  }
  
  // Play file dari path lokal (hasil file picker)
  Future<void> playFile(String filePath) async {
    try {
      await _player.stop();
      _isPlaying = true;
      _currentFile = filePath;
      
      await _player.play(DeviceFileSource(filePath));
      
      _player.onPlayerComplete.listen((event) {
        _isPlaying = false;
        _currentFile = null;
      });
      
    } catch (e) {
      print('❌ Play file error: $e');
      _isPlaying = false;
      _currentFile = null;
    }
  }
  
  Future<void> stop() async {
    try {
      await _player.stop();
      _isPlaying = false;
      _currentFile = null;
    } catch (e) {
      print('❌ Stop error: $e');
    }
  }
  
  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 1.0);
    await _player.setVolume(_volume);
  }
  
  void dispose() {
    try {
      _player.dispose();
    } catch (e) {
      print('❌ Dispose error: $e');
    }
  }
}