import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/schedule_provider.dart';
import '../core/theme.dart';
import '../core/services/audio_service.dart';
import '../core/utils/audio_files.dart';
import '../models/schedule_model.dart';
import 'admin_login_screen.dart';
import 'dashboard_screen.dart';

/// ============================================================
/// HALAMAN PUBLIC — halaman pertama saat membuka automABELL.
/// Menampilkan jadwal harian (tanpa aksi admin), bunyikan manual,
/// dan tombol Login Admin untuk masuk ke dashboard.
/// ============================================================
class PublicScreen extends StatefulWidget {
  const PublicScreen({super.key});

  @override
  State<PublicScreen> createState() => _PublicScreenState();
}

class _PublicScreenState extends State<PublicScreen> {
  DateTime _currentTime = DateTime.now();
  Timer? _timer;
  Timer? _statusTimer;

  String _selectedDay = '';
  String _selectedManualAudio = 'audio-default.mp3';
  List<String> _audioList = [];
  bool _isLoadingAudio = true;

  final AudioService _audioService = AudioService();
  bool _isAudioPlaying = false;

  final GlobalKey _scheduleKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _selectedDay = DateFormat('EEEE', 'id_ID').format(DateTime.now());
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _currentTime = DateTime.now();
        });
      }
    });
    _statusTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (mounted && _isAudioPlaying != _audioService.isPlaying) {
        setState(() {
          _isAudioPlaying = _audioService.isPlaying;
        });
      }
    });
    _loadAudioList();
  }

  Future<void> _loadAudioList() async {
    final list = await getAudioFileList();
    if (!mounted) return;
    setState(() {
      _audioList = list;
      _isLoadingAudio = false;
      if (_audioList.isNotEmpty && !_audioList.contains(_selectedManualAudio)) {
        _selectedManualAudio = _audioList.first;
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _statusTimer?.cancel();
    _audioService.dispose();
    super.dispose();
  }

  void _push(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _ringNow() async {
    final audio = _selectedManualAudio.isEmpty ? 'audio-default.mp3' : _selectedManualAudio;
    try {
      await _audioService.play(audio);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('🔔 Bel dibunyikan!'), duration: Duration(seconds: 1)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Gagal membunyikan bel: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _stopBell() async {
    await _audioService.stop();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('⏹️ Bel dihentikan'), backgroundColor: Colors.grey, duration: Duration(seconds: 1)),
    );
  }

  // ============ JADWAL ============
  DateTime? _parseTime(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    final now = _currentTime;
    return DateTime(now.year, now.month, now.day, h, m);
  }

  /// Status baris jadwal untuk tampilan public.
  /// [end] = waktu mulai jadwal berikutnya (atau mulai + 60 menit untuk jadwal terakhir).
  _PublicRowStatus _rowStatus(ScheduleModel s, DateTime? end) {
    final start = _parseTime(s.time);
    if (start == null) return const _PublicRowStatus.future();
    final ref = _currentTime;
    final now = DateTime(ref.year, ref.month, ref.day, ref.hour, ref.minute);
    final e = end ?? start.add(const Duration(hours: 1));

    if (!now.isBefore(start) && now.isBefore(e)) {
      return _PublicRowStatus.active(remaining: e.difference(now));
    }
    if (now.isBefore(start)) return const _PublicRowStatus.future();
    return const _PublicRowStatus.done();
  }

  void _showFullWeek(ScheduleProvider p) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Jadwal Mingguan'),
        content: SizedBox(
          width: 520,
          height: 440,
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
                        color: Palette.publicDarkRed,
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
                            ],
                          ),
                        )),
                ],
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
        ],
      ),
    );
  }

  void _showGuide() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('📖 Panduan Singkat'),
        content: const SizedBox(
          width: 420,
          child: Text(
            'automABELL adalah sistem bel otomatis sekolah yang dikelola secara terpusat.\n\n'
            '• Jadwal harian ditampilkan secara real-time di halaman ini.\n'
            '• Menu "Bunyikan Manual" dapat digunakan untuk menjalankan bel tanpa menunggu jadwal.\n'
            '• Untuk mengelola jadwal, audio, dan pengaturan sistem, masuk sebagai Admin.\n\n'
            'Kontak dukungan: admin sekolah setempat.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
        ],
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final p = Provider.of<ScheduleProvider>(context);
    final isLoggedIn = auth.isLoggedIn;

    return Scaffold(
      backgroundColor: Palette.publicBg,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTopNav(isLoggedIn),
          Expanded(
            child: SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHero(),
                        const SizedBox(height: 40),
                        KeyedSubtree(key: _scheduleKey, child: _buildScheduleSection(p)),
                        const SizedBox(height: 24),
                        _buildManualBellSection(),
                        const SizedBox(height: 40),
                        _buildCards(),
                        const SizedBox(height: 40),
                        _buildFooter(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TOP NAV
  // ============================================================
  Widget _buildTopNav(bool isLoggedIn) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE9ECEF))),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Row(
            children: [
              // LOGO
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Palette.gold,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.notifications_active, color: Palette.publicDarkRed, size: 20),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  RichText(
                    text: const TextSpan(
                      style: TextStyle(color: Palette.publicNavy, fontSize: 17, fontWeight: FontWeight.w800, height: 1.05),
                      children: [
                        TextSpan(text: 'autom'),
                        TextSpan(text: 'ABELL', style: TextStyle(color: Palette.gold)),
                      ],
                    ),
                  ),
                  Text(
                    'INSTITUTIONAL',
                    style: TextStyle(fontSize: 8.5, letterSpacing: 2.2, color: Colors.grey.shade500, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const Spacer(),
              // NAV LINKS
              if (MediaQuery.sizeOf(context).width >= 760) ..._navLinks(),
              const SizedBox(width: 16),
              // LOGIN / DASHBOARD BUTTON
              ElevatedButton.icon(
                onPressed: isLoggedIn ? () => _push(const DashboardScreen()) : () => _push(const AdminLoginScreen()),
                icon: Icon(isLoggedIn ? Icons.dashboard_outlined : Icons.login, size: 16),
                label: Text(
                  isLoggedIn ? 'Buka Dashboard' : 'Login Admin',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Palette.publicRed,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _scrollTo(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOut,
      alignment: 0.08,
    );
  }

  List<Widget> _navLinks() {
    return [
      _navLink('Live Status', active: true, onTap: () => _scrollTo(_scheduleKey)),
      _navLink('Schedules', onTap: () => _scrollTo(_scheduleKey)),
      _navLink('Documentation', onTap: _showGuide),
    ];
  }

  Widget _navLink(String label, {bool active = false, required VoidCallback onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                color: active ? Palette.publicDarkRed : Colors.grey.shade700,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 3),
            Container(
              height: 2.5,
              width: active ? 28 : 0,
              decoration: BoxDecoration(
                color: Palette.publicRed,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // HERO
  // ============================================================
  Widget _buildHero() {
    return LayoutBuilder(
      builder: (context, c) {
        final hero = _buildHeroText();
        final clock = _buildClockCard();
        if (c.maxWidth >= 860) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 5, child: hero),
              const SizedBox(width: 40),
              Expanded(flex: 4, child: clock),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            hero,
            const SizedBox(height: 28),
            clock,
          ],
        );
      },
    );
  }

  Widget _buildHeroText() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // BADGE
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFFCE8E6),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(color: Palette.publicRed, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              const Text(
                'SISTEM AKTIF & TERINKRONISASI',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: Palette.publicDarkRed,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Presisi Waktu untuk\nEkselensi Institusi.',
          style: TextStyle(
            fontSize: 34,
            height: 1.15,
            fontWeight: FontWeight.w800,
            color: Palette.publicNavy,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Sistem bel otomatis cerdas yang dikelola secara terpusat untuk memastikan setiap pergantian jam pelajaran dan kegiatan institusi berjalan tepat waktu tanpa kompromi.',
          style: TextStyle(
            fontSize: 14.5,
            height: 1.55,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 22),
        OutlinedButton.icon(
          onPressed: _showGuide,
          icon: const Icon(Icons.menu_book_outlined, size: 17),
          label: const Text('Lihat Panduan', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
          style: OutlinedButton.styleFrom(
            foregroundColor: Palette.publicRed,
            side: const BorderSide(color: Palette.publicRed, width: 1.4),
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          ),
        ),
      ],
    );
  }

  Widget _buildClockCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE9ECEF)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 18, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        children: [
          // DATE
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                DateFormat('EEEE, d MMMM y', 'id_ID').format(_currentTime).toUpperCase(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                  color: Colors.grey.shade500,
                ),
              ),
              const SizedBox(width: 10),
              Icon(Icons.schedule, size: 16, color: Colors.grey.shade400),
            ],
          ),
          const SizedBox(height: 18),
          // TIME
          Text(
            DateFormat('HH:mm:ss').format(_currentTime),
            style: const TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.w800,
              color: Palette.publicDarkRed,
              fontFeatures: [FontFeature.tabularFigures()],
              height: 1.05,
            ),
          ),
          const SizedBox(height: 18),
          // NTP STATUS
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F3F4),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE4E7EA)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(color: Palette.success, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text(
                  'NTP Server Status: Synchronized',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // JADWAL HARI INI
  // ============================================================
  Widget _buildScheduleSection(ScheduleProvider p) {
    final schedules = p.getSchedulesByDay(_selectedDay);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // HEADER
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 4.5,
              height: 44,
              decoration: BoxDecoration(
                color: Palette.publicRed,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Jadwal Hari Ini',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Palette.publicNavy),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Agenda operasional sekolah yang sedang berlangsung.',
                    style: TextStyle(fontSize: 12.5, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
            // DAY SELECTOR + TANGGAL
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE9ECEF)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedDay,
                      isDense: true,
                      style: TextStyle(fontSize: 12.5, color: Palette.textDark, fontWeight: FontWeight.w600),
                      items: p
                          .getAllDays()
                          .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedDay = v ?? _selectedDay),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  DateFormat('EEEE, d MMMM y', 'id_ID').format(_currentTime),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Palette.publicRed,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        // TABLE
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE9ECEF)),
          ),
          clipBehavior: Clip.antiAlias,
          child: schedules.isEmpty
              ? SizedBox(
                  height: 160,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.schedule, size: 40, color: Colors.grey.shade300),
                        const SizedBox(height: 8),
                        Text('Tidak ada jadwal untuk hari ini', style: TextStyle(fontSize: 13.5, color: Colors.grey.shade500)),
                      ],
                    ),
                  ),
                )
              : _PublicScheduleTable(schedules: schedules, now: _currentTime, rowStatus: _rowStatus),
        ),
        const SizedBox(height: 10),
        // FOOTER LINK
        Center(
          child: TextButton(
            onPressed: () => _showFullWeek(p),
            style: TextButton.styleFrom(foregroundColor: const Color(0xFF1D4ED8)),
            child: const Text(
              'Lihat Seluruh Jadwal Mingguan →',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // BUNYIKAN MANUAL
  // ============================================================
  Widget _buildManualBellSection() {
    final playing = _isAudioPlaying;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE9ECEF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Palette.publicRed.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.notifications_active, color: Palette.publicRed, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Bunyikan Manual',
                      style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: Palette.publicNavy),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Jalankan bel secara manual tanpa menunggu jadwal otomatis.',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                    ),
                  ],
                ),
              ),
              if (playing)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6F4EA),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.graphic_eq, size: 14, color: Palette.success),
                      SizedBox(width: 6),
                      Text(
                        'Sedang Memutar',
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Palette.success),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6F7F9),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE9ECEF)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedManualAudio,
                      isExpanded: true,
                      isDense: true,
                      style: const TextStyle(fontSize: 13, color: Palette.textDark),
                      items: _isLoadingAudio
                          ? const [DropdownMenuItem(value: 'audio-default.mp3', child: Text('Memuat audio...'))]
                          : [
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
                onPressed: playing ? _stopBell : _ringNow,
                icon: Icon(playing ? Icons.stop : Icons.play_arrow, size: 20),
                label: Text(
                  playing ? 'STOP' : 'PLAY',
                  style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.5),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: playing ? Palette.publicRed : Palette.publicNavy,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(playing ? Icons.volume_up : Icons.volume_off, size: 15, color: playing ? Palette.success : Colors.grey.shade500),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  playing ? '🔊 Memutar: $_selectedManualAudio' : '🔇 Bel siap digunakan — pilih audio lalu tekan PLAY',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: playing ? Palette.success : Colors.grey.shade600,
                    fontWeight: playing ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // KARTU BAWAH
  // ============================================================
  Widget _buildCards() {
    return LayoutBuilder(
      builder: (context, c) {
        final cards = [];
        if (c.maxWidth >= 900) {
          // IntrinsicHeight memberi tinggi terikat pada Row sehingga
          // CrossAxisAlignment.stretch aman dipakai di dalam scroll view
          // (tanpa itu, tinggi tak terbatas -> BoxConstraints forces an infinite height).
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < cards.length; i++) ...[
                  if (i > 0) const SizedBox(width: 16),
                  Expanded(child: cards[i]),
                ],
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              if (i > 0) const SizedBox(height: 16),
              cards[i],
            ],
          ],
        );
      },
    );
  }

  Widget _buildIntegrityCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Palette.publicNavy,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Integritas Sistem',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            'automABELL beroperasi menggunakan infrastruktur dedicated untuk menjamin reliabilitas 99.9% dalam lingkungan sekolah.',
            style: TextStyle(fontSize: 12.5, height: 1.5, color: Colors.white.withValues(alpha: 0.75)),
          ),
          const SizedBox(height: 18),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _StatItem(value: '12+', label: 'Audio Zones'),
              _StatItem(value: '256', label: 'Events/Day'),
              _StatItem(value: '0.1ms', label: 'Precision'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Palette.publicCardBlue,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Palette.publicRed, width: 1.5),
            ),
            child: const Icon(Icons.notifications_active, color: Palette.publicRed, size: 22),
          ),
          const SizedBox(height: 14),
          const Text(
            'Pengumuman Darurat',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Palette.publicNavy),
          ),
          const SizedBox(height: 8),
          Text(
            'Akses cepat untuk pengumuman manual oleh staf administrasi yang berwenang.',
            style: TextStyle(fontSize: 12.5, height: 1.5, color: Palette.publicNavy.withValues(alpha: 0.75)),
          ),
        ],
      ),
    );
  }

  Widget _buildCloudCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE9ECEF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Icon(Icons.cloud_done, color: Color(0xFF137333), size: 30),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F4EA),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'ONLINE',
                  style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, letterSpacing: 0.8, color: Color(0xFF137333)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Konektivitas Awan',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Palette.publicNavy),
          ),
          const SizedBox(height: 8),
          Text(
            'Data jadwal tersinkronisasi otomatis dengan portal manajemen pusat.',
            style: TextStyle(fontSize: 12.5, height: 1.5, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // FOOTER
  // ============================================================
  Widget _buildFooter() {
    return Column(
      children: [
        const Divider(color: Color(0xFFE9ECEF)),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, c) {
            final left = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.notifications_active, size: 15, color: Palette.publicRed),
                const SizedBox(width: 8),
                Text(
                  '© 2024 automABELL Institutional Timekeeping. All Rights Reserved.',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                ),
              ],
            );
            final right = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _footerLink('Kebijakan Privasi'),
                _footerDot(),
                _footerLink('Syarat & Ketentuan'),
                _footerDot(),
                _footerLink('Pusat Bantuan'),
              ],
            );
            if (c.maxWidth >= 760) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [left, right],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                left,
                const SizedBox(height: 12),
                right,
              ],
            );
          },
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _footerLink(String label) {
    return InkWell(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$label — hubungi admin sekolah')),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Text(label, style: TextStyle(fontSize: 11.5, color: Colors.grey.shade500)),
      ),
    );
  }

  Widget _footerDot() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text('|', style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
    );
  }
}

