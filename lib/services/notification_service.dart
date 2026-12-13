import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _notifications.initialize(settings: settings);
  }

  Future<bool> requestPermission() async {
    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? true;
  }

  Future<void> scheduleMedicineNotifications({
    required int medicineId,
    required String medicineName,
    required String endDate,
    required List<String> times,
  }) async {
    await cancelMedicineNotifications(medicineId);
    final end = DateTime.tryParse(endDate);
    if (end == null) return;
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final endDateOnly = DateTime(end.year, end.month, end.day);
    if (endDateOnly.isBefore(todayDate)) return;
    final endOfSchedule = endDateOnly;
    if (endOfSchedule.isBefore(todayDate)) {
      return;
    }

    for (var index = 0; index < times.length; index++) {
      final parts = times[index].split(':');
      if (parts.length != 2) continue;
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour == null || minute == null) continue;

      var day = DateTime(today.year, today.month, today.day);
      var dayIndex = 0;
      while (!day.isAfter(endOfSchedule) && dayIndex < 365) {
        final scheduled = tz.TZDateTime(
          tz.local,
          day.year,
          day.month,
          day.day,
          hour,
          minute,
        );
        if (scheduled.isAfter(tz.TZDateTime.now(tz.local))) {
          await _notifications.zonedSchedule(
            id: medicineId * 10000 + index * 366 + dayIndex,
            title: 'İlaç Hatırlatması',
            body: '$medicineName için kullanım saati geldi.',
            scheduledDate: scheduled,
            notificationDetails: const NotificationDetails(
              android: AndroidNotificationDetails(
                'meditrack_medicine',
                'İlaç Hatırlatmaları',
                channelDescription:
                    'İlaç kullanım zamanları için hatırlatmalar',
                importance: Importance.high,
                priority: Priority.high,
              ),
            ),
            payload: 'medicine:$medicineId',
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          );
        }
        day = day.add(const Duration(days: 1));
        dayIndex++;
      }
    }
  }

  Future<void> cancelMedicineNotifications(int medicineId) async {
    final pending = await _notifications.pendingNotificationRequests();
    for (final notification in pending) {
      if (notification.payload == 'medicine:$medicineId') {
        await _notifications.cancel(id: notification.id);
      }
    }
  }

  Future<void> scheduleAppointmentNotification(
    AppointmentData appointment,
  ) async {
    final date = DateTime.tryParse(appointment.date);
    final parts = appointment.time.split(':');
    if (date == null || parts.length != 2) return;
    final scheduledDate = DateTime(
      date.year,
      date.month,
      date.day,
      int.tryParse(parts[0]) ?? 0,
      int.tryParse(parts[1]) ?? 0,
    ).subtract(const Duration(hours: 1));
    if (scheduledDate.isBefore(DateTime.now())) return;

    await _notifications.zonedSchedule(
      id: 900000 + appointment.id,
      title: 'Randevu Hatırlatması',
      body: 'Dr. ${appointment.doctorName} randevunuz yaklaşıyor.',
      scheduledDate: tz.TZDateTime.from(scheduledDate, tz.local),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'meditrack_appointment',
          'Randevu Hatırlatmaları',
          channelDescription: 'Doktor randevuları için hatırlatmalar',
          importance: Importance.high,
        ),
      ),
      payload: 'appointment:${appointment.id}',
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  Future<void> cancelAppointmentNotification(int id) async {
    await _notifications.cancel(id: 900000 + id);
  }

  Future<void> cancelAll() async {
    await _notifications.cancelAll();
  }
}

class AppointmentData {
  final int id;
  final String doctorName;
  final String date;
  final String time;
  const AppointmentData({
    required this.id,
    required this.doctorName,
    required this.date,
    required this.time,
  });
}
