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

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    _appointments = await _repository.getAll();
    _loading = false;
    notifyListeners();
  }

  Future<void> add(Appointment appointment) async {
    await _repository.insert(appointment);
    await load();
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
