import '../models/medicine.dart';
import '../models/medicine_log.dart';
import 'date_helpers.dart';

class DoseStatus {
  static const pending = 'pending';
  static const taken = 'taken';
  static const skipped = 'skipped';

  static String label(String status) {
    switch (status) {
      case taken:
        return 'Alındı';
      case skipped:
        return 'Atlandı';
      default:
        return 'Bekliyor';
    }
  }
}

class DoseSlot {
  final int medicineId;
  final String medicineName;
  final String dosage;
  final String time;
  final String status;

  const DoseSlot({
    required this.medicineId,
    required this.medicineName,
    required this.dosage,
    required this.time,
    required this.status,
  });
}

class UpcomingDose {
  final int medicineId;
  final String medicineName;
  final String dosage;
  final String time;
  final DateTime at;

  const UpcomingDose({
    required this.medicineId,
    required this.medicineName,
    required this.dosage,
    required this.time,
    required this.at,
  });
}

bool medicineCoversDay(Medicine medicine, DateTime day) {
  final start = parseDateOnly(medicine.startDate);
  final end = parseDateOnly(medicine.endDate);
  if (start == null || end == null) return false;
  final current = dateOnly(day);
  return !current.isBefore(start) && !current.isAfter(end);
}

List<DoseSlot> dosesForDay({
  required List<Medicine> medicines,
  required DateTime day,
  required List<MedicineLog> logs,
}) {
  final slots = <DoseSlot>[];
  for (final medicine in medicines) {
    if (medicine.id == null || !medicineCoversDay(medicine, day)) continue;
    final times = [...medicine.reminderTimes]..sort();
    for (final time in times) {
      if (!isValidTime(time)) continue;
      final matches = logs.where(
        (log) => log.medicineId == medicine.id && log.scheduledTime == time,
      );
      slots.add(
        DoseSlot(
          medicineId: medicine.id!,
          medicineName: medicine.name,
          dosage: medicine.dosage,
          time: time,
          status: matches.isEmpty ? DoseStatus.pending : matches.first.status,
        ),
      );
    }
  }
  slots.sort((a, b) {
    final byTime = a.time.compareTo(b.time);
    if (byTime != 0) return byTime;
    return a.medicineName.compareTo(b.medicineName);
  });
  return slots;
}

UpcomingDose? findNextDose(List<Medicine> medicines, DateTime now) {
  UpcomingDose? best;
  for (final medicine in medicines) {
    if (medicine.id == null) continue;
    final start = parseDateOnly(medicine.startDate);
    final end = parseDateOnly(medicine.endDate);
    if (start == null || end == null) continue;
    var day = dateOnly(now);
    if (day.isBefore(start)) day = start;
    if (day.isAfter(end)) continue;
    var scanned = 0;
    while (!day.isAfter(end) && scanned < 60) {
      if (best != null && day.isAfter(dateOnly(best.at))) break;
      for (final time in medicine.reminderTimes) {
        final at = combineDateAndTime(day, time);
        if (at == null || at.isBefore(now)) continue;
        if (best == null || at.isBefore(best.at)) {
          best = UpcomingDose(
            medicineId: medicine.id!,
            medicineName: medicine.name,
            dosage: medicine.dosage,
            time: time,
            at: at,
          );
        }
      }
      day = day.add(const Duration(days: 1));
      scanned++;
    }
  }
  return best;
}

String nextReminderLabel(Medicine medicine, DateTime now) {
  final next = findNextDose([medicine], now);
  if (next == null) return 'Hatırlatma yok';
  final today = dateOnly(now);
  final day = dateOnly(next.at);
  if (day == today) return next.time;
  if (day == today.add(const Duration(days: 1))) return 'Yarın ${next.time}';
  return '${day.day}.${day.month}.${day.year} ${next.time}';
}

List<Medicine> filterMedicines({
  required List<Medicine> medicines,
  String query = '',
  String filter = 'Tümü',
  DateTime? onDate,
}) {
  final normalized = query.trim().toLowerCase();
  return medicines.where((medicine) {
    if (normalized.isNotEmpty &&
        !medicine.name.toLowerCase().contains(normalized) &&
        !medicine.dosage.toLowerCase().contains(normalized)) {
      return false;
    }
    final end = parseDateOnly(medicine.endDate);
    final completed = end != null && dateOnly(DateTime.now()).isAfter(end);
    if (filter == 'Aktif' && completed) {
      return false;
    }
    if (filter == 'Tamamlanan' && !completed) {
      return false;
    }
    if (onDate != null && !medicineCoversDay(medicine, onDate)) return false;
    return true;
  }).toList();
}
