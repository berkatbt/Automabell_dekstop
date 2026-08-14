import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Mengambil daftar file audio (.mp3/.wav/.aac) dari AppData + assets.
/// Dipakai bersama oleh halaman Public (bunyikan manual) dan Dashboard.
Future<List<String>> getAudioFileList() async {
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
