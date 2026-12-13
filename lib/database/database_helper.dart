import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'database_opener.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<Database> _initDatabase() async {
    await configureDatabaseFactory();
    final path = join(await getDatabasesPath(), 'meditrack.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: _onConfigure,
      onCreate: _createDatabase,
    );
  }

  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''CREATE TABLE medicines (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      dosage TEXT NOT NULL,
      medicine_type TEXT NOT NULL,
      frequency INTEGER NOT NULL,
      start_date TEXT NOT NULL,
      end_date TEXT NOT NULL,
      description TEXT,
      created_at TEXT NOT NULL
    )''');
    await db.execute('''CREATE TABLE medicine_schedules (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      medicine_id INTEGER NOT NULL,
      reminder_time TEXT NOT NULL,
      is_active INTEGER NOT NULL DEFAULT 1,
      FOREIGN KEY (medicine_id) REFERENCES medicines (id) ON DELETE CASCADE
    )''');
    await db.execute('''CREATE TABLE medicine_logs (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      medicine_id INTEGER NOT NULL,
      scheduled_date TEXT NOT NULL,
      scheduled_time TEXT NOT NULL,
      status TEXT NOT NULL,
      completed_at TEXT,
      FOREIGN KEY (medicine_id) REFERENCES medicines (id) ON DELETE CASCADE
    )''');
    await db.execute('''CREATE TABLE appointments (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      doctor_name TEXT NOT NULL,
      hospital_name TEXT NOT NULL,
      appointment_date TEXT NOT NULL,
      appointment_time TEXT NOT NULL,
      description TEXT
    )''');
  }

  @visibleForTesting
  static Future<void> useInMemoryDatabase() async {
    await _database?.close();
    _database = await openInMemoryDatabase(instance._createDatabase);
  }

  @visibleForTesting
  static Future<void> useDatabaseFile(String path) async {
    await configureDatabaseFactory();
    await _database?.close();
    _database = await openDatabase(
      path,
      version: 1,
      onConfigure: instance._onConfigure,
      onCreate: instance._createDatabase,
    );
  }

  @visibleForTesting
  static Future<void> closeForTests() async {
    await _database?.close();
    _database = null;
  }
}
