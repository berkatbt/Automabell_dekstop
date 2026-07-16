import 'package:audioplayers/audioplayers.dart';

class AudioService {
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;
  
  bool get isPlaying => _isPlaying;
  
  Future<void> play(String fileName) async {
    try {
      await _player.stop();
      _isPlaying = true;
      
      // Coba play file yang diminta
      try {
        await _player.play(AssetSource('audio/$fileName'));
        print('🔊 Playing: audio/$fileName');
      } catch (e) {
        // Kalau gagal, coba default
        print('⚠️ File not found, trying default...');
        await _player.play(AssetSource('audio/default_bell.mp3'));
      }
      
      _player.onPlayerComplete.listen((event) {
        _isPlaying = false;
      });
      
    } catch (e) {
      print('❌ Audio error: $e');
      _isPlaying = false;
      // Jangan rethrow biar aplikasi tetap jalan
    }
  }
  
  Future<void> stop() async {
    try {
      await _player.stop();
      _isPlaying = false;
    } catch (e) {
      print('❌ Stop error: $e');
    }
  }
  
  void dispose() {
    try {
      _player.dispose();
    } catch (e) {
      print('❌ Dispose error: $e');
    }
  }
}