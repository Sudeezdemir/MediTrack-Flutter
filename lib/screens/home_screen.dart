import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/medicine_provider.dart';
import '../providers/appointment_provider.dart';
import '../providers/notification_provider.dart';
import '../models/medicine.dart';
import '../utils/app_colors.dart';
import '../models/medicine_log.dart';
import '../utils/dose_planner.dart';
import 'appointments_screen.dart';
import 'add_medicine_screen.dart';

class HomeScreen extends StatelessWidget {
  final void Function(int index) onNavigate;
  const HomeScreen({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<NotificationProvider>();
    final medicineProvider = context.watch<MedicineProvider>();
    final appointmentProvider = context.watch<AppointmentProvider>();
    final today = DateTime.now();
    final dateText = DateFormat('d MMMM yyyy, EEEE', 'tr_TR').format(today);

    final active = medicineProvider.medicines.where((m) => m.isActive).toList();
    final upcoming =
        appointmentProvider.appointments
            .where((a) => a.dateTime.isAfter(today))
            .toList()
          ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'MediTrack',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            Text(dateText, style: Theme.of(context).textTheme.labelMedium),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: CircleAvatar(
              backgroundColor: AppColors.primaryLight,
              child: Text(
                settings.userName.isEmpty
                    ? 'K'
                    : settings.userName[0].toUpperCase(),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await medicineProvider.load();
          await appointmentProvider.load();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text(
              'Hoş geldin, ${settings.userName}',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            FutureBuilder<List<MedicineLog>>(
              future: medicineProvider.logsForDate(
                DateFormat('yyyy-MM-dd').format(today),
              ),
              builder: (context, snapshot) {
                final logs = snapshot.data ?? const <MedicineLog>[];
                final taken = logs.where((log) => log.status == 'taken').length;
                final planned = active.fold<int>(
                  0,
                  (count, medicine) => count + medicine.reminderTimes.length,
                );
                final pending = (planned - taken).clamp(0, planned);
                return GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.55,
                  children: [
                    _SummaryCard(
                      title: 'Toplam İlaç',
                      value: '${medicineProvider.medicines.length}',
                      icon: Icons.medication_rounded,
                      color: AppColors.primary,
                    ),
                    _SummaryCard(
                      title: 'Bugünkü Hatırlatma',
                      value: '$planned',
                      icon: Icons.notifications_active_outlined,
                      color: AppColors.navy,
                    ),
                    _SummaryCard(
                      title: 'Alınan',
                      value: '$taken',
                      icon: Icons.check_circle_outline,
                      color: AppColors.softGreen,
                    ),
                    _SummaryCard(
                      title: 'Bekleyen',
                      value: '$pending',
                      icon: Icons.schedule_outlined,
                      color: Colors.orange,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 10),
            _NextReminderCard(medicines: active),
            const SizedBox(height: 18),
            Text(
              'Hızlı İşlemler',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: MediaQuery.sizeOf(context).width >= 600 ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: MediaQuery.sizeOf(context).width >= 600
                  ? .95
                  : 1.65,
              children: [
                _QuickAction(
                  icon: Icons.add_circle_outline,
                  label: 'İlaç Ekle',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AddMedicineScreen(),
                    ),
                  ),
                ),
                _QuickAction(
                  icon: Icons.medication_outlined,
                  label: 'İlaçlarım',
                  onTap: () => onNavigate(1),
                ),
                _QuickAction(
                  icon: Icons.calendar_month_outlined,
                  label: 'Takvim',
                  onTap: () => onNavigate(2),
                ),
                _QuickAction(
                  icon: Icons.event_available_outlined,
                  label: 'Randevu Ekle',
                  onTap: () => showAppointmentForm(context),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'Bugünün Programı',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (active.isEmpty)
              const Card(
                child: ListTile(
                  leading: Icon(Icons.check_circle_outline),
                  title: Text('Bugün planlanmış ilaç yok'),
                ),
              )
            else
              FutureBuilder<List<MedicineLog>>(
                future: medicineProvider.logsForDate(
                  DateFormat('yyyy-MM-dd').format(today),
                ),
                builder: (context, snapshot) {
                  final logs = snapshot.data ?? const <MedicineLog>[];
                  final items = active.expand<Widget>((medicine) {
                    if (medicine.reminderTimes.isEmpty) return const <Widget>[];
                    return medicine.reminderTimes.map((time) {
                      final log = logs.where(
                        (item) =>
                            item.medicineId == medicine.id &&
                            item.scheduledTime == time,
                      );
                      final status = log.isEmpty ? 'pending' : log.first.status;
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: status == 'taken'
                                ? const Color(0xFFE4F3EA)
                                : AppColors.primaryLight,
                            child: Icon(
                              status == 'taken'
                                  ? Icons.check
                                  : Icons.medication,
                              color: status == 'taken'
                                  ? AppColors.softGreen
                                  : AppColors.primary,
                            ),
                          ),
                          title: Text(
                            medicine.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${medicine.dosage} • $time • ${status == 'taken'
                                ? 'Alındı'
                                : status == 'skipped'
                                ? 'Atlandı'
                                : 'Bekliyor'}',
                          ),
                          trailing: status == 'taken'
                              ? const Icon(
                                  Icons.check_circle,
                                  color: AppColors.softGreen,
                                )
                              : FilledButton(
                                  onPressed: () async {
                                    await medicineProvider.setLogStatus(
                                      medicine.id!,
                                      DateFormat('yyyy-MM-dd').format(today),
                                      time,
                                      'taken',
                                    );
                                  },
                                  child: const Text('Aldım'),
                                ),
                        ),
                      );
                    });
                  }).toList();
                  return Column(children: items);
                },
              ),
            const SizedBox(height: 12),
            Text(
              'Yaklaşan Randevu',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (upcoming.isEmpty)
              const Card(
                child: ListTile(
                  leading: Icon(Icons.event_note_outlined),
                  title: Text('Yaklaşan randevu bulunmuyor'),
                ),
              )
            else
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.local_hospital_outlined,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    upcoming.first.doctorName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(upcoming.first.hospitalName),
                  trailing: Text(
                    DateFormat('d MMM\nHH:mm').format(upcoming.first.dateTime),
                    textAlign: TextAlign.right,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title, value;
  final IconData icon;
  final Color color;
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(title, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    ),
  );
}

class _NextReminderCard extends StatelessWidget {
  final List<Medicine> medicines;
  const _NextReminderCard({required this.medicines});
  @override
  Widget build(BuildContext context) {
    final nextDose = findNextDose(medicines, DateTime.now());
    final title = nextDose == null
        ? 'Hatırlatma bulunmuyor'
        : '${nextDose.time} • ${nextDose.medicineName}';
    return Card(
      color: AppColors.navy,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        leading: const CircleAvatar(
          backgroundColor: Colors.white24,
          child: Icon(Icons.access_alarm, color: Colors.white),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Text(
          nextDose == null
              ? 'İlaç eklediğinizde sıradaki doz burada görünür.'
              : nextDose.dosage,
          style: const TextStyle(color: Colors.white70),
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Column(
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.primary),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: const TextStyle(fontSize: 12),
        ),
      ],
    ),
  );
}
