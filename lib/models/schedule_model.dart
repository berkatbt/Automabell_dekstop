class ScheduleModel {
  final int? id;
  final String day;
  final String time;
  final String label;
  final String audioFile;
  final bool isActive;
  final bool isTriggered;  // <-- PASTIKAN ADA!
  final String? mode;

  ScheduleModel({
    this.id,
    required this.day,
    required this.time,
    required this.label,
    required this.audioFile,
    this.isActive = true,
    this.isTriggered = false,  // <-- DEFAULT FALSE
    this.mode = 'normal',
  });

  // Konversi ke Map untuk database
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'day': day,
      'time': time,
      'label': label,
      'audioFile': audioFile,
      'isActive': isActive ? 1 : 0,
      'isTriggered': isTriggered ? 1 : 0,  // <-- PASTIKAN INI!
      'mode': mode,
    };
  }

  // Konversi dari Map
  factory ScheduleModel.fromMap(Map<String, dynamic> map) {
    return ScheduleModel(
      id: map['id'],
      day: map['day'],
      time: map['time'],
      label: map['label'],
      audioFile: map['audioFile'],
      isActive: map['isActive'] == 1,
      isTriggered: map['isTriggered'] == 1,  // <-- PASTIKAN INI!
      mode: map['mode'] ?? 'normal',
    );
  }
}