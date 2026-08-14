import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/schedule_provider.dart';
import '../core/theme.dart';

/// Aksen merah konsisten dengan dashboard (maroon brand automaBELL).
const Color _accent = Palette.primary; // 0xFF8E1616

class ExportImportScreen extends StatefulWidget {
  const ExportImportScreen({super.key});

  @override
  State<ExportImportScreen> createState() => _ExportImportScreenState();
}

class _ExportImportScreenState extends State<ExportImportScreen> {
  bool _isLoading = false;
  String _message = '';

  Future<void> _exportData() async {
    setState(() {
      _isLoading = true;
      _message = '';
    });

    final provider = Provider.of<ScheduleProvider>(context, listen: false);
    final result = await provider.exportSchedules();

    setState(() {
      _isLoading = false;
      if (result != null) {
        _message = '✅ Data berhasil diexport ke:\n$result';
      } else {
        _message = '⚠️ Export dibatalkan atau gagal.';
      }
    });
  }

  Future<void> _importData() async {
    setState(() {
      _isLoading = true;
      _message = '';
    });

    final provider = Provider.of<ScheduleProvider>(context, listen: false);
    final count = await provider.importSchedules();

    setState(() {
      _isLoading = false;
      if (count > 0) {
        _message = '✅ Berhasil import $count jadwal!';
      } else if (count == -1) {
        _message = '⚠️ Import dibatalkan.';
      } else if (count == -2) {
        _message = '❌ File tidak ditemukan.';
      } else {
        _message = '❌ Gagal import data. Periksa format file.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('💾 Export / Import Data'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '📦 Backup & Restore Jadwal',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Export: Simpan semua jadwal ke file JSON.\n'
                      'Import: Muat jadwal dari file JSON backup.',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Tombol Export
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _exportData,
                icon: const Icon(Icons.download),
                label: const Text(
                  'Export Data',
                  style: TextStyle(fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accent,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Tombol Import
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _importData,
                icon: const Icon(Icons.upload),
                label: const Text(
                  'Import Data',
                  style: TextStyle(fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accent,
                  foregroundColor: Colors.white,
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Status
            if (_isLoading)
              const Center(child: CircularProgressIndicator()),
            if (_message.isNotEmpty)
              Card(
                color: _message.contains('✅')
                    ? Colors.green.withValues(alpha: 0.2)
                    : _message.contains('❌')
                        ? Colors.red.withValues(alpha: 0.2)
                        : Colors.orange.withValues(alpha: 0.2),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Text(
                    _message,
                    style: TextStyle(
                      color: _message.contains('✅')
                          ? Colors.green
                          : _message.contains('❌')
                              ? Colors.red
                              : Colors.orange,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}