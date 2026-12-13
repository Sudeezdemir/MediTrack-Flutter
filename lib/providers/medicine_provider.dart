import 'package:flutter/foundation.dart';

import '../models/medicine.dart';
import '../models/medicine_log.dart';
import '../repositories/medicine_repository.dart';

class MedicineProvider extends ChangeNotifier {
  MedicineProvider({MedicineRepository? repository})
    : _repository = repository ?? MedicineRepository();
  final MedicineRepository _repository;
  List<Medicine> _medicines = [];
  bool _loading = true;
  String? _error;

  List<Medicine> get medicines => List.unmodifiable(_medicines);
  bool get loading => _loading;
  String? get error => _error;

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    try {
      _medicines = await _repository.getAll();
      _error = null;
    } catch (error) {
      _error = 'İlaçlar yüklenemedi.';
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> add(Medicine medicine) async {
    await _repository.insert(medicine);
    await load();
  }

  Future<void> update(Medicine medicine) async {
    await _repository.update(medicine);
    await load();
  }

  Future<void> delete(int id) async {
    await _repository.delete(id);
    await load();
  }

  Future<List<MedicineLog>> logsForDate(String date) =>
      _repository.getLogsForDate(date);

  Future<void> setLogStatus(
    int medicineId,
    String date,
    String time,
    String status,
  ) async {
    await _repository.setLogStatus(medicineId, date, time, status);
    notifyListeners();
  }
}