// ============================================================
// KARTU STATISTIK
// ============================================================
class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  const _StatItem({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Palette.gold),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 10, color: Colors.white.withValues(alpha: 0.6), letterSpacing: 0.3),
        ),
      ],
    );
  }
}

// ============================================================
// STATUS BARIS JADWAL PUBLIC
// ============================================================
class _PublicRowStatus {
  final String label;
  final bool isActive;
  final Duration? remaining;

  const _PublicRowStatus._(this.label, this.isActive, this.remaining);

  const _PublicRowStatus.done() : this._('Selesai', false, null);
  const _PublicRowStatus.future() : this._('Mendatang', false, null);
  const _PublicRowStatus.active({required Duration remaining}) : this._('Sedang Berlangsung', true, remaining);

  String get remainingText {
    if (remaining == null) return '';
    final min = remaining!.inMinutes;
    if (min < 1) return 'Sisa < 1 Menit';
    return 'Sisa $min Menit';
  }
}

// ============================================================
// TABEL JADWAL PUBLIC (WAKTU | KEGIATAN / EVENT | STATUS)
// ============================================================
class _PublicScheduleTable extends StatelessWidget {
  final List<ScheduleModel> schedules;
  final DateTime now;
  final _PublicRowStatus Function(ScheduleModel s, DateTime? end) rowStatus;

