import 'package:flutter/foundation.dart';

import '../models/appointment.dart';
import '../repositories/appointment_repository.dart';

class AppointmentProvider extends ChangeNotifier {
  AppointmentProvider({AppointmentRepository? repository})
    : _repository = repository ?? AppointmentRepository();
  final AppointmentRepository _repository;
  List<Appointment> _appointments = [];
  bool _loading = true;

  List<Appointment> get appointments => List.unmodifiable(_appointments);
  bool get loading => _loading;
  String? error;

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    try {
      _appointments = await _repository.getAll();
      error = null;
    } catch (_) {
      error = 'Randevular yüklenemedi.';
    }
    _loading = false;
    notifyListeners();
  }

  Future<int> add(Appointment appointment) async {
    final id = await _repository.insert(appointment);
    await load();
    return id;
  }

  Future<void> update(Appointment appointment) async {
    await _repository.update(appointment);
    await load();
  }

  Future<void> delete(int id) async {
    await _repository.delete(id);
    await load();
  }
}
