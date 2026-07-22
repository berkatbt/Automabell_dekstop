import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:audioplayers/audioplayers.dart';

class UploadSoundScreen extends StatefulWidget {
  const UploadSoundScreen({super.key});

  @override
  State<UploadSoundScreen> createState() => _UploadSoundScreenState();
}

class _UploadSoundScreenState extends State<UploadSoundScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;
  String? _selectedFilePath;
  String? _selectedFileName;
  bool _isUploading = false;
  String _uploadStatus = '';

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _pickAudioFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
      );

      if (result != null) {
        setState(() {
          _selectedFilePath = result.files.single.path;
          _selectedFileName = result.files.single.name;
          _uploadStatus = '';
        });

        // Preview otomatis
        await _previewAudio();
      }
    } catch (e) {
      setState(() {
        _uploadStatus = '❌ Gagal pilih file: $e';
      });
    }
  }

  Future<void> _previewAudio() async {
    if (_selectedFilePath == null) return;

    try {
      if (_isPlaying) {
        await _audioPlayer.stop();
        setState(() {
          _isPlaying = false;
        });
        return;
      }

      await _audioPlayer.play(DeviceFileSource(_selectedFilePath!));
      setState(() {
        _isPlaying = true;
      });

      _audioPlayer.onPlayerComplete.listen((event) {
        setState(() {
          _isPlaying = false;
        });
      });
    } catch (e) {
      setState(() {
        _uploadStatus = '❌ Gagal preview: $e';
        _isPlaying = false;
      });
    }
  }

  Future<void> _uploadAudio() async {
  if (_selectedFilePath == null) {
    setState(() {
      _uploadStatus = '⚠️ Pilih file audio terlebih dahulu!';
    });
    return;
  }

  setState(() {
    _isUploading = true;
    _uploadStatus = '📤 Mengupload...';
  });

  try {
    File sourceFile = File(_selectedFilePath!);
    if (!await sourceFile.exists()) {
      throw Exception('File tidak ditemukan');
    }

    // ============ GUNAKAN AppData ============
    final dir = await getApplicationSupportDirectory();
    String audioFolderPath = '${dir.path}/audio';
    final audioDir = Directory(audioFolderPath);
    if (!await audioDir.exists()) {
      await audioDir.create(recursive: true);
    }

    String destinationPath = '$audioFolderPath/$_selectedFileName';
    File destinationFile = File(destinationPath);

    // Jika file sudah ada, tambahkan angka
    int counter = 1;
    while (await destinationFile.exists()) {
      String name = _selectedFileName!.split('.')[0];
      String ext = _selectedFileName!.split('.').last;
      String newName = '${name}_$counter.$ext';
      destinationPath = '$audioFolderPath/$newName';
      destinationFile = File(destinationPath);
      counter++;
    }

    await sourceFile.copy(destinationPath);

    setState(() {
      _isUploading = false;
      _uploadStatus = '✅ Berhasil upload: ${destinationPath.split('\\').last}';
      _selectedFilePath = null;
      _selectedFileName = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ File berhasil diupload ke: ${destinationPath.split('\\').last}'),
        backgroundColor: Colors.green,
      ),
    );

    // ============ REFRESH DAFTAR AUDIO DI DASHBOARD ============
    // Opsional: panggil method refresh dari provider

  } catch (e) {
    setState(() {
      _isUploading = false;
      _uploadStatus = '❌ Gagal upload: $e';
    });
  }
}
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('📤 Upload Sound'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ============ INSTRUKSI ============
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.info, color: Colors.blue),
                        SizedBox(width: 8),
                        Text(
                          'Upload Audio',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pilih file audio (.mp3, .wav, .aac) dari komputer Anda. '
                      'File akan otomatis tersimpan di folder assets/audio/',
                      style: TextStyle(color: Colors.grey[400]),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // ============ TOMBOL PILIH FILE ============
            Center(
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isUploading ? null : _pickAudioFile,
                  icon: const Icon(Icons.folder_open),
                  label: const Text(
                    'Pilih File Audio',
                    style: TextStyle(fontSize: 16),
                  ),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ============ INFO FILE ============
            if (_selectedFileName != null)
              Card(
                color: Colors.blueGrey[800],
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      const Icon(Icons.audiotrack, color: Colors.orange),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'File terpilih:',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[400],
                              ),
                            ),
                            Text(
                              _selectedFileName!,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          setState(() {
                            _selectedFilePath = null;
                            _selectedFileName = null;
                            _uploadStatus = '';
                          });
                          _audioPlayer.stop();
                          setState(() {
                            _isPlaying = false;
                          });
                        },
                        icon: const Icon(Icons.close, color: Colors.red),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 16),

            // ============ TOMBOL PREVIEW & UPLOAD ============
            if (_selectedFileName != null)
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _previewAudio,
                      icon: Icon(
                        _isPlaying ? Icons.stop : Icons.play_arrow,
                      ),
                      label: Text(
                        _isPlaying ? 'Stop Preview' : 'Preview',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isPlaying ? Colors.red : Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isUploading ? null : _uploadAudio,
                      icon: _isUploading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.upload),
                      label: Text(
                        _isUploading ? 'Uploading...' : 'Upload',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 16),

            // ============ STATUS ============
            if (_uploadStatus.isNotEmpty)
              Card(
                color: _uploadStatus.contains('✅')
                    ? Colors.green.withOpacity(0.2)
                    : _uploadStatus.contains('❌')
                        ? Colors.red.withOpacity(0.2)
                        : Colors.orange.withOpacity(0.2),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      Icon(
                        _uploadStatus.contains('✅')
                            ? Icons.check_circle
                            : _uploadStatus.contains('❌')
                                ? Icons.error
                                : Icons.warning,
                        color: _uploadStatus.contains('✅')
                            ? Colors.green
                            : _uploadStatus.contains('❌')
                                ? Colors.red
                                : Colors.orange,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _uploadStatus,
                          style: TextStyle(
                            color: _uploadStatus.contains('✅')
                                ? Colors.green
                                : _uploadStatus.contains('❌')
                                    ? Colors.red
                                    : Colors.orange,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            const Spacer(),

            // ============ INFO ============
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blueGrey[900],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 16, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'File akan tersimpan di assets/audio/ dan '
                      'langsung muncul di dropdown Bel Manual',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[400],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}