  const _PublicScheduleTable({required this.schedules, required this.now, required this.rowStatus});

  DateTime? _parse(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return DateTime(now.year, now.month, now.day, h, m);
  }

  String _durationText(DateTime start, DateTime? end) {
    final e = end ?? start.add(const Duration(hours: 1));
    final minutes = e.difference(start).inMinutes;
    return 'Durasi: $minutes Menit';
  }

  @override
  Widget build(BuildContext context) {
    final sorted = [...schedules]..sort((a, b) => a.time.compareTo(b.time));

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: 900,
        child: Column(
          children: [
            // HEADER
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              color: const Color(0xFFF8F9FA),
              child: const Row(
                children: [
                  SizedBox(width: 110, child: _HeaderCell('WAKTU')),
                  Expanded(child: _HeaderCell('KEGIATAN / EVENT')),
                  SizedBox(width: 150, child: _HeaderCell('STATUS')),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE9ECEF)),
            // ROWS
            for (var i = 0; i < sorted.length; i++) ...[
              _PublicScheduleRow(
                schedule: sorted[i],
                end: i + 1 < sorted.length ? _parse(sorted[i + 1].time) : null,
                status: rowStatus(sorted[i], i + 1 < sorted.length ? _parse(sorted[i + 1].time) : null),
                durationText: _durationText(_parse(sorted[i].time) ?? now, i + 1 < sorted.length ? _parse(sorted[i + 1].time) : null),
              ),
              if (i < sorted.length - 1) const Divider(height: 1, color: Color(0xFFE9ECEF)),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  final String text;
  const _HeaderCell(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
        color: Colors.grey,
      ),
    );
  }
}

class _PublicScheduleRow extends StatelessWidget {
  final ScheduleModel schedule;
  final DateTime? end;
  final _PublicRowStatus status;
  final String durationText;

  const _PublicScheduleRow({
    required this.schedule,
    required this.end,
    required this.status,
    required this.durationText,
  });

  @override
  Widget build(BuildContext context) {
    final active = status.isActive;
    return Container(
      decoration: BoxDecoration(
        color: active ? Palette.publicActiveBg : Colors.white,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ACCENT BAR
            Container(
              width: 4,
              color: active ? Palette.publicRed : Colors.transparent,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${schedule.time} - ${end != null ? '${end!.hour.toString().padLeft(2, '0')}:${end!.minute.toString().padLeft(2, '0')}' : '--:--'}',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: active ? Palette.publicDarkRed : Palette.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            schedule.label,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                              color: Palette.textDark,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            active ? 'Berlangsung • ${status.remainingText}' : durationText,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: active ? Palette.publicDarkRed : Colors.grey.shade500,
                              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 150,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _statusBadge(status),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(_PublicRowStatus status) {
    if (status.isActive) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Palette.publicDarkRed,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sync, size: 13, color: Colors.white),
            SizedBox(width: 6),
            Text(
              'Sedang Berlangsung',
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white),
            ),
          ],
        ),
      );
    }
    final isDone = status.label == 'Selesai';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Palette.publicBlueSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isDone ? Icons.check_circle_outline : Icons.schedule, size: 13, color: Palette.publicBlueFg),
          const SizedBox(width: 6),
          Text(
            status.label,
            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Palette.publicBlueFg),
          ),
        ],
      ),
    );
  }
}
