import '../database/database_helper.dart';
import '../models/medicine.dart';
import '../models/medicine_log.dart';

class MedicineRepository {
  final dbHelper = DatabaseHelper.instance;

  Future<List<Medicine>> getAll() async {
    final db = await dbHelper.database;
    final rows = await db.query('medicines', orderBy: 'created_at DESC');
    final medicines = <Medicine>[];
    for (final row in rows) {
      final id = row['id'] as int;
      final scheduleRows = await db.query(
        'medicine_schedules',
        where: 'medicine_id = ?',
        whereArgs: [id],
        orderBy: 'reminder_time ASC',
      );
      medicines.add(
        Medicine.fromMap(
          row,
          reminderTimes: scheduleRows
              .map((e) => e['reminder_time'] as String)
              .toList(),
        ),
      );
    }
    return medicines;
  }

  Future<int> insert(Medicine medicine) async {
    final db = await dbHelper.database;
    final id = await db.transaction((txn) async {
      final medicineId = await txn.insert(
        'medicines',
        medicine.toMap()..remove('id'),
      );
      for (final time in medicine.reminderTimes) {
        await txn.insert('medicine_schedules', {
          'medicine_id': medicineId,
          'reminder_time': time,
          'is_active': 1,
        });
      }
      return medicineId;
    });
    return id;
  }

  Future<void> update(Medicine medicine) async {
    final db = await dbHelper.database;
    await db.transaction((txn) async {
      await txn.update(
        'medicines',
        medicine.toMap()..remove('id'),
        where: 'id = ?',
        whereArgs: [medicine.id],
      );
      await txn.delete(
        'medicine_schedules',
        where: 'medicine_id = ?',
        whereArgs: [medicine.id],
      );
      for (final time in medicine.reminderTimes) {
        await txn.insert('medicine_schedules', {
          'medicine_id': medicine.id,
          'reminder_time': time,
          'is_active': 1,
        });
      }
    });
  }

  Future<void> delete(int id) async {
    final db = await dbHelper.database;
    await db.delete('medicines', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<MedicineLog>> getLogsForDate(String date) async {
    final db = await dbHelper.database;
    final rows = await db.query(
      'medicine_logs',
      where: 'scheduled_date = ?',
      whereArgs: [date],
    );
    return rows.map(MedicineLog.fromMap).toList();
  }

  Future<void> setLogStatus(
    int medicineId,
    String date,
    String time,
    String status,
  ) async {
    final db = await dbHelper.database;
    final existing = await db.query(
      'medicine_logs',
      where: 'medicine_id = ? AND scheduled_date = ? AND scheduled_time = ?',
      whereArgs: [medicineId, date, time],
      limit: 1,
    );
    final values = {
      'status': status,
      'completed_at': status == 'pending'
          ? null
          : DateTime.now().toIso8601String(),
    };
    if (existing.isEmpty) {
      await db.insert('medicine_logs', {
        'medicine_id': medicineId,
        'scheduled_date': date,
        'scheduled_time': time,
        ...values,
      });
    } else {
      await db.update(
        'medicine_logs',
        values,
        where: 'medicine_id = ? AND scheduled_date = ? AND scheduled_time = ?',
        whereArgs: [medicineId, date, time],
      );
    }
  }
}
