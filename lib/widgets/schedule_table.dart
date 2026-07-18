import 'package:flutter/material.dart';
import '../models/schedule_model.dart';

class ScheduleTable extends StatelessWidget {
  final List<ScheduleModel> schedules;
  final String currentDay;
  final Function(ScheduleModel)? onEdit;
  final Function(ScheduleModel)? onDelete;

  const ScheduleTable({
    super.key,
    required this.schedules,
    required this.currentDay,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    if (schedules.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.schedule, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'Tidak ada jadwal untuk hari ini',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Klik + untuk menambah jadwal',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: DataTable(
        columnSpacing: 16,
        headingRowColor: MaterialStateProperty.all(Colors.blueGrey[800]),
        columns: const [
          DataColumn(label: Text('Jam', style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(label: Text('Kegiatan', style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(label: Text('Aksi', style: TextStyle(fontWeight: FontWeight.bold))),
        ],
        rows: schedules.map((schedule) {
          return DataRow(
            cells: [
              DataCell(Text(schedule.time)),
              DataCell(Text(schedule.label)),
              DataCell(
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: schedule.isTriggered ? Colors.green : Colors.grey[700],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    schedule.isTriggered ? '✓ Done' : 'Waiting',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
              DataCell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Tombol Edit
                    IconButton(
                      icon: const Icon(Icons.edit, size: 20, color: Colors.blue),
                      onPressed: () => onEdit?.call(schedule),
                      tooltip: 'Edit',
                      constraints: const BoxConstraints(
                        minWidth: 30,
                        minHeight: 30,
                      ),
                      padding: EdgeInsets.zero,
                    ),
                    // Tombol Hapus
                    IconButton(
                      icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                      onPressed: () => onDelete?.call(schedule),
                      tooltip: 'Hapus',
                      constraints: const BoxConstraints(
                        minWidth: 30,
                        minHeight: 30,
                      ),
                      padding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}