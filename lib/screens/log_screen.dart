import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/databases/database_helper.dart';
import '../models/log_model.dart';

class LogScreen extends StatefulWidget {
  const LogScreen({super.key});

  @override
  State<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends State<LogScreen> {
  final DatabaseHelper _db = DatabaseHelper();
  List<LogModel> _logs = [];
  bool _isLoading = true;
  String _filterType = 'semua';

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    setState(() {
      _isLoading = true;
    });

    try {
      List<LogModel> logs;
      if (_filterType == 'semua') {
        logs = await _db.getLogs(limit: 200);
      } else {
        logs = await _db.getLogsByType(_filterType, limit: 200);
      }
      setState(() {
        _logs = logs;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading logs: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _clearLogs() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Semua Log?'),
        content: const Text('Yakin ingin menghapus semua riwayat log?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              await _db.clearLogs();
              Navigator.pop(context);
              _loadLogs();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('🗑️ Semua log dihapus!')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'error':
        return Colors.red;
      case 'warning':
        return Colors.orange;
      case 'info':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'error':
        return Icons.error;
      case 'warning':
        return Icons.warning;
      case 'info':
        return Icons.info;
      default:
        return Icons.circle;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('📋 Riwayat Aktivitas'),
        actions: [
          // Tombol Refresh
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadLogs,
          ),
          // Tombol Hapus Semua
          IconButton(
            icon: const Icon(Icons.delete_sweep, color: Colors.red),
            onPressed: _clearLogs,
          ),
        ],
      ),
      body: Column(
        children: [
          // ============ FILTER ============
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                const Text(
                  'Filter: ',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _filterType,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(value: 'semua', child: Text('📋 Semua')),
                      DropdownMenuItem(value: 'info', child: Text('ℹ️ Info')),
                      DropdownMenuItem(value: 'warning', child: Text('⚠️ Warning')),
                      DropdownMenuItem(value: 'error', child: Text('❌ Error')),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _filterType = value!;
                      });
                      _loadLogs();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Total: ${_logs.length}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),

          // ============ LIST LOG ============
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _logs.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.history, size: 64, color: Colors.grey),
                            SizedBox(height: 16),
                            Text(
                              'Belum ada aktivitas',
                              style: TextStyle(fontSize: 16, color: Colors.grey),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _logs.length,
                        itemBuilder: (context, index) {
                          final log = _logs[index];
                          final dateFormat = DateFormat('dd/MM HH:mm:ss');
                          final date = DateTime.parse(log.timestamp);

                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: _getTypeColor(log.type).withOpacity(0.2),
                                child: Icon(
                                  _getTypeIcon(log.type),
                                  color: _getTypeColor(log.type),
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                log.event,
                                style: const TextStyle(fontWeight: FontWeight.w500),
                              ),
                              subtitle: log.details != null && log.details!.isNotEmpty
                                  ? Text(
                                      log.details!,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    )
                                  : null,
                              trailing: Text(
                                dateFormat.format(date),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey[500],
                                ),
                              ),
                              isThreeLine: log.details != null && log.details!.isNotEmpty,
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}