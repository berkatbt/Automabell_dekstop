import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

import '../providers/schedule_provider.dart';
import '../providers/auth_provider.dart';
import 'export_import_screen.dart';
import '../widgets/digital_clock.dart';
import '../widgets/schedule_table.dart';
import '../models/schedule_model.dart';
import '../core/services/audio_service.dart';
import '../core/databases/database_helper.dart';
import '../models/settings_model.dart';
import 'log_screen.dart';
import 'upload_sound_screen.dart';
import 'add_edit_schedule_screen.dart';
import 'settings_screen.dart';
import '../core/theme.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DateTime _currentTime = DateTime.now();
  Timer? _timer;
  Timer? _statusTimer;
  String _selectedDay = '';
  String _selectedManualAudio = 'audio-default.mp3';

  // Audio List
  List<String> _audioList = [];
  bool _isLoadingAudio = true;

  // Audio
  final AudioService _audioService = AudioService();
  double _volume = 0.8;
  bool _isAudioPlaying = false;

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _selectedDay = DateFormat('EEEE', 'id_ID').format(DateTime.now());
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _currentTime = DateTime.now();
      });
    });
    _loadVolume();
    _checkAudioStatus();
    _loadAudioList();
  }

  void _checkAudioStatus() {
    _statusTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (mounted) {
        setState(() {
          _isAudioPlaying = _audioService.isPlaying;
        });
      }
    });
  }

  Future<void> _loadVolume() async {
    try {
      final db = DatabaseHelper();
      var settings = await db.getSettings();
      if (settings != null) {
        if (!mounted) return;
        setState(() {
          _volume = settings.volume;
        });
        await _audioService.setVolume(_volume);
      }
    } catch (e) {
      print('Error loading volume: $e');
    }
  }

  Future<void> _saveVolumeToDb(double volume) async {
    try {
      final db = DatabaseHelper();
      var settings = await db.getSettings();
      if (settings != null) {
        var newSettings = SettingsModel(
          isSystemOn: settings.isSystemOn,
          currentMode: settings.currentMode,
          volume: volume,
          darkMode: settings.darkMode,
          defaultSound: settings.defaultSound,
        );
        await db.updateSettings(newSettings);
      }
    } catch (e) {
      print('Error saving volume: $e');
    }
  }

  // ============ AMBIL DAFTAR AUDIO ============
  Future<List<String>> _getAudioList() async {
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

  // ============ LOAD AUDIO LIST ============
  Future<void> _loadAudioList() async {
    setState(() {
      _isLoadingAudio = true;
    });

    final list = await _getAudioList();
    if (!mounted) return;
    setState(() {
      _audioList = list;
      _isLoadingAudio = false;
      if (_audioList.isNotEmpty) {
        if (!_audioList.contains(_selectedManualAudio)) {
          _selectedManualAudio = _audioList.first;
        }
      }
    });
  }

  // ============ HELPER ============
  DateTime? _parseTime(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    final now = _currentTime;
    return DateTime(now.year, now.month, now.day, h, m);
  }

  /// Event berikutnya yang belum lewat (jadwal sudah terurut oleh provider).
  ScheduleModel? _nextEvent(ScheduleProvider p) {
    final list = p.getSchedulesByDay(_selectedDay);
    final ref = _currentTime;
    final nowMin = DateTime(ref.year, ref.month, ref.day, ref.hour, ref.minute);
    for (final s in list) {
      final t = _parseTime(s.time);
      if (t != null && !t.isBefore(nowMin)) return s;
    }
    return null;
  }

  String _countdownText(ScheduleModel s) {
    final target = _parseTime(s.time);
    if (target == null) return '';
    final diff = target.difference(_currentTime);
    if (diff.isNegative) return 'T-minus 00m 00s';
    final h = diff.inHours;
    final m = diff.inMinutes % 60;
    final sec = diff.inSeconds % 60;
    if (h > 0) return 'T-minus ${h}h ${m}m ${sec}s';
    if (m > 0) return 'T-minus ${m}m ${sec}s';
    return 'T-minus ${sec}s';
  }

  void _push(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  void _needLogin() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('🔐 Login dulu melalui menu Pengaturan untuk fitur ini')),
    );
  }

  Future<void> _launch(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Gagal membuka tautan: $e'), backgroundColor: Colors.red),
      );
    }
  }

  // ============ AUDIO ACTIONS ============
  Future<void> _playAudioFile(String name, {bool log = false}) async {
    try {
      if (_isAudioPlaying && _audioService.currentFile == name) {
        await _stopManualBell();
        return;
      }
      await _audioService.play(name);
      if (!mounted) return;
      setState(() {
        _isAudioPlaying = true;
      });
      if (log) {
        await Provider.of<ScheduleProvider>(context, listen: false)
            .addLog('Bel manual diputar', details: 'File: $name');
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🔔 Audio diputar!'),
          duration: Duration(seconds: 1),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Gagal memutar audio: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _ringNow() async {
    final audio = _selectedManualAudio.isEmpty ? 'audio-default.mp3' : _selectedManualAudio;
    final isLoggedIn = Provider.of<AuthProvider>(context, listen: false).isLoggedIn;
    await _playAudioFile(audio, log: isLoggedIn);
  }

  Future<void> _stopManualBell() async {
    try {
      await _audioService.stop();
      setState(() {
        _isAudioPlaying = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⏹️ Bel dihentikan'),
          backgroundColor: Colors.grey,
          duration: Duration(seconds: 1),
        ),
      );
    } catch (e) {
      print('Error stopping bell: $e');
    }
  }

  Future<void> _emergencyStop() async {
    final p = Provider.of<ScheduleProvider>(context, listen: false);
    await p.emergencyStop();
    if (!mounted) return;
    setState(() {
      _isAudioPlaying = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('🚨 EMERGENCY STOP! Semua audio berhenti'),
        backgroundColor: Colors.red,
      ),
    );
  }

  Future<void> _resetToday() async {
    final p = Provider.of<ScheduleProvider>(context, listen: false);
    await p.resetTriggerForToday();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('🔄 Status jadwal direset!')),
    );
  }

  Future<void> _toggleSystem(ScheduleProvider p) async {
    await p.toggleSystem();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(p.isSystemOn ? '🔔 Sistem dinyalakan' : '⏸️ Sistem dimatikan')),
    );
  }

  // ============ DELETE CONFIRM ============
  void _confirmDelete(ScheduleModel schedule) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Jadwal?'),
        content: Text('Yakin ingin menghapus "${schedule.label}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              final provider = Provider.of<ScheduleProvider>(ctx, listen: false);
              await provider.deleteSchedule(schedule.id!);
              if (ctx.mounted) Navigator.pop(ctx);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('🗑️ Jadwal berhasil dihapus!')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Palette.primary),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout?'),
        content: const Text('Yakin ingin keluar dari sesi ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Palette.primary),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await auth.logout();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('🔓 Logout berhasil')),
      );
    }
  }

  void _openManualTrigger() {
    showDialog(
      context: context,
      builder: (_) => _ManualTriggerDialog(
        audioList: _audioList,
        selected: _selectedManualAudio,
        onSelected: (v) => setState(() => _selectedManualAudio = v),
        isPlaying: () => _isAudioPlaying,
        onPlay: _ringNow,
        onStop: _stopManualBell,
      ),
    );
  }

  void _showFullSchedule(ScheduleProvider p) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Jadwal 24 Jam (Seminggu)'),
        content: SizedBox(
          width: 480,
          height: 420,
          child: ListView(
            children: p.getAllDays().map((day) {
              final list = p.getSchedulesByDay(day);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 10, bottom: 4),
                    child: Text(
                      day,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Palette.primaryDark,
                      ),
                    ),
                  ),
                  if (list.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        'Tidak ada jadwal',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                      ),
                    )
                  else
                    ...list.map((s) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 56,
                                child: Text(
                                  s.time,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12.5,
                                    color: Palette.textDark,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  s.label,
                                  style: const TextStyle(fontSize: 12.5, color: Palette.textDark),
                                ),
                              ),
                              Text(
                                s.audioFile,
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        )),
                ],
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _scrollToSchedule() {
    _scrollController.animateTo(
      _scrollController.hasClients ? 260 : 0,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _statusTimer?.cancel();
    _scrollController.dispose();
    _audioService.dispose();
    super.dispose();
  }

  // ============================================================
  // STYLE HELPERS
  // ============================================================
  TextStyle _sectionLabelStyle() =>
      TextStyle(fontSize: 10.5, letterSpacing: 1.1, color: Colors.grey.shade600, fontWeight: FontWeight.w600);

  Widget _card({required Widget child, EdgeInsetsGeometry? padding}) {
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  // ============================================================
  // HEADER (maroon, seperti #header di website)
  // ============================================================
  Widget _buildHeader(AuthProvider auth, bool isLoggedIn, ScheduleProvider p) {
    final systemOn = p.isSystemOn;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Palette.primaryDark, Palette.primaryBright],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 860;
          return Row(
            children: [
              // ============ LOGO + TAGLINE ============
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.notifications_active, color: Palette.primary, size: 24),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RichText(
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      text: const TextSpan(
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold, height: 1.1),
                        children: [
                          TextSpan(text: 'automa'),
                          TextSpan(text: 'BELL', style: TextStyle(color: Palette.gold)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    RichText(
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      text: TextSpan(
                        style: const TextStyle(color: Colors.white70, fontSize: 11.5, height: 1.2),
                        children: [
                          const TextSpan(text: 'automatic '),
                          TextSpan(
                            text: 'bell',
                            style: const TextStyle(color: Palette.gold, fontWeight: FontWeight.bold),
                          ),
                          const TextSpan(text: ' school solution'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (wide) ...[
                // ============ STATUS ON/OFF (seperti #status di web) ============
                Tooltip(
                  message: systemOn ? 'Klik untuk mematikan bel' : 'Klik untuk menyalakan bel',
                  child: GestureDetector(
                    onTap: isLoggedIn ? () => _toggleSystem(p) : _needLogin,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: systemOn ? Palette.gold : Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.power_settings_new,
                            size: 15,
                            color: systemOn ? Palette.primaryDark : Colors.white70,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            systemOn ? 'on' : 'off',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: systemOn ? Palette.primaryDark : Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // ============ JAM LIVE (seperti #jam di web) ============
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      DateFormat('HH:mm:ss').format(_currentTime),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      DateFormat('EEEE, d MMM y', 'id_ID').format(_currentTime),
                      style: const TextStyle(fontSize: 10.5, color: Colors.white70),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                // ============ BADGE PRO ============
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    border: Border.all(color: Palette.gold),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'PRO',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                      color: Palette.gold,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
              ],
              // ============ ACTION: EMERGENCY / LOGIN / AVATAR ============
              if (isLoggedIn)
                OutlinedButton.icon(
                  onPressed: _emergencyStop,
                  icon: const Icon(Icons.stop_circle_outlined, size: 16),
                  label: const Text('Emergency Stop', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white70),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                )
              else
                TextButton.icon(
                  onPressed: () => _push(const SettingsScreen()),
                  icon: const Icon(Icons.login, size: 18),
                  label: const Text('Masuk', style: TextStyle(fontWeight: FontWeight.w700)),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  ),
                ),
              const SizedBox(width: 8),
              IconButton(
                icon: Icon(
                  Icons.notifications_none,
                  color: isLoggedIn ? Colors.white : Colors.white38,
                ),
                tooltip: 'Reset Status Hari Ini',
                onPressed: isLoggedIn ? _resetToday : _needLogin,
              ),
              if (isLoggedIn) ...[
                const SizedBox(width: 4),
                InkWell(
                  onTap: _confirmLogout,
                  borderRadius: BorderRadius.circular(18),
                  child: CircleAvatar(
                    radius: 17,
                    backgroundColor: Palette.gold,
                    child: Text(
                      (auth.currentUser?.username.isNotEmpty ?? false)
                          ? auth.currentUser!.username[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        color: Palette.primaryDark,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  // ============================================================
  // SIDEBAR (navigasi seperti #navigasi di web)
  // ============================================================
  Widget _buildSidebar(bool isLoggedIn, bool isAdmin) {
    return Container(
      width: 230,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Palette.sidebar, Palette.sidebarLight],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          _navItem(Icons.dashboard_outlined, 'Beranda', active: true, onTap: () {}),
          _navItem(Icons.calendar_today, 'Jadwal', active: false, onTap: _scrollToSchedule),
          _navItem(Icons.notifications_active_outlined, 'Bunyikan Manual', active: false, onTap: _openManualTrigger),
          _navItem(Icons.library_music_outlined, 'Unggah MP3', active: false, onTap: () {
            if (isAdmin) {
              _push(const UploadSoundScreen());
            } else {
              _needLogin();
            }
          }),
          _navItem(Icons.settings_outlined, 'Pengaturan', active: false, onTap: () => _push(const SettingsScreen())),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SizedBox(
              height: 46,
              child: ElevatedButton.icon(
                onPressed: _isAudioPlaying ? _stopManualBell : _ringNow,
                icon: Icon(_isAudioPlaying ? Icons.stop : Icons.notifications_active, size: 20),
                label: Text(
                  _isAudioPlaying ? 'STOP RING' : 'RING NOW',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, letterSpacing: 0.6),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Palette.ring,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _footerLink(Icons.help_outline, 'Support', () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Dukungan: hubungi admin sekolah')),
                  );
                }),
                _footerLink(Icons.terminal, 'System Log', () {
                  if (isLoggedIn) {
                    _push(const LogScreen());
                  } else {
                    _needLogin();
                  }
                }),
                const SizedBox(height: 10),
                const Divider(color: Colors.white12, height: 1),
                const SizedBox(height: 8),
                const Text(
                  'automaBELL v.2.3-pro',
                  style: TextStyle(fontSize: 9.5, color: Colors.white38, letterSpacing: 0.5),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, {required bool active, required VoidCallback onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: active ? Palette.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: active ? Colors.white : Colors.white60),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                  color: active ? Colors.white : Colors.white70,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _footerLink(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Icon(icon, size: 15, color: Colors.white54),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // MAIN COLUMN
  // ============================================================
  Widget _buildMainColumn(ScheduleProvider p, bool isLoggedIn, bool isAdmin, List<ScheduleModel> schedules) {
    final next = _nextEvent(p);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, c) {
            final chronometer = _buildChronometer();
            final nextEvent = _buildNextEvent(next);
            if (c.maxWidth >= 620) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: chronometer),
                  const SizedBox(width: 16),
                  Expanded(child: nextEvent),
                ],
              );
            }
            return Column(
              children: [
                chronometer,
                const SizedBox(height: 16),
                nextEvent,
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        _buildScheduleCard(p, isLoggedIn, isAdmin, schedules),
        const SizedBox(height: 16),
        _buildManualBellSection(isLoggedIn),
      ],
    );
  }

  Widget _buildChronometer() {
    return _card(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('SYSTEM CHRONOMETER', style: _sectionLabelStyle()),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Palette.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(color: Palette.success, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 5),
                    const Text(
                      'Live Sync',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Palette.success),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          DigitalClock(time: _currentTime),
        ],
      ),
    );
  }

  Widget _buildNextEvent(ScheduleModel? next) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Palette.primaryDark,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'NEXT EVENT',
                style: TextStyle(
                  fontSize: 10.5,
                  letterSpacing: 1.1,
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Icon(Icons.notifications_none, size: 44, color: Colors.white.withValues(alpha: 0.18)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            next?.time ?? '--:--',
            style: const TextStyle(fontSize: 38, fontWeight: FontWeight.bold, color: Palette.gold),
          ),
          const SizedBox(height: 2),
          Text(
            next?.label ?? 'Tidak ada jadwal berikutnya',
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: Colors.white),
          ),
          if (next != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.music_note, size: 14, color: Colors.white70),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      next.audioFile,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(_countdownText(next), style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ],
      ),
    );
  }

  Widget _buildScheduleCard(ScheduleProvider p, bool isLoggedIn, bool isAdmin, List<ScheduleModel> schedules) {
    final modeLabel = switch (p.currentMode) {
      'ujian' => 'Mode Ujian',
      'libur' => 'Mode Libur',
      _ => 'Standard Academic Day',
    };
    return _card(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jadwal Hari $_selectedDay',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Palette.textDark),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Operational Mode: $modeLabel',
                      style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
              // ============ KATEGORI (dropdown hari, seperti di web) ============
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: Palette.searchField,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Kategori:',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Palette.textDark),
                    ),
                    const SizedBox(width: 6),
                    DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedDay,
                        isDense: true,
                        style: const TextStyle(fontSize: 12.5, color: Palette.textDark),
                        items: p
                            .getAllDays()
                            .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedDay = v ?? _selectedDay),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                icon: Icon(Icons.print_outlined, color: isAdmin ? Palette.textDark : Colors.grey.shade400),
                tooltip: 'Export / Import Data',
                onPressed: isAdmin
                    ? () => _push(const ExportImportScreen())
                    : _needLogin,
              ),
              if (isLoggedIn) ...[
                const SizedBox(width: 4),
                ElevatedButton(
                  onPressed: () => _push(const AddEditScheduleScreen()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Palette.teal,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                  child: const Text('Tambah Jadwal', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 400),
            child: ScheduleTable(
              schedules: schedules,
              now: _currentTime,
              onPlay: isLoggedIn ? (s) => _playAudioFile(s.audioFile, log: true) : null,
              onEdit: isLoggedIn ? (s) => _push(AddEditScheduleScreen(schedule: s)) : null,
              onDelete: isLoggedIn ? (s) => _confirmDelete(s) : null,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => _showFullSchedule(p),
              style: TextButton.styleFrom(foregroundColor: Palette.primary),
              child: const Text('View Full 24h Schedule'),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BUNYIKAN MANUAL (kotak abu seperti di web)
  // ============================================================
  Widget _buildManualBellSection(bool isLoggedIn) {
    final playing = _isAudioPlaying;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Palette.manualBox,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.notifications_active, size: 20, color: Palette.primary),
              const SizedBox(width: 8),
              const Text(
                'Bunyikan Manual',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Palette.textDark),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Putar audio secara manual tanpa menunggu jadwal',
            style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedManualAudio,
                      isExpanded: true,
                      isDense: true,
                      style: const TextStyle(fontSize: 13, color: Palette.textDark),
                      items: [
                        if (_audioList.isEmpty)
                          const DropdownMenuItem(value: 'audio-default.mp3', child: Text('audio-default.mp3'))
                        else
                          ..._audioList.map((a) => DropdownMenuItem(
                                value: a,
                                child: Text(a, overflow: TextOverflow.ellipsis),
                              )),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedManualAudio = v);
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: playing ? _stopManualBell : _ringNow,
                icon: Icon(playing ? Icons.stop : Icons.play_arrow, size: 20),
                label: Text(
                  playing ? 'STOP' : 'PLAY',
                  style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.5),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Palette.teal,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                playing ? Icons.graphic_eq : Icons.music_off,
                size: 16,
                color: playing ? Palette.teal : Colors.grey.shade600,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  playing ? '🔊 Memutar: $_selectedManualAudio' : '🔇 Bel siap digunakan',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: playing ? FontWeight.w600 : FontWeight.w400,
                    color: playing ? Palette.teal : Colors.grey.shade700,
                  ),
                ),
              ),
              if (playing)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Playing ${_audioService.currentFile != null ? '· ${_audioService.currentFile}' : ''}',
                    style: const TextStyle(fontSize: 10.5, color: Palette.textDark, fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            isLoggedIn
                ? '💡 Setiap pemutaran manual akan dicatat di System Log'
                : '🔐 Login melalui Pengaturan untuk mencatat pemutaran di System Log',
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // PROMO "TERTARIK UNTUK MEMILIKI?" (kuning, seperti di web)
  // ============================================================
  Widget _buildPromoSection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Palette.promo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Text(
            'TERTARIK UNTUK MEMILIKI?',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: Palette.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Untuk pembelian AutomabellPro bisa melalui marketplace resmi kami:',
            style: TextStyle(fontSize: 12.5, color: Colors.grey.shade900.withValues(alpha: 0.85)),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              _marketButton('SHOPEE', Icons.shopping_bag, 'https://shope.ee/9euVhnyla4'),
              _marketButton('TOKOPEDIA', Icons.storefront, 'https://tokopedia.link/uUzOakEKYEb'),
              _marketButton('OMAHAMA', Icons.language, 'https://www.omahama.web.id'),
              _marketButton(
                'HUBUNGI DEVELOPER',
                Icons.chat,
                'https://api.whatsapp.com/send/?phone=6281238353969&text=Hello%2C+Omahama+Intermedia.%0D%0ASaya+ingin+tahu+bagaimana+caranya+memesan+web+atau+aplikasi+dari+Omahama+Intermedia%3F&type=phone_number&app_absent=0',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _marketButton(String label, IconData icon, String url) {
    return ElevatedButton.icon(
      onPressed: () => _launch(url),
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 0.4)),
      style: ElevatedButton.styleFrom(
        backgroundColor: Palette.primaryDark,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  // ============================================================
  // FOOTER (seperti #footer di web)
  // ============================================================
  Widget _buildFooter() {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Column(
        children: [
          const Text(
            'automaBELL v.2.3-pro - cd:20231107, cn:#bestBell-pro',
            style: TextStyle(fontSize: 11.5, color: Colors.grey),
          ),
          const SizedBox(height: 3),
          Text(
            'copyright © 2014 - 2023 | Richad Avianto',
            style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 3),
          Text(
            'Desain diadaptasi dari automabell.omahama.web.id untuk versi desktop',
            style: TextStyle(fontSize: 10.5, color: Colors.grey.shade500, fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // RIGHT COLUMN
  // ============================================================
  Widget _buildRightColumn(ScheduleProvider p, bool isLoggedIn) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSystemHealth(p, isLoggedIn),
        const SizedBox(height: 16),
        _buildQuickSounds(isLoggedIn),
      ],
    );
  }

  Widget _buildSystemHealth(ScheduleProvider p, bool isLoggedIn) {
    final audioActive = _isAudioPlaying;
    return _card(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('SYSTEM HEALTH', style: _sectionLabelStyle()),
          const SizedBox(height: 12),
          _healthRow(Icons.wifi, 'Network', 'Online', Palette.success),
          _healthRow(
            Icons.speaker,
            'Audio Out',
            audioActive ? 'Active' : 'Idle',
            audioActive ? Palette.success : Colors.grey.shade500,
          ),
          _healthRow(Icons.lock_clock, 'NTP Sync', 'Locked', Palette.success),
          const Divider(height: 16),
          _healthRow(
            Icons.power_settings_new,
            'Sistem Bel',
            p.isSystemOn ? 'ON' : 'OFF',
            p.isSystemOn ? Palette.success : Palette.primary,
            onTap: isLoggedIn ? () => _toggleSystem(p) : _needLogin,
          ),
        ],
      ),
    );
  }

  Widget _healthRow(
    IconData icon,
    String label,
    String value,
    Color valueColor, {
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 17, color: Colors.grey.shade600),
            const SizedBox(width: 10),
            Expanded(child: Text(label, style: const TextStyle(fontSize: 13, color: Palette.textDark))),
            Text(
              value,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: valueColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickSounds(bool isLoggedIn) {
    return _card(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('QUICK SOUNDS', style: _sectionLabelStyle()),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.refresh, size: 16, color: Colors.grey),
                tooltip: 'Refresh Audio',
                onPressed: _loadAudioList,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                padding: EdgeInsets.zero,
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (_isLoadingAudio)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              ),
            )
          else if (_audioList.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                'Belum ada audio. Upload lewat Unggah MP3.',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              ),
            )
          else
            ..._audioList.take(4).map((a) => _soundItem(a, isLoggedIn)),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _openManualTrigger,
              style: OutlinedButton.styleFrom(
                foregroundColor: Palette.primary,
                side: BorderSide(color: Palette.primary.withValues(alpha: 0.5)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              child: const Text('Browse All MP3s', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ),
          if (isLoggedIn) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(_volume > 0.5 ? Icons.volume_up : Icons.volume_down, size: 16, color: Colors.grey.shade600),
                Expanded(
                  child: Slider(
                    value: _volume,
                    min: 0,
                    max: 1,
                    divisions: 10,
                    label: '${(_volume * 100).round()}%',
                    onChanged: (v) {
                      setState(() => _volume = v);
                      _audioService.setVolume(v);
                      _saveVolumeToDb(v);
                    },
                  ),
                ),
                Text(
                  '${(_volume * 100).round()}%',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Palette.textDark),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _soundItem(String name, bool isLoggedIn) {
    final isPlayingThis = _isAudioPlaying && _audioService.currentFile == name;
    return InkWell(
      onTap: () => _playAudioFile(name, log: isLoggedIn),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(
              Icons.music_note,
              size: 16,
              color: isPlayingThis ? Palette.success : Colors.grey.shade500,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, color: Palette.textDark),
              ),
            ),
            Icon(
              isPlayingThis ? Icons.stop : Icons.play_arrow,
              size: 18,
              color: isPlayingThis ? Palette.primary : Palette.success,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final scheduleProvider = Provider.of<ScheduleProvider>(context);
    final isLoggedIn = auth.isLoggedIn;
    final isAdmin = auth.isAdmin;
    final filteredSchedules = scheduleProvider.getSchedulesByDay(_selectedDay);

    return Scaffold(
      backgroundColor: Palette.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(auth, isLoggedIn, scheduleProvider),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSidebar(isLoggedIn, isAdmin),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final wide = constraints.maxWidth >= 1000;
                            final mainCol = _buildMainColumn(
                              scheduleProvider,
                              isLoggedIn,
                              isAdmin,
                              filteredSchedules,
                            );
                            final rightCol = _buildRightColumn(scheduleProvider, isLoggedIn);
                            if (wide) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(flex: 3, child: mainCol),
                                  const SizedBox(width: 16),
                                  SizedBox(width: 280, child: rightCol),
                                ],
                              );
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                mainCol,
                                const SizedBox(height: 16),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [Expanded(child: rightCol)],
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 20),
                        _buildPromoSection(),
                        _buildFooter(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// DIALOG MANUAL TRIGGER
// ============================================================
class _ManualTriggerDialog extends StatefulWidget {
  final List<String> audioList;
  final String selected;
  final ValueChanged<String> onSelected;
  final bool Function() isPlaying;
  final VoidCallback onPlay;
  final VoidCallback onStop;

  const _ManualTriggerDialog({
    required this.audioList,
    required this.selected,
    required this.onSelected,
    required this.isPlaying,
    required this.onPlay,
    required this.onStop,
  });

  @override
  State<_ManualTriggerDialog> createState() => _ManualTriggerDialogState();
}

class _ManualTriggerDialogState extends State<_ManualTriggerDialog> {
  late String _selected;
  Timer? _poll;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _selected = widget.selected;
    _playing = widget.isPlaying();
    _poll = Timer.periodic(const Duration(milliseconds: 300), (_) {
      final nowPlaying = widget.isPlaying();
      if (nowPlaying != _playing && mounted) {
        setState(() => _playing = nowPlaying);
      }
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.notifications_active, color: Palette.primary, size: 22),
          SizedBox(width: 10),
          Text('Bunyikan Manual', style: TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: 'Pilih Audio'),
              initialValue: _selected,
              items: widget.audioList.isEmpty
                  ? const [
                      DropdownMenuItem(value: 'audio-default.mp3', child: Text('audio-default.mp3')),
                    ]
                  : widget.audioList
                      .map((a) => DropdownMenuItem(
                            value: a,
                            child: Text(a, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
              onChanged: (v) {
                if (v == null) return;
                setState(() => _selected = v);
                widget.onSelected(v);
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _playing ? null : widget.onPlay,
                    icon: const Icon(Icons.play_arrow, size: 20),
                    label: const Text('Putar', style: TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Palette.teal,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _playing ? widget.onStop : null,
                    icon: const Icon(Icons.stop, size: 20),
                    label: Text(_playing ? 'Stop' : 'Idle', style: const TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _playing ? Palette.primary : Colors.grey.shade300,
                      foregroundColor: _playing ? Colors.white : Colors.grey.shade700,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(Icons.music_note, size: 16, color: _playing ? Palette.success : Colors.grey.shade500),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _playing ? '🔊 Memutar: $_selected' : '🔇 Bel siap digunakan',
                    style: TextStyle(fontSize: 12.5, color: _playing ? Palette.success : Colors.grey.shade600),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup')),
      ],
    );
  }
}
