import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:desktop_drop/desktop_drop.dart';  // <-- Tambahkan!
import '../core/theme.dart';

/// Aksen merah konsisten dengan dashboard (maroon brand automaBELL).
const Color _accent = Palette.primary; // 0xFF8E1616
const Color _accentDark = Palette.primaryDark; // 0xFF6E0F0F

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

  // Drag & Drop
  bool _isDragging = false;

  // Daftar audio yang tersedia
  List<String> _audioFiles = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAudioFiles();
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  // ============ LOAD DAFTAR AUDIO ============
  Future<void> _loadAudioFiles() async {
    setState(() => _isLoading = true);
    List<String> files = [];

    try {
      final dir = await getApplicationSupportDirectory();
      final audioFolder = Directory('${dir.path}/audio');
      if (await audioFolder.exists()) {
        final fileList = audioFolder
            .listSync()
            .where((file) =>
                file is File &&
                (file.path.endsWith('.mp3') ||
                    file.path.endsWith('.wav') ||
                    file.path.endsWith('.aac')))
            .map((file) => file.path.split('\\').last)
            .toList();
        files.addAll(fileList);
      }
    } catch (e) {
      print('Error loading AppData audio: $e');
    }

    if (files.isEmpty) {
      files.addAll([
        'audio-default.mp3',
        'bel_1.mp3',
        'bel_2.mp3',
        'bel_3.mp3',
        'bel_4.mp3',
        'istirahat.mp3',
        'default_bell.mp3',
      ]);
    }

    files = files.toSet().toList();
    files.sort();

    setState(() {
      _audioFiles = files;
      _isLoading = false;
    });
  }

  // ============ PILIH FILE ============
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
        await _previewAudio();
      }
    } catch (e) {
      setState(() => _uploadStatus = '❌ Gagal pilih file: $e');
    }
  }

  // ============ HANDLE DROP ============
  Future<void> _onDrop(DropDoneDetails details) async {
    final files = details.files;
    if (files.isEmpty) return;

    final file = files.first;
    final filePath = file.path;
    final fileName = file.name;

    if (!_isAudioFile(filePath)) {
      setState(() => _uploadStatus = '⚠️ File bukan audio yang didukung!');
      return;
    }

    setState(() {
      _selectedFilePath = filePath;
      _selectedFileName = fileName;
      _uploadStatus = '📂 File di-drop: $fileName';
    });

    await _previewAudio();
  }

  bool _isAudioFile(String path) {
    return path.endsWith('.mp3') ||
        path.endsWith('.wav') ||
        path.endsWith('.aac') ||
        path.endsWith('.m4a') ||
        path.endsWith('.flac');
  }

  // ============ PREVIEW ============
  Future<void> _previewAudio() async {
    if (_selectedFilePath == null) return;

    try {
      if (_isPlaying) {
        await _audioPlayer.stop();
        setState(() => _isPlaying = false);
        return;
      }

      await _audioPlayer.play(DeviceFileSource(_selectedFilePath!));
      setState(() => _isPlaying = true);

      _audioPlayer.onPlayerComplete.listen((event) {
        setState(() => _isPlaying = false);
      });
    } catch (e) {
      String errorMsg = '❌ Gagal preview: Format audio tidak didukung!';
      if (e.toString().contains('MediaEngine error')) {
        errorMsg = '❌ Format audio tidak didukung. Gunakan MP3 standar (128-320kbps).';
      }
      setState(() {
        _uploadStatus = errorMsg;
        _isPlaying = false;
      });
    }
  }

  // ============ UPLOAD ============
  Future<void> _uploadAudio() async {
    if (_selectedFilePath == null) {
      setState(() => _uploadStatus = '⚠️ Pilih file audio terlebih dahulu!');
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

      final dir = await getApplicationSupportDirectory();
      String audioFolderPath = '${dir.path}/audio';
      final audioDir = Directory(audioFolderPath);
      if (!await audioDir.exists()) {
        await audioDir.create(recursive: true);
      }

      String destinationPath = '$audioFolderPath/$_selectedFileName';
      File destinationFile = File(destinationPath);

      int counter = 1;
      while (await destinationFile.exists()) {
        String name = _selectedFileName!.split('.').first;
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

      await _loadAudioFiles();

      ScaffoldMessenger.of(context).showSnackBar(                      SnackBar(
                        content: const Text('✅ File berhasil diupload!'),
                        backgroundColor: _accent,
                      ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      setState(() {
        _isUploading = false;
        _uploadStatus = '❌ Gagal upload: $e';
      });
    }
  }

  // ============ PLAY AUDIO ============
  Future<void> _playAudio(String fileName) async {
    try {
      if (_isPlaying) {
        await _audioPlayer.stop();
        setState(() => _isPlaying = false);
        return;
      }

      await _audioPlayer.play(DeviceFileSource(
          '${(await getApplicationSupportDirectory()).path}/audio/$fileName'));
      setState(() => _isPlaying = true);
      _audioPlayer.onPlayerComplete.listen((event) {
        setState(() => _isPlaying = false);
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Gagal memutar: $e'), backgroundColor: Colors.red),
      );
    }
  }

  // ============ DELETE AUDIO ============
  Future<void> _deleteAudio(String fileName) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Audio?'),
        content: Text('Yakin ingin menghapus file "$fileName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              try {
                final dir = await getApplicationSupportDirectory();
                final filePath = '${dir.path}/audio/$fileName';
                final file = File(filePath);
                if (await file.exists()) {
                  await file.delete();
                }
                await _loadAudioFiles();
                Navigator.pop(context);
                Navigator.pop(context, true);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('🗑️ File berhasil dihapus!'), backgroundColor: Colors.orange),
                );
              } catch (e) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('❌ Gagal hapus: $e'), backgroundColor: Colors.red),
                );
              }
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('📤 Upload Sound'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadAudioFiles),
        ],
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
                        Icon(Icons.info, color: _accent),
                        SizedBox(width: 8),
                        Text('Upload Audio', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '📂 Drag & drop file audio ke area di bawah, atau klik tombol "Pilih File".\n'
                      '⚠️ Format yang didukung: MP3, WAV, OGG, FLAC (MP3 disarankan)',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ============ DROP AREA ============
            DropTarget(
              onDragEntered: (details) => setState(() => _isDragging = true),
              onDragExited: (details) => setState(() => _isDragging = false),
              onDragDone: _onDrop,
              child: Container(
                width: double.infinity,
                height: 120,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: _isDragging ? _accent : Colors.grey.shade600,
                    width: _isDragging ? 3 : 2,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  color: _isDragging ? _accent.withValues(alpha: 0.1) : Colors.transparent,
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _isDragging ? Icons.file_download : Icons.cloud_upload,
                        size: 40,
                        color: _isDragging ? _accent : Colors.grey,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isDragging
                            ? 'Lepaskan file di sini'
                            : '📂 Drag & drop audio di sini\natau klik tombol di bawah',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _isDragging ? _accent : Colors.grey,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ============ TOMBOL PILIH FILE ============
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isUploading ? null : _pickAudioFile,
                icon: const Icon(Icons.folder_open),
                label: const Text('Pilih File Audio', style: TextStyle(fontSize: 16)),
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
              ),
            ),

            const SizedBox(height: 16),

            // ============ INFO FILE TERPILIH ============
            if (_selectedFileName != null)
              Card(
                color: Colors.grey[50],
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      Icon(Icons.audiotrack, color: _accent),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('File terpilih:', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                            Text(_selectedFileName!, style: const TextStyle(fontWeight: FontWeight.bold)),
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
                          setState(() => _isPlaying = false);
                        },
                        icon: const Icon(Icons.close, color: Colors.red),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 16),

            // ============ TOMBOL UPLOAD ============
            if (_selectedFileName != null)
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _previewAudio,
                      icon: Icon(_isPlaying ? Icons.stop : Icons.play_arrow),
                      label: Text(_isPlaying ? 'Stop Preview' : 'Preview'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isPlaying ? _accentDark : _accent,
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
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.upload),
                      label: Text(_isUploading ? 'Uploading...' : 'Upload'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accent,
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
                    ? Colors.green.withValues(alpha: 0.2)
                    : _uploadStatus.contains('❌')
                        ? Colors.red.withValues(alpha: 0.2)
                        : Colors.orange.withValues(alpha: 0.2),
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
                      Expanded(child: Text(_uploadStatus)),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 16),

            // ============ DAFTAR AUDIO ============
            const Text('📋 Daftar Audio Tersedia', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),

            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _audioFiles.isEmpty
                      ? const Center(child: Text('Belum ada file audio', style: TextStyle(color: Colors.grey)))
                      : ListView.builder(
                          itemCount: _audioFiles.length,
                          itemBuilder: (context, index) {
                            final fileName = _audioFiles[index];
                            return Card(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              child: ListTile(
                                leading: Icon(Icons.audiotrack, color: _accent),
                                title: Text(fileName, maxLines: 1, overflow: TextOverflow.ellipsis),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(Icons.play_arrow, color: _accent),
                                      onPressed: () => _playAudio(fileName),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete, color: Colors.red),
                                      onPressed: () => _deleteAudio(fileName),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}