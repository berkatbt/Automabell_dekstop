import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';

import '../models/schedule_model.dart';
import '../providers/schedule_provider.dart';
import '../core/services/audio_service.dart';
import '../core/theme.dart';

/// Warna aksen merah sesuai dashboard (maroon brand automaBELL).
const Color _accent = Palette.primary; // 0xFF8E1616
const Color _accentDark = Palette.primaryDark; // 0xFF6E0F0F
const Color _softRed = Color(0xFFFBE9E8);
const Color _borderGrey = Color(0xFFE6E6E6);

class AddEditScheduleScreen extends StatefulWidget {
  final ScheduleModel? schedule;

  const AddEditScheduleScreen({super.key, this.schedule});

  @override
  State<AddEditScheduleScreen> createState() => _AddEditScheduleScreenState();
}

class _AddEditScheduleScreenState extends State<AddEditScheduleScreen> {
  final _formKey = GlobalKey<FormState>();

  late String _selectedDay;
  late String _selectedTime;
  late String _label;
  late String _audioFile;
  late bool _isActive;
  String? _pickedFilePath;

  final TextEditingController _timeController = TextEditingController();
  bool _useCustomTime = false;

  // Audio
  final AudioService _audioService = AudioService();
  bool _isAudioPlaying = false;
  Duration? _audioDuration;

  final ScrollController _chipsController = ScrollController();
  final Map<String, GlobalKey> _chipKeys = {};

  final List<String> _days = [
    'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'
  ];

  // Semua slot 30-menit (untuk dropdown Waktu & deteksi custom)
  final List<String> _presetTimes = [
    '00:00', '00:30', '01:00', '01:30', '02:00', '02:30', '03:00', '03:30',
    '04:00', '04:30', '05:00', '05:30', '06:00', '06:30', '07:00', '07:30',
    '08:00', '08:30', '09:00', '09:30', '10:00', '10:30', '11:00', '11:30',
    '12:00', '12:30', '13:00', '13:30', '14:00', '14:30', '15:00', '15:30',
    '16:00', '16:30', '17:00', '17:30', '18:00', '18:30', '19:00', '19:30',
    '20:00', '20:30', '21:00', '21:30', '22:00', '22:30', '23:00', '23:30',
  ];

