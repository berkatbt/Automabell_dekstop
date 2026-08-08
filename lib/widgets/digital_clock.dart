import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme.dart';

/// Jam digital besar untuk kartu "System Chronometer".
class DigitalClock extends StatelessWidget {
  final DateTime time;

  const DigitalClock({super.key, required this.time});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          DateFormat('HH:mm:ss').format(time),
          style: const TextStyle(
            fontSize: 44,
            fontWeight: FontWeight.bold,
            color: Palette.textDark,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${DateFormat('EEEE, d MMMM y', 'id_ID').format(time)}  ·  GMT +7:00 (WIB)',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
      ],
    );
  }
}