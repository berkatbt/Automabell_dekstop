import 'package:flutter/material.dart';
import '../models/schedule_model.dart';

class ScheduleTable extends StatelessWidget {
  final List<ScheduleModel> schedules;
  final String currentDay;
  
  const ScheduleTable({
    super.key,
    required this.schedules,
    required this.currentDay,
  });

  @override
  Widget build(BuildContext context) {
    // Filter jadwal hari ini
    var todaySchedules = schedules
        .where((s) => s.day == currentDay && s.isActive)
        .toList();
    
    if (todaySchedules.isEmpty) {
      return const Center(
        child: Text(
          'Tidak ada jadwal untuk hari ini',
          style: TextStyle(fontSize: 16, color: Colors.grey),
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
        ],
        rows: todaySchedules.map((schedule) {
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
            ],
          );
        }).toList(),
      ),
    );
  }
}