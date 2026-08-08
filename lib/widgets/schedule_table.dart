import 'package:flutter/material.dart';
import '../models/schedule_model.dart';
import '../core/theme.dart';

class ScheduleTable extends StatelessWidget {
  final List<ScheduleModel> schedules;
  final DateTime now;
  final Function(ScheduleModel)? onEdit;
  final Function(ScheduleModel)? onDelete;
  final Function(ScheduleModel)? onPlay;

  const ScheduleTable({
    super.key,
    required this.schedules,
    required this.now,
    this.onEdit,
    this.onDelete,
    this.onPlay,
  });

  /// Parse waktu "HH:mm" menjadi DateTime hari ini.
  DateTime? _parse(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return DateTime(now.year, now.month, now.day, h, m);
  }

  /// Sudah lewat (akurasi menit, agar tidak berkedip di detik batas).
  bool _isPast(DateTime t) {
    final ref = now;
    return t.isBefore(DateTime(ref.year, ref.month, ref.day, ref.hour, ref.minute));
  }

  (String, Color, Color) _status(ScheduleModel s, String? nextTime) {
    final t = _parse(s.time);
    if (s.isTriggered || (t != null && _isPast(t))) {
      return ('COMPLETED', Palette.badgeDoneBg, Palette.badgeDoneFg);
    }
    if (s.time == nextTime) {
      return ('UP NEXT', Palette.primary, Colors.white);
    }
    return ('SCHEDULED', Palette.badgeScheduledBg, Palette.badgeScheduledFg);
  }

  Widget _badge(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          color: fg,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final showActions = onEdit != null || onDelete != null || onPlay != null;
    final sorted = [...schedules]..sort((a, b) => a.time.compareTo(b.time));

    // Waktu "up next" pertama (yang belum lewat).
    String? nextTime;
    for (final s in sorted) {
      final t = _parse(s.time);
      if (t != null && !_isPast(t)) {
        nextTime = s.time;
        break;
      }
    }

    if (schedules.isEmpty) {
      return SizedBox(
        height: 220,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.schedule, size: 56, color: Colors.grey.shade400),
              const SizedBox(height: 12),
              Text(
                'Tidak ada jadwal untuk hari ini',
                style: TextStyle(fontSize: 15, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 6),
              Text(
                'Klik "Tambah Jadwal" untuk membuat jadwal',
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade500),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
        columnSpacing: 24,
        horizontalMargin: 8,
        headingRowColor: const WidgetStatePropertyAll(Color(0xFFF1F3F7)),
        headingTextStyle: const TextStyle(
          color: Palette.textDark,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
        dataTextStyle: const TextStyle(color: Palette.textDark, fontSize: 13),
        columns: [
          const DataColumn(label: Text('No')),
          const DataColumn(label: Text('JAM')),
          const DataColumn(label: Text('JADWAL')),
          const DataColumn(label: Text('AUDIO')),
          const DataColumn(label: Text('STATUS')),
          if (showActions) const DataColumn(label: Text('ACTIONS'), numeric: true),
        ],
        rows: sorted.asMap().entries.map((entry) {
          final index = entry.key;
          final s = entry.value;
          final (statusLabel, statusBg, statusFg) = _status(s, nextTime);
          final isUpNext = s.time == nextTime;

          return DataRow(
            color: WidgetStatePropertyAll(isUpNext ? Palette.rowUpNext : Colors.transparent),
            cells: [
              DataCell(
                Text(
                  '${index + 1}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isUpNext ? Palette.primary : Colors.grey.shade600,
                  ),
                ),
              ),
              DataCell(
                Text(
                  s.time,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isUpNext ? Palette.primary : Palette.textDark,
                  ),
                ),
              ),
              DataCell(
                Text(
                  s.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: isUpNext ? FontWeight.w700 : FontWeight.w500),
                ),
              ),
              DataCell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.audiotrack, size: 14, color: Colors.grey.shade500),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        s.audioFile,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: isUpNext ? Palette.primary : Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              DataCell(_badge(statusLabel, statusBg, statusFg)),
              if (showActions)
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (onPlay != null)
                        IconButton(
                          icon: const Icon(Icons.play_arrow, size: 20, color: Palette.success),
                          onPressed: () => onPlay?.call(s),
                          tooltip: 'Putar Audio',
                          constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                          padding: EdgeInsets.zero,
                        ),
                      if (onEdit != null)
                        IconButton(
                          icon: const Icon(Icons.edit, size: 20, color: Palette.blue),
                          onPressed: () => onEdit?.call(s),
                          tooltip: 'Edit',
                          constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                          padding: EdgeInsets.zero,
                        ),
                      if (onDelete != null)
                        IconButton(
                          icon: const Icon(Icons.delete, size: 20, color: Palette.primary),
                          onPressed: () => onDelete?.call(s),
                          tooltip: 'Hapus',
                          constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                          padding: EdgeInsets.zero,
                        ),
                    ],
                  ),
                ),
            ],
          );
        }).toList(),
        ),
      ),
    );
  }
}