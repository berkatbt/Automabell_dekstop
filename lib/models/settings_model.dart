class SettingsModel {
  final bool isSystemOn;
  final String currentMode;
  final double volume;
  final bool darkMode;
  final String defaultSound;

  SettingsModel({
    this.isSystemOn = true,
    this.currentMode = 'normal',
    this.volume = 0.8,
    this.darkMode = true,
    this.defaultSound = 'default_bell.mp3',
  });

  Map<String, dynamic> toMap() {
    return {
      'isSystemOn': isSystemOn ? 1 : 0,
      'currentMode': currentMode,
      'volume': volume,
      'darkMode': darkMode ? 1 : 0,
      'defaultSound': defaultSound,
    };
  }

  factory SettingsModel.fromMap(Map<String, dynamic> map) {
    return SettingsModel(
      isSystemOn: map['isSystemOn'] == 1,
      currentMode: map['currentMode'] ?? 'normal',
      volume: map['volume'] ?? 0.8,
      darkMode: map['darkMode'] == 1,
      defaultSound: map['defaultSound'] ?? 'default_bell.mp3',
    );
  }
}