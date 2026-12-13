import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/appointment.dart';
import '../providers/appointment_provider.dart';
import '../services/notification_service.dart';
import '../utils/app_colors.dart';
import '../widgets/empty_state.dart';

class AppointmentsScreen extends StatelessWidget {
  const AppointmentsScreen({super.key});

  Future<void> openForm(
    BuildContext context, {
    Appointment? appointment,
  }) async {
    var saving = false;
    final doctor = TextEditingController(text: appointment?.doctorName ?? '');
    final hospital = TextEditingController(
      text: appointment?.hospitalName ?? '',
    );
    final description = TextEditingController(
      text: appointment?.description ?? '',
    );
    var date = appointment == null
        ? DateTime.now().add(const Duration(days: 1))
        : appointment.dateTime;
    var time = TimeOfDay.fromDateTime(date);
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (_, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Form(
            key: formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              shrinkWrap: true,
              children: [
                Text(
                  appointment == null ? 'Randevu Ekle' : 'Randevuyu Düzenle',
                  style: Theme.of(sheetContext).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: doctor,
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Doktor adı gereklidir'
                      : null,
                  decoration: const InputDecoration(labelText: 'Doktor adı'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: hospital,
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Hastane adı gereklidir'
                      : null,
                  decoration: const InputDecoration(
                    labelText: 'Hastane / klinik',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final result = await showDatePicker(
                            context: sheetContext,
                            initialDate: date,
                            firstDate: DateTime.now(),
                            lastDate: DateTime(2100),
                          );
                          if (result != null)
                            setSheetState(() => date = result);
                        },
                        icon: const Icon(Icons.calendar_today),
                        label: Text(DateFormat('d MMM yyyy').format(date)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final result = await showTimePicker(
                            context: sheetContext,
                            initialTime: time,
                          );
                          if (result != null)
                            setSheetState(() => time = result);
                        },
                        icon: const Icon(Icons.schedule),
                        label: Text(time.format(sheetContext)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: description,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Açıklama'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                    setSheetState(() => saving = true);
                    try {
                    if (!formKey.currentState!.validate()) return;
                    final item = Appointment(
                      id: appointment?.id,
                      doctorName: doctor.text.trim(),
                      hospitalName: hospital.text.trim(),
                      appointmentDate: DateFormat('yyyy-MM-dd').format(date),
                      appointmentTime:
                          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                      description: description.text.trim(),
                    );
                    final provider = sheetContext.read<AppointmentProvider>();
                    if (appointment == null) {
                      final id = await provider.add(item);
                      await NotificationService.instance
                          .scheduleAppointmentNotification(
                            AppointmentData(
                              id: id,
                              doctorName: item.doctorName,
                              date: item.appointmentDate,
                              time: item.appointmentTime,
                            ),
                          );
                    } else {
                      await provider.update(item);
                      await NotificationService.instance
                          .cancelAppointmentNotification(item.id!);
                      await NotificationService.instance
                          .scheduleAppointmentNotification(
                            AppointmentData(
                              id: item.id!,
                              doctorName: item.doctorName,
                              date: item.appointmentDate,
                              time: item.appointmentTime,
                            ),
                          );
                    }
                    if (context.mounted) {
                      Navigator.pop(sheetContext);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            appointment == null
                                ? 'Randevu oluşturuldu'
                                : 'Randevu güncellendi',
                          ),
                        ),
                      );
                    }
                    } catch (_) {
                      if (sheetContext.mounted) {
                        ScaffoldMessenger.of(sheetContext).showSnackBar(
                          const SnackBar(
                            content: Text('Randevu kaydedilirken bir hata oluştu.'),
                          ),
                        );
                      }
                    } finally {
                      saving = false;
                    }
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: Text(
                    appointment == null
                        ? 'Randevu Oluştur'
                        : 'Değişiklikleri Kaydet',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppointmentProvider>();
    final upcoming = provider.appointments
        .where((a) => a.dateTime.isAfter(DateTime.now()))
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Doktor Randevularım'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => openForm(context),
          ),
        ],
      ),
      body: provider.loading
          ? const Center(child: CircularProgressIndicator())
          : provider.appointments.isEmpty
          ? EmptyState(
              icon: Icons.event_available_outlined,
              title: 'Randevu bulunmuyor',
              message: 'Sağlık randevunuzu ekleyerek hatırlatma alabilirsiniz.',
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final item in provider.appointments)
                  Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: upcoming.contains(item)
                            ? AppColors.primaryLight
                            : Colors.grey.shade200,
                        child: const Icon(
                          Icons.local_hospital_outlined,
                          color: AppColors.primary,
                        ),
                      ),
                      title: Text(
                        'Dr. ${item.doctorName}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        '${item.hospitalName}\n${DateFormat('d MMMM yyyy, HH:mm', 'tr_TR').format(item.dateTime)}',
                      ),
                      isThreeLine: true,
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) async {
                          if (value == 'edit') {
                            await openForm(context, appointment: item);
                            if (!context.mounted) return;
                          }
                          if (value == 'delete') {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (_) => AlertDialog(
                                title: const Text('Randevuyu sil'),
                                content: const Text('Bu randevu silinsin mi?'),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, false),
                                    child: const Text('Vazgeç'),
                                  ),
                                  FilledButton(
                                    onPressed: () =>
                                        Navigator.pop(context, true),
                                    child: const Text('Sil'),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed == true) {
                              await NotificationService.instance
                                  .cancelAppointmentNotification(item.id!);
                              if (!context.mounted) return;
                              await provider.delete(item.id!);
                            }
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Düzenle')),
                          PopupMenuItem(value: 'delete', child: Text('Sil')),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Randevu Ekle'),
      ),
    );
  }
}
