import '../utils/date_helpers.dart';

class PlannedNotification {
  final int id;
  final DateTime scheduledAt;
  final String title;
  final String body;

  const PlannedNotification({
    required this.id,
    required this.scheduledAt,
    required this.title,
    required this.body,
  });
}

class NotificationPlanner {
  static const horizonDays = 14;
  static const maxTimes = 6;

  static int medicineNotificationId(
    int medicineId,
    int timeIndex,
    int dayIndex,
  ) {
    return 1000000 + medicineId * 100 + timeIndex * horizonDays + dayIndex;
  }

  static int appointmentNotificationId(int appointmentId) =>
      5000000 + appointmentId;

  static List<int> medicineCancelIds(int medicineId) {
    final ids = <int>[];
    for (var timeIndex = 0; timeIndex < maxTimes; timeIndex++) {
      for (var dayIndex = 0; dayIndex < horizonDays; dayIndex++) {
        ids.add(medicineNotificationId(medicineId, timeIndex, dayIndex));
      }
    }
    return ids;
  }

  static List<PlannedNotification> planMedicine({
    required int medicineId,
    required String medicineName,
    required String startDate,
    required String endDate,
    required List<String> times,
    required DateTime now,
  }) {
    final start = parseDateOnly(startDate);
    final end = parseDateOnly(endDate);
    if (start == null || end == null || end.isBefore(dateOnly(now))) {
      return const [];
    }
    var day = dateOnly(now);
    if (day.isBefore(start)) day = start;
    final planned = <PlannedNotification>[];
    var dayIndex = 0;
    while (!day.isAfter(end) && dayIndex < horizonDays) {
      for (
        var timeIndex = 0;
        timeIndex < times.length && timeIndex < maxTimes;
        timeIndex++
      ) {
        final at = combineDateAndTime(day, times[timeIndex]);
        if (at == null || !at.isAfter(now)) continue;
        planned.add(
          PlannedNotification(
            id: medicineNotificationId(medicineId, timeIndex, dayIndex),
            scheduledAt: at,
            title: 'İlaç Hatırlatması',
            body: '$medicineName için kullanım saati geldi.',
          ),
        );
      }
      day = day.add(const Duration(days: 1));
      dayIndex++;
    }
    return planned;
  }

  static PlannedNotification? planAppointment({
    required int id,
    required String doctorName,
    required String date,
    required String time,
    required DateTime now,
  }) {
    final day = parseDateOnly(date);
    if (day == null) return null;
    final at = combineDateAndTime(day, time);
    if (at == null || !at.isAfter(now)) return null;
    var remindAt = at.subtract(const Duration(hours: 1));
    if (!remindAt.isAfter(now)) {
      remindAt = now.add(const Duration(minutes: 1));
      if (!remindAt.isBefore(at)) return null;
    }
    return PlannedNotification(
      id: appointmentNotificationId(id),
      scheduledAt: remindAt,
      title: 'Randevu Hatırlatması',
      body: '$doctorName randevunuz yaklaşıyor.',
    );
  }
}
