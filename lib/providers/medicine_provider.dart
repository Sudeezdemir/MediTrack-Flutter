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

  Future<int> add(Medicine medicine) async {
    try {
      final id = await _repository.insert(medicine);
      await load();
      return id;
    } catch (_) {
      _error = 'İlaç kaydedilemedi.';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> update(Medicine medicine) async {
    try {
      await _repository.update(medicine);
      await load();
    } catch (_) {
      _error = 'İlaç güncellenemedi.';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> delete(int id) async {
    try {
      await _repository.delete(id);
      await load();
    } catch (_) {
      _error = 'İlaç silinemedi.';
      notifyListeners();
      rethrow;
    }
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
