class TimeUtils {
  // Konversi hari ke bahasa Indonesia
  static String getDayName(int weekday) {
    const days = [
      'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'
    ];
    return days[weekday - 1];
  }
  
  // Cek apakah waktu sekarang match dengan jadwal
  static bool isTimeMatch(DateTime now, String scheduleTime) {
    var parts = scheduleTime.split(':');
    if (parts.length != 2) return false;
    
    int hour = int.parse(parts[0]);
    int minute = int.parse(parts[1]);
    
    return now.hour == hour && now.minute == minute && now.second == 0;
  }
  
  // Format waktu ke string
  static String formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}