  // Chip cepat (per jam) sesuai mockup
  final List<String> _hourlyPresets = [
    '00:00', '01:00', '02:00', '03:00', '04:00', '05:00', '06:00', '07:00',
    '08:00', '09:00', '10:00', '11:00', '12:00', '13:00', '14:00', '15:00',
    '16:00', '17:00', '18:00', '19:00', '20:00', '21:00', '22:00', '23:00',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.schedule != null) {
      _selectedDay = widget.schedule!.day;
      _selectedTime = widget.schedule!.time;
      _label = widget.schedule!.label;
      _audioFile = widget.schedule!.audioFile;
      _isActive = widget.schedule!.isActive;
      _timeController.text = widget.schedule!.time;
      _useCustomTime = !_presetTimes.contains(widget.schedule!.time);
    } else {
      _selectedDay = _days.first;
      _selectedTime = '07:00';
      _label = '';
      _audioFile = 'default_bell.mp3';
      _isActive = true;
      _timeController.text = '07:00';
      _useCustomTime = false;
    }
    _loadDuration();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _scrollSelectedChipIntoView());
  }

  @override
  void dispose() {
    _timeController.dispose();
    _chipsController.dispose();
    _audioService.dispose();
    super.dispose();
  }

  // ============ DURASI AUDIO ============

  Future<void> _loadDuration() async {
    Duration? d;
    if (_pickedFilePath != null) {
      d = await _audioService.getFileDuration(_pickedFilePath!);
    } else {
      d = await _audioService.getDuration(_audioFile);
    }
    if (!mounted) return;
    setState(() => _audioDuration = d);
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ============ BUILD ============

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.schedule != null;
    return Scaffold(
      backgroundColor: Palette.background,
      appBar: AppBar(
        leading: const BackButton(color: Palette.textDark),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isEdit ? 'Edit Jadwal' : 'Tambah Jadwal',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Palette.textDark,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Atur jadwal bel untuk hari dan waktu tertentu.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          if (isEdit)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              tooltip: 'Hapus Jadwal',
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: _formKey,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _borderGrey),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ============ HARI ============
                    _fieldLabel('Hari'),
                    _dayField(),
                    const SizedBox(height: 16),

                    // ============ WAKTU ============
                    _fieldLabel('Waktu'),
                    _timeField(),
                    const SizedBox(height: 12),
                    _segmentedControl(),
                    if (!_useCustomTime) ...[
                      const SizedBox(height: 14),
                      _presetChips(),
                    ],
                    const SizedBox(height: 20),

                    // ============ KEGIATAN ============
                    _fieldLabel('Kegiatan'),
                    _kegiatanField(),
                    const SizedBox(height: 20),

                    // ============ AUDIO ============
                    _fieldLabel('Audio'),
                    _audioTile(),
                    const SizedBox(height: 10),
                    _pickFileButton(),
                    const SizedBox(height: 24),

                    // ============ STATUS ============
                    _fieldLabel('Status'),
                    _statusRow(),
                    const SizedBox(height: 24),

                    // ============ TOMBOL SIMPAN ============
                    _submitButton(isEdit),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Palette.textDark,
        ),
      ),
    );
  }

  Widget _dayField() {
    return DropdownButtonFormField<String>(
      key: ValueKey(_selectedDay),
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.calendar_today_outlined, color: Colors.grey),
        suffixIcon: Icon(Icons.keyboard_arrow_down, color: Colors.grey),
        hintText: 'Pilih hari',
      ),
      initialValue: _selectedDay,
      items: _days
          .map((day) => DropdownMenuItem(value: day, child: Text(day)))
          .toList(),
      onChanged: (value) => setState(() => _selectedDay = value ?? _selectedDay),
      validator: (value) =>
          (value == null || value.isEmpty) ? 'Pilih hari' : null,
    );
  }

  Widget _timeField() {
    if (_useCustomTime) {
      return TextFormField(
        controller: _timeController,
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.access_time, color: _accent),
          hintText: 'HH:MM',
        ),
        onChanged: (value) => _selectedTime = value,
        validator: (value) {
          if (value == null || value.isEmpty) return 'Masukkan jam';
          final RegExp timeRegex =
              RegExp(r'^([0-1]?[0-9]|2[0-3]):[0-5][0-9]$');
          if (!timeRegex.hasMatch(value)) {
            return 'Format harus HH:MM (contoh: 07:30)';
          }
          return null;
        },
      );
    }
    return DropdownButtonFormField<String>(
      key: ValueKey(_selectedTime),
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.access_time, color: _accent),
        suffixIcon: Icon(Icons.keyboard_arrow_down, color: _accent),
      ),
      initialValue: _selectedTime,
      items: _presetTimes
          .map((time) => DropdownMenuItem(value: time, child: Text(time)))
          .toList(),
      onChanged: (value) {
        setState(() {
          _selectedTime = value ?? _selectedTime;
          _timeController.text = _selectedTime;
        });
        _scrollSelectedChipIntoView();
      },
    );
  }

  /// Segmented control Preset Jam / Custom Jam (aksen merah).
  Widget _segmentedControl() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F1F1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _segment(
            'Preset Jam',
            selected: !_useCustomTime,
            onTap: () => setState(() {
              _useCustomTime = false;
              if (!_presetTimes.contains(_selectedTime)) {
                _selectedTime = '07:00';
              }
              _timeController.text = _selectedTime;
            }),
          ),
          _segment(
            'Custom Jam',
            selected: _useCustomTime,
            onTap: () => setState(() => _useCustomTime = true),
          ),
        ],
      ),
    );
  }

  Widget _segment(String label,
      {required bool selected, required VoidCallback onTap}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? _softRed : Colors.white,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: selected ? _accent : Colors.transparent,
              width: 1,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: selected ? _accentDark : Colors.grey.shade700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _presetChips() {
    return SingleChildScrollView(
      controller: _chipsController,
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ..._hourlyPresets.map((time) {
            final key = _chipKeys[time] ??= GlobalKey();
            return Padding(
              key: key,
              padding: const EdgeInsets.only(right: 8),
              child: _timeChip(time),
            );
          }),
          _addChip(),
        ],
      ),
    );
  }

  Widget _timeChip(String time) {
    final selected = time == _selectedTime;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedTime = time;
          _timeController.text = time;
        });
        _scrollSelectedChipIntoView();
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _softRed : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? _accent : const Color(0xFFDDDDDD),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          time,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? _accentDark : Colors.grey.shade700,
          ),
        ),
      ),
    );
  }

  /// Chip "+" untuk beralih ke jam custom.
  Widget _addChip() {
    return Tooltip(
      message: 'Jam lainnya (Custom Jam)',
      child: InkWell(
        onTap: () => setState(() => _useCustomTime = true),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFDDDDDD)),
          ),
          child: const Icon(Icons.add, size: 18, color: Colors.grey),
        ),
      ),
    );
  }

  void _scrollSelectedChipIntoView() {
    final key = _chipKeys[_selectedTime];
    final ctx = key?.currentContext;
    if (ctx == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ctx.mounted) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          alignment: 0.1,
        );
      }
    });
  }

  Widget _kegiatanField() {
    return TextFormField(
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.directions_run, color: Colors.grey),
        hintText: 'Jam ke 1',
      ),
      initialValue: _label,
      onChanged: (value) => _label = value,
      validator: (value) =>
          (value == null || value.isEmpty) ? 'Masukkan nama kegiatan' : null,
    );
  }

  // ============ AUDIO UI ============

  Widget _audioTile() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _softRed,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _accent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.music_note, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _audioFile,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Palette.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _audioDuration != null
                      ? _formatDuration(_audioDuration!)
                      : 'Durasi tidak diketahui',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          if (_isAudioPlaying) ...[
            ...List.generate(5, (index) {
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 1),
                width: 3,
                height: 8 + (index * 3),
                decoration: BoxDecoration(
                  color: _accent,
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            }),
            const SizedBox(width: 8),
          ],
          InkWell(
            onTap: _previewAudio,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _isAudioPlaying ? Icons.stop : Icons.play_arrow,
                    size: 20,
                    color: _accent,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _isAudioPlaying ? 'Stop' : 'Preview',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pickFileButton() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: _pickAudioFile,
          icon: const Icon(Icons.folder_open, size: 18),
          label: const Text(
            'Pilih File Audio',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: _accent,
            side: const BorderSide(color: _accent),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'MP3, WAV, M4A (Maks. 10MB)',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
        ),
      ],
    );
  }

  Widget _statusRow() {
    return Row(
      children: [
        const Text(
          'Aktif',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Palette.textDark,
          ),
        ),
        const SizedBox(width: 8),
        Switch(
          value: _isActive,
          activeThumbColor: _accent,
          activeTrackColor: _accent.withValues(alpha: 0.35),
          onChanged: (value) => setState(() => _isActive = value),
        ),
      ],
    );
  }

  Widget _submitButton(bool isEdit) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton.icon(
        onPressed: _saveSchedule,
        icon: const Icon(Icons.add, size: 20),
        label: Text(
          isEdit ? 'Simpan Perubahan' : 'Tambah Jadwal',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: _accent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  // ============ AUDIO METHODS ============

  Future<void> _pickAudioFile() async {
    try {
      // Stop audio yang sedang diputar sebelum ganti file
      if (_isAudioPlaying) await _audioService.stop();

      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
      );

      if (result != null) {
        final picked = result.files.single;

        // Validasi ukuran maks. 10MB
        if (picked.size > 10 * 1024 * 1024) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ Ukuran file melebihi 10MB'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        setState(() {
          _audioFile = picked.name;
          _pickedFilePath = picked.path;
          _audioDuration = null;
          _isAudioPlaying = false;
        });

        await _loadDuration();

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('✅ File dipilih: ${picked.name}')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Gagal pilih file: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _previewAudio() async {
    if (_isAudioPlaying) {
      await _audioService.stop();
      if (!mounted) return;
      setState(() => _isAudioPlaying = false);
      return;
    }
    try {
      if (_pickedFilePath != null) {
        await _audioService.playFile(_pickedFilePath!);
      } else {
        await _audioService.play(_audioFile);
      }
      if (!mounted) return;
      setState(() => _isAudioPlaying = true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Gagal preview audio: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ============ SAVE & DELETE ============

  void _saveSchedule() async {
    if (_formKey.currentState!.validate()) {
      try {
        final provider = Provider.of<ScheduleProvider>(context, listen: false);

        if (_useCustomTime) {
          _selectedTime = _timeController.text.trim();
        }

        var schedule = ScheduleModel(
          id: widget.schedule?.id,
          day: _selectedDay,
          time: _selectedTime,
          label: _label,
          audioFile: _audioFile,
          isActive: _isActive,
        );

        if (widget.schedule == null) {
          await provider.addSchedule(schedule);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ Jadwal berhasil ditambahkan!')),
          );
        } else {
          await provider.updateSchedule(schedule);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ Jadwal berhasil diupdate!')),
          );
        }

        // Stop audio sebelum keluar
        await _audioService.stop();
        if (!mounted) return;
        Navigator.pop(context);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Jadwal?'),
        content: Text('Yakin ingin menghapus "${widget.schedule?.label}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(dialogContext);
              final provider =
                  Provider.of<ScheduleProvider>(dialogContext, listen: false);
              await provider.deleteSchedule(widget.schedule!.id!);
              await _audioService.stop();
              if (dialogContext.mounted) Navigator.pop(dialogContext);
              if (!mounted) return;
              Navigator.pop(context);
              messenger.showSnackBar(
                const SnackBar(content: Text('🗑️ Jadwal berhasil dihapus!')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }
}
