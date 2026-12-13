import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/appointment.dart';
import '../providers/appointment_provider.dart';
import '../providers/notification_provider.dart';
import '../services/notification_service.dart';
import '../utils/app_colors.dart';
import '../widgets/empty_state.dart';

Future<void> showAppointmentForm(
  BuildContext context, {
  Appointment? appointment,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _AppointmentForm(
      appointment: appointment,
      onSaved: (notificationFailed) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              notificationFailed
                  ? 'Randevu kaydedildi; hatırlatma planlanamadı.'
                  : appointment == null
                  ? 'Randevu oluşturuldu'
                  : 'Randevu güncellendi',
            ),
          ),
        );
      },
    ),
  );
}

class _AppointmentForm extends StatefulWidget {
  const _AppointmentForm({required this.appointment, required this.onSaved});

  final Appointment? appointment;
  final ValueChanged<bool> onSaved;

  @override
  State<_AppointmentForm> createState() => _AppointmentFormState();
}

class _AppointmentFormState extends State<_AppointmentForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _doctor;
  late final TextEditingController _hospital;
  late final TextEditingController _description;
  late DateTime _date;
  late TimeOfDay _time;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final appointment = widget.appointment;
    _doctor = TextEditingController(text: appointment?.doctorName ?? '');
    _hospital = TextEditingController(text: appointment?.hospitalName ?? '');
    _description = TextEditingController(text: appointment?.description ?? '');
    _date =
        appointment?.dateTime ?? DateTime.now().add(const Duration(days: 1));
    _time = TimeOfDay.fromDateTime(_date);
  }

  @override
  void dispose() {
    _doctor.dispose();
    _hospital.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final appointment = Appointment(
      id: widget.appointment?.id,
      doctorName: _doctor.text.trim(),
      hospitalName: _hospital.text.trim(),
      appointmentDate: DateFormat('yyyy-MM-dd').format(_date),
      appointmentTime:
          '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}',
      description: _description.text.trim(),
    );

    late final int id;
    final notificationSettings = context.read<NotificationProvider>();
    try {
      final provider = context.read<AppointmentProvider>();
      if (widget.appointment == null) {
        id = await provider.add(appointment);
      } else {
        id = widget.appointment!.id!;
        await provider.update(appointment);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Randevu kaydedilemedi.')));
        setState(() => _saving = false);
      }
      return;
    }

    var notificationFailed = false;
    try {
      if (widget.appointment != null) {
        await NotificationService.instance.cancelAppointmentNotification(id);
      }
      if (notificationSettings.notificationsEnabled) {
        await NotificationService.instance.scheduleAppointmentNotification(
          AppointmentData(
            id: id,
            doctorName: appointment.doctorName,
            date: appointment.appointmentDate,
            time: appointment.appointmentTime,
          ),
        );
      }
    } catch (_) {
      notificationFailed = true;
    }

    if (mounted) widget.onSaved(notificationFailed);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Form(
        key: _formKey,
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              widget.appointment == null ? 'Randevu Ekle' : 'Randevuyu Düzenle',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _doctor,
              textCapitalization: TextCapitalization.words,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Doktor adı gereklidir'
                  : null,
              decoration: const InputDecoration(labelText: 'Doktor adı'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _hospital,
              textCapitalization: TextCapitalization.words,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Hastane veya klinik adı gereklidir'
                  : null,
              decoration: const InputDecoration(labelText: 'Hastane / klinik'),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final dateButton = OutlinedButton.icon(
                  onPressed: () async {
                    final selected = await showDatePicker(
                      context: context,
                      initialDate: _date.isBefore(DateTime.now())
                          ? DateTime.now()
                          : _date,
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2100),
                    );
                    if (selected != null) setState(() => _date = selected);
                  },
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(DateFormat('d MMM yyyy').format(_date)),
                );
                final timeButton = OutlinedButton.icon(
                  onPressed: () async {
                    final selected = await showTimePicker(
                      context: context,
                      initialTime: _time,
                    );
                    if (selected != null) setState(() => _time = selected);
                  },
                  icon: const Icon(Icons.schedule_outlined),
                  label: Text(_time.format(context)),
                );
                if (constraints.maxWidth < 360) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [dateButton, timeButton],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: dateButton),
                    const SizedBox(width: 8),
                    Expanded(child: timeButton),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Açıklama (isteğe bağlı)',
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      widget.appointment == null
                          ? 'Randevuyu Kaydet'
                          : 'Değişiklikleri Kaydet',
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppointmentsScreen extends StatelessWidget {
  const AppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppointmentProvider>();
    final now = DateTime.now();
    final upcoming = provider.appointments
        .where((appointment) => appointment.dateTime.isAfter(now))
        .toList();
    final past =
        provider.appointments
            .where((appointment) => !appointment.dateTime.isAfter(now))
            .toList()
          ..sort((a, b) => b.dateTime.compareTo(a.dateTime));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Doktor Randevularım'),
        actions: [
          IconButton(
            tooltip: 'Randevu ekle',
            onPressed: () => showAppointmentForm(context),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: provider.loading
          ? const Center(child: CircularProgressIndicator())
          : provider.error != null
          ? Center(child: Text(provider.error!))
          : provider.appointments.isEmpty
          ? EmptyState(
              icon: Icons.event_available_outlined,
              title: 'Randevu bulunmuyor',
              message: 'Sağlık randevunuzu ekleyerek hatırlatma alabilirsiniz.',
              actionLabel: 'Randevu Ekle',
              onAction: () => showAppointmentForm(context),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (upcoming.isNotEmpty) ...[
                  Text(
                    'Yaklaşan randevular',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  for (final item in upcoming)
                    _appointmentCard(context, item, provider),
                ],
                if (past.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Geçmiş randevular',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  for (final item in past)
                    _appointmentCard(context, item, provider),
                ],
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAppointmentForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Randevu Ekle'),
      ),
    );
  }

  Widget _appointmentCard(
    BuildContext context,
    Appointment item,
    AppointmentProvider provider,
  ) {
    final upcoming = item.dateTime.isAfter(DateTime.now());
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: upcoming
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
              await showAppointmentForm(context, appointment: item);
              return;
            }
            if (value != 'delete' || item.id == null) return;
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('Randevuyu sil'),
                content: const Text('Bu randevu silinsin mi?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Vazgeç'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Sil'),
                  ),
                ],
              ),
            );
            if (confirmed != true) return;
            try {
              await NotificationService.instance.cancelAppointmentNotification(
                item.id!,
              );
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Bildirim iptal edilemedi; randevu siliniyor.',
                    ),
                  ),
                );
              }
            }
            try {
              await provider.delete(item.id!);
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Randevu silinemedi.')),
                );
              }
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Düzenle')),
            PopupMenuItem(value: 'delete', child: Text('Sil')),
          ],
        ),
      ),
    );
  }
}
