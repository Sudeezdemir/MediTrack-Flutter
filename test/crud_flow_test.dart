import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:path/path.dart' as path;
import 'package:provider/provider.dart';

import 'package:flutter_application_1/database/database_helper.dart';
import 'package:flutter_application_1/models/appointment.dart';
import 'package:flutter_application_1/models/medicine.dart';
import 'package:flutter_application_1/providers/appointment_provider.dart';
import 'package:flutter_application_1/providers/medicine_provider.dart';
import 'package:flutter_application_1/providers/notification_provider.dart';
import 'package:flutter_application_1/screens/add_medicine_screen.dart';
import 'package:flutter_application_1/screens/appointments_screen.dart';
import 'package:flutter_application_1/screens/medicines_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory databaseDirectory;
  late String databasePath;

  setUpAll(() async {
    await initializeDateFormatting('tr_TR');
  });

  setUp(() async {
    databaseDirectory = await Directory.systemTemp.createTemp(
      'meditrack-flow-test-',
    );
    databasePath = path.join(databaseDirectory.path, 'meditrack.db');
    await DatabaseHelper.useDatabaseFile(databasePath);
  });

  tearDown(() async {
    await DatabaseHelper.closeForTests();
    await databaseDirectory.delete(recursive: true);
  });

  test('Medicine provider supports CRUD, schedules, and persistence', () async {
    final provider = MedicineProvider();
    await provider.load();
    final medicine = _medicine('Initial medicine');

    final id = await provider.add(medicine);
    expect(provider.medicines, hasLength(1));
    expect(provider.medicines.single.reminderTimes, ['08:00', '20:00']);

    await provider.update(
      medicine.copyWith(
        id: id,
        name: 'Updated medicine',
        reminderTimes: ['09:00'],
      ),
    );
    expect(provider.medicines.single.name, 'Updated medicine');
    expect(provider.medicines.single.reminderTimes, ['09:00']);

    await DatabaseHelper.closeForTests();
    await DatabaseHelper.useDatabaseFile(databasePath);
    await provider.load();
    expect(provider.medicines.single.name, 'Updated medicine');

    await provider.delete(id);
    expect(provider.medicines, isEmpty);
    provider.dispose();
  });

  test('Appointment provider supports CRUD and persistence', () async {
    final provider = AppointmentProvider();
    await provider.load();
    final appointment = _appointment('Initial doctor');

    final id = await provider.add(appointment);
    expect(provider.appointments, hasLength(1));

    await provider.update(
      Appointment(
        id: id,
        doctorName: 'Updated doctor',
        hospitalName: appointment.hospitalName,
        appointmentDate: appointment.appointmentDate,
        appointmentTime: appointment.appointmentTime,
      ),
    );
    expect(provider.appointments.single.doctorName, 'Updated doctor');

    await DatabaseHelper.closeForTests();
    await DatabaseHelper.useDatabaseFile(databasePath);
    await provider.load();
    expect(provider.appointments.single.doctorName, 'Updated doctor');

    await provider.delete(id);
    expect(provider.appointments, isEmpty);
    provider.dispose();
  });

  testWidgets('Medicine add button opens the medicine form', (tester) async {
    final medicineProvider = MedicineProvider();
    final notificationProvider = NotificationProvider()
      ..notificationsEnabled = false;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: medicineProvider),
          ChangeNotifierProvider.value(value: notificationProvider),
        ],
        child: MaterialApp(
          locale: const Locale('tr', 'TR'),
          supportedLocales: const [Locale('tr', 'TR'), Locale('en', 'US')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: _MedicineFlowHome(),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('open-medicine-form')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(AddMedicineScreen), findsOneWidget);

    final dateButtons = find.byType(OutlinedButton);
    expect(dateButtons, findsNWidgets(2));
    await tester.tap(dateButtons.first);
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.byType(TextButton).first);
    await tester.pumpAndSettle();

    await tester.tap(dateButtons.last);
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);

    medicineProvider.dispose();
    notificationProvider.dispose();
  });

  testWidgets('Appointment add button opens the appointment form', (
    tester,
  ) async {
    final appointmentProvider = AppointmentProvider();
    final notificationProvider = NotificationProvider()
      ..notificationsEnabled = false;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: appointmentProvider),
          ChangeNotifierProvider.value(value: notificationProvider),
        ],
        child: const MaterialApp(home: AppointmentsScreen()),
      ),
    );

    await tester.tap(find.text('Randevu Ekle').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Doktor adı'), findsOneWidget);

    appointmentProvider.dispose();
    notificationProvider.dispose();
  });
}

class _MedicineFlowHome extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        TextButton(
          key: const Key('open-medicine-form'),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddMedicineScreen()),
          ),
          child: const Text('İlaç Ekle'),
        ),
        TextButton(
          key: const Key('open-medicine-list'),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MedicinesScreen()),
          ),
          child: const Text('İlaç Listesi'),
        ),
      ],
    ),
  );
}

Medicine _medicine(String name) => Medicine(
  name: name,
  dosage: '1 tablet',
  medicineType: 'Tablet',
  frequency: 2,
  startDate: '2026-12-01',
  endDate: '2026-12-31',
  createdAt: DateTime.now().toIso8601String(),
  reminderTimes: const ['08:00', '20:00'],
);

Appointment _appointment(String doctorName) => Appointment(
  doctorName: doctorName,
  hospitalName: 'Test clinic',
  appointmentDate: '2026-12-20',
  appointmentTime: '10:00',
);
