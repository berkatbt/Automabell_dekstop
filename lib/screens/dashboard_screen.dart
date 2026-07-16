import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:async';

import '../providers/schedule_provider.dart';
import '../widgets/digital_clock.dart';
import '../widgets/schedule_table.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DateTime _currentTime = DateTime.now();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _currentTime = DateTime.now();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheduleProvider = Provider.of<ScheduleProvider>(context);
    
    // Format tanggal dengan locale Indonesia
    final dateFormat = DateFormat('EEEE', 'id_ID');  // <-- PAKAI 'id_ID'
    final dateFormatFull = DateFormat('d MMMM y', 'id_ID');  // <-- PAKAI 'id_ID'
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('automaBELL - Dashboard'),
        actions: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: scheduleProvider.isSystemOn ? Colors.green : Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  scheduleProvider.isSystemOn ? 'ON' : 'OFF',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Settings coming soon!')),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // KOLOM KIRI (1/3)
            Expanded(
              flex: 1,
              child: Column(
                children: [
                  DigitalClock(time: _currentTime),
                  
                  const SizedBox(height: 20),
                  
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          Text(
                            dateFormat.format(_currentTime),  // <-- PAKAI dateFormat
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            dateFormatFull.format(_currentTime),  // <-- PAKAI dateFormatFull
                            style: const TextStyle(fontSize: 16),
                          ),
                          const Divider(),
                          ElevatedButton.icon(
                            onPressed: () async {
                              await scheduleProvider.emergencyStop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('🚨 EMERGENCY STOP! Semua audio berhenti'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            },
                            icon: const Icon(Icons.stop_circle, size: 30),
                            label: const Text(
                              'EMERGENCY STOP',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(double.infinity, 50),
                            ),
                          ),
                          
                          const SizedBox(height: 8),
                          
                          ElevatedButton.icon(
                            onPressed: () {
                              scheduleProvider.toggleSystem();
                            },
                            icon: Icon(
                              scheduleProvider.isSystemOn 
                                ? Icons.power_settings_new 
                                : Icons.power_off,
                            ),
                            label: Text(
                              scheduleProvider.isSystemOn 
                                ? 'Matikan Sistem' 
                                : 'Nyalakan Sistem',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: scheduleProvider.isSystemOn 
                                ? Colors.orange 
                                : Colors.green,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(double.infinity, 45),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(width: 20),
            
            Expanded(
              flex: 2,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '📋 Jadwal Hari ${dateFormat.format(_currentTime)}',  // <-- PAKAI dateFormat
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: ScheduleTable(
                          schedules: scheduleProvider.schedules,
                          currentDay: dateFormat.format(_currentTime),  // <-- PAKAI dateFormat
                        ),
                      ),
                    ],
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