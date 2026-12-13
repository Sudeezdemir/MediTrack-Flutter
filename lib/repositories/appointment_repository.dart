import '../database/database_helper.dart';
import '../models/appointment.dart';

class AppointmentRepository {
  final dbHelper = DatabaseHelper.instance;

  Future<List<Appointment>> getAll() async {
    final db = await dbHelper.database;
    final rows = await db.query(
      'appointments',
      orderBy: 'appointment_date ASC, appointment_time ASC',
    );
    return rows.map(Appointment.fromMap).toList();
  }

  Future<int> insert(Appointment appointment) async {
    final db = await dbHelper.database;
    return db.insert('appointments', appointment.toMap()..remove('id'));
  }

  Future<void> update(Appointment appointment) async {
    final db = await dbHelper.database;
    await db.update(
      'appointments',
      appointment.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [appointment.id],
    );
  }

  Future<void> delete(int id) async {
    final db = await dbHelper.database;
    await db.delete('appointments', where: 'id = ?', whereArgs: [id]);
  }
}
