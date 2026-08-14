import 'dart:async';
import 'dart:io';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import '../../models/log_model.dart';
import '../../models/schedule_model.dart';
import '../../models/settings_model.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    // Gunakan getApplicationSupportDirectory untuk desktop
    Directory appDir = await getApplicationSupportDirectory();
    String dbPath = join(appDir.path, 'automabell.db');

    print('📁 Database path: $dbPath'); // Debug

    return await openDatabase(
      dbPath,
      version: 3,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    print('🔄 Creating database...');
 
    // Tabel users
    await db.execute('''
      CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        role TEXT DEFAULT 'user',
        email TEXT
        )
      ''');
    await db.insert('users', {
      'username' : 'admin',
      'password' : 'admin123',
      'role' : 'admin',
      'email' : 'admin@sekolah.edu'
    });  

    // Tabel schedules
    await db.execute('''
      CREATE TABLE schedules(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        day TEXT NOT NULL,
        time TEXT NOT NULL,
        label TEXT NOT NULL,
        audioFile TEXT NOT NULL,
        isActive INTEGER DEFAULT 1,
        isTriggered INTEGER DEFAULT 0,
        mode TEXT DEFAULT 'normal'
      )
    ''');

    // Tabel settings
    await db.execute('''
      CREATE TABLE settings(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        isSystemOn INTEGER DEFAULT 1,
        currentMode TEXT DEFAULT 'normal',
        volume REAL DEFAULT 0.8,
        darkMode INTEGER DEFAULT 1,
        defaultSound TEXT DEFAULT 'default_bell.mp3'
      )
    ''');

    // Tabel logs
    await db.execute('''
      CREATE TABLE logs(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        timestamp TEXT NOT NULL,
        event TEXT NOT NULL,
        details TEXT,
        type TEXT DEFAULT 'info'
      )
    ''');

    // Insert default settings
    await db.insert('settings', {
      'isSystemOn': 1,
      'currentMode': 'normal',
      'volume': 0.8,
      'darkMode': 1,
      'defaultSound': 'default_bell.mp3',
    });

    // Insert default schedules
    await _insertDefaultSchedules(db);

    print('✅ Database created successfully!');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
  if (oldVersion < 2) {
    // Cek apakah tabel users sudah ada
    final result = await db.query('sqlite_master', 
      where: 'type = ? AND name = ?', 
      whereArgs: ['table', 'users']
    );
    if (result.isEmpty) {
      await db.execute('''
        CREATE TABLE users(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          username TEXT NOT NULL UNIQUE,
          password TEXT NOT NULL,
          role TEXT DEFAULT 'user'
        )
      ''');
      await db.insert('users', {
        'username': 'admin',
        'password': 'admin123',
        'role': 'admin',
      });
    }
  }

  if (oldVersion < 3) {
    // Tambahkan kolom email untuk login "Email Institusi"
    try {
      final columns = await db.rawQuery('PRAGMA table_info(users)');
      final hasEmail = columns.any((c) => c['name'] == 'email');
      if (!hasEmail) {
        await db.execute('ALTER TABLE users ADD COLUMN email TEXT');
      }
    } catch (e) {
      print('⚠️ Gagal menambah kolom email: $e');
    }

    // Isi email default untuk user admin
    try {
      await db.update(
        'users',
        {'email': 'admin@sekolah.edu'},
        where: 'username = ?',
        whereArgs: ['admin'],
      );
    } catch (e) {
      print('⚠️ Gagal mengisi email admin: $e');
    }
  }
}

  Future<void> _insertDefaultSchedules(Database db) async {
    // Data jadwal default (dari website)
    List<Map<String, dynamic>> defaultSchedules = [
      // Senin
      {
        'day': 'Senin',
        'time': '07:00',
        'label': 'Jam ke 1',
        'audioFile': 'bel_1.mp3'
      },
      {
        'day': 'Senin',
        'time': '07:45',
        'label': 'Jam ke 2',
        'audioFile': 'bel_2.mp3'
      },
      {
        'day': 'Senin',
        'time': '08:30',
        'label': 'Jam ke 3',
        'audioFile': 'bel_3.mp3'
      },
      {
        'day': 'Senin',
        'time': '09:15',
        'label': 'Jam ke 4',
        'audioFile': 'bel_4.mp3'
      },
      {
        'day': 'Senin',
        'time': '10:00',
        'label': 'ISTIRAHAT',
        'audioFile': 'istirahat.mp3'
      },

      // Rabu (dari website)
      {
        'day': 'Rabu',
        'time': '00:25',
        'label': 'Jam ke 1',
        'audioFile': 'Pelajaran ke 1.mp3'
      },
      {
        'day': 'Rabu',
        'time': '00:25',
        'label': '5 Menit Akhir Istirahat Pertama',
        'audioFile': '5 Menit Akhir Istirahat Pertama.mp3'
      },
      {
        'day': 'Rabu',
        'time': '10:15',
        'label': 'ISTIRAHAT',
        'audioFile': 'Istirahat.mp3'
      },

      // Jumat
      {
        'day': 'Jumat',
        'time': '07:00',
        'label': 'Jam ke 1',
        'audioFile': 'bel_1.mp3'
      },
      {
        'day': 'Jumat',
        'time': '07:45',
        'label': 'Jam ke 2',
        'audioFile': 'bel_2.mp3'
      },
      {
        'day': 'Jumat',
        'time': '08:30',
        'label': 'Jam ke 3',
        'audioFile': 'bel_3.mp3'
      },
    ];

    for (var schedule in defaultSchedules) {
      await db.insert('schedules', schedule);
    }
    print('📋 Default schedules inserted: ${defaultSchedules.length} items');
  }

  // ============ CRUD SCHEDULES ============

  Future<List<ScheduleModel>> getSchedulesByDay(String day) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'schedules',
      where: 'day = ?',
      whereArgs: [day],
      orderBy: 'time ASC',
    );
    return List.generate(maps.length, (i) => ScheduleModel.fromMap(maps[i]));
  }

  Future<List<ScheduleModel>> getAllSchedules() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('schedules');
    return List.generate(maps.length, (i) => ScheduleModel.fromMap(maps[i]));
  }

  Future<int> insertSchedule(ScheduleModel schedule) async {
    final db = await database;
    return await db.insert('schedules', schedule.toMap());
  }

  Future<int> updateSchedule(ScheduleModel schedule) async {
    final db = await database;
    return await db.update(
      'schedules',
      schedule.toMap(),
      where: 'id = ?',
      whereArgs: [schedule.id],
    );
  }

  Future<int> deleteSchedule(int id) async {
    final db = await database;
    return await db.delete(
      'schedules',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ============ CRUD SETTINGS ============

  Future<SettingsModel?> getSettings() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('settings');
    if (maps.isNotEmpty) {
      return SettingsModel.fromMap(maps.first);
    }
    return null;
  }

  Future<int> updateSettings(SettingsModel settings) async {
    final db = await database;
    return await db.update(
      'settings',
      settings.toMap(),
      where: 'id = ?',
      whereArgs: [1],
    );
  }

  // ============ LOGS ============

  Future<void> addLog(String event,
      {String? details, String type = 'info'}) async {
    final db = await database;
    await db.insert('logs', {
      'timestamp': DateTime.now().toIso8601String(),
      'event': event,
      'details': details ?? '',
      'type': type,
    });
  }

  // ============ LOGS ============

  Future<List<LogModel>> getLogs({int limit = 100}) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'logs',
      orderBy: 'id DESC',
      limit: limit,
    );
    return List.generate(maps.length, (i) => LogModel.fromMap(maps[i]));
  }

  Future<List<LogModel>> getLogsByType(String type, {int limit = 100}) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'logs',
      where: 'type = ?',
      whereArgs: [type],
      orderBy: 'id DESC',
      limit: limit,
    );
    return List.generate(maps.length, (i) => LogModel.fromMap(maps[i]));
  }

  Future<List<LogModel>> getLogsByDate(DateTime date, {int limit = 100}) async {
    final db = await database;
    final String dateStr = DateFormat('yyyy-MM-dd').format(date);
    final List<Map<String, dynamic>> maps = await db.query(
      'logs',
      where: "DATE(timestamp) = ?",
      whereArgs: [dateStr],
      orderBy: 'id DESC',
      limit: limit,
    );
    return List.generate(maps.length, (i) => LogModel.fromMap(maps[i]));
  }

  Future<int> clearLogs() async {
    final db = await database;
    return await db.delete('logs');
  }

  // Future<map<String, dynamic>?> getUser(String username, String password) asyn {
  //   final db = await databases;
  //   final List<map<String, dynamic>> maps = await db.query(
  //     'users',
  //     where: 'username = ? AND password = ?',
  //     whereArgs: [username, password], 
  //   );
  //   if (maps.isNotEmpaty) {
  //     return maps.first;
  //   }
  //   return null
  // }

  // Future<map<String, dynamic>?> getUserbyUsername(String username) async {
  //   final db = await databases;
  //   final List<Map<String, dynamic>> maps = await db.query(
  //     'users',
  //     where: 'username = ?',
  //     whereArgs: [username],
  //   );
  //   if (maps.isNotEmpty) {
  //     return maps.first
  //   } 
  //   return
  // }
  // ============ USER METHODS ============

Future<Map<String, dynamic>?> getUser(String usernameOrEmail, String password) async {
  final db = await database;
  final List<Map<String, dynamic>> maps = await db.query(
    'users',
    where: '(username = ? OR email = ?) AND password = ?',
    whereArgs: [usernameOrEmail, usernameOrEmail, password],
  );
  if (maps.isNotEmpty) {
    return maps.first;
  }
  return null;
}

Future<Map<String, dynamic>?> getUserByUsername(String username) async {
  final db = await database;
  final List<Map<String, dynamic>> maps = await db.query(
    'users',
    where: 'username = ?',
    whereArgs: [username],
  );
  if (maps.isNotEmpty) {
    return maps.first;
  }
  return null;
}
}
