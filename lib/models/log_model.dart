class LogModel {
  final int? id;
  final String timestamp;
  final String event;
  final String? details;
  final String type; // info, warning, error

  LogModel({
    this.id,
    required this.timestamp,
    required this.event,
    this.details,
    this.type = 'info',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': timestamp,
      'event': event,
      'details': details ?? '',
      'type': type,
    };
  }

  factory LogModel.fromMap(Map<String, dynamic> map) {
    return LogModel(
      id: map['id'],
      timestamp: map['timestamp'],
      event: map['event'],
      details: map['details'],
      type: map['type'] ?? 'info',
    );
  }
}