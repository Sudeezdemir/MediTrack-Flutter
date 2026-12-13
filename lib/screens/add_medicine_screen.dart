import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/medicine.dart';
import '../providers/medicine_provider.dart';
import '../providers/notification_provider.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';

class AddMedicineScreen extends StatefulWidget {
  final Medicine? medicine;
  const AddMedicineScreen({super.key, this.medicine});
  @override
  State<AddMedicineScreen> createState() => _AddMedicineScreenState();
}

class _AddMedicineScreenState extends State<AddMedicineScreen> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final dosage = TextEditingController();
  final description = TextEditingController();
  String medicineType = 'Tablet';
  int frequency = 1;
  DateTime start = DateTime.now();
  DateTime end = DateTime.now().add(const Duration(days: 7));
  final List<TimeOfDay> times = [];
  bool catalogLoading = false;
  bool saving = false;
  List<ApiMedicine> catalog = const [];

  @override
  void initState() {
    super.initState();
    final medicine = widget.medicine;
    if (medicine != null) {
      name.text = medicine.name;
      dosage.text = medicine.dosage;
      description.text = medicine.description;
      medicineType = medicine.medicineType;
      frequency = medicine.frequency;
      start = DateTime.tryParse(medicine.startDate) ?? start;
      end = DateTime.tryParse(medicine.endDate) ?? end;
      for (final time in medicine.reminderTimes) {
        final parts = time.split(':');
        if (parts.length == 2)
          times.add(
            TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
          );
      }
    }
  }

  @override
  void dispose() {
    name.dispose();
    dosage.dispose();
    description.dispose();
    super.dispose();
  }

  Future<void> pickDate(bool isStart) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: isStart ? start : end,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('tr', 'TR'),
    );
    if (selected != null)
      setState(() {
        if (isStart)
          start = selected;
        else
          end = selected;
      });
  }

  Future<void> pickTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
    );
    if (selected != null && !times.contains(selected))
      setState(() => times.add(selected));
  }

  Future<void> editTime(TimeOfDay oldTime) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: oldTime,
    );
    if (selected != null) {
      setState(() {
        times.remove(oldTime);
        if (!times.contains(selected)) times.add(selected);
      });
    }
  }

  Future<void> searchCatalog() async {
    setState(() => catalogLoading = true);
    final result = await ApiService().fetchMedicineCatalog();
    if (!mounted) return;
    setState(() {
      catalog = result
          .where(
            (item) => item.name.toLowerCase().contains(name.text.toLowerCase()),
          )
          .toList();
      catalogLoading = false;
    });
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Örnek İlaç Kataloğu',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              if (catalog.isEmpty)
                const ListTile(title: Text('Katalogda eşleşen ilaç bulunamadı'))
              else
                ...catalog
                    .take(6)
                    .map(
                      (item) => ListTile(
                        title: Text(item.name),
                        subtitle: Text(item.description),
                        trailing: const Icon(Icons.add),
                        onTap: () {
                          setState(() {
                            name.text = item.name;
                            medicineType = item.category;
                          });
                          Navigator.pop(context);
                        },
                      ),
                    ),
              const Text(
                'Bu katalog yalnızca bilgilendirme amaçlıdır.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> save() async {
    if (saving) return;
    if (!formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Zorunlu alanları kontrol edin')),
      );
      return;
    }
    if (start.isAfter(end)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Başlangıç tarihi bitiş tarihinden sonra olamaz'),
        ),
      );
      return;
    }
    if (times.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('En az bir hatırlatma saati seçmelisiniz'),
        ),
      );
      return;
    }

    times.sort(
      (a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute),
    );
    final reminderTimes = times
        .map(
          (time) =>
              '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
        )
        .toList();
    final medicine = Medicine(
      id: widget.medicine?.id,
      name: name.text.trim(),
      dosage: dosage.text.trim(),
      medicineType: medicineType,
      frequency: frequency,
      startDate: DateFormat('yyyy-MM-dd').format(start),
      endDate: DateFormat('yyyy-MM-dd').format(end),
      description: description.text.trim(),
      createdAt: widget.medicine?.createdAt ?? DateTime.now().toIso8601String(),
      reminderTimes: reminderTimes,
    );

    setState(() => saving = true);
    try {
      final provider = context.read<MedicineProvider>();
      final settings = context.read<NotificationProvider>();
      final medicineId = widget.medicine == null
          ? await provider.add(medicine)
          : await (() async {
              await provider.update(medicine);
              return widget.medicine!.id!;
            })();

      var notificationFailure = false;
      try {
        if (settings.notificationsEnabled) {
          await NotificationService.instance.scheduleMedicineNotifications(
            medicineId: medicineId,
            medicineName: medicine.name,
            endDate: medicine.endDate,
            times: reminderTimes,
          );
        } else {
          await NotificationService.instance.cancelMedicineNotifications(
            medicineId,
          );
        }
      } catch (_) {
        notificationFailure = true;
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            notificationFailure
                ? 'İlaç kaydedildi; hatırlatma planlanamadı.'
                : widget.medicine == null
                ? 'İlaç başarıyla eklendi'
                : 'İlaç bilgileri güncellendi',
          ),
        ),
      );
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('İlaç kaydedilirken bir hata oluştu.')),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.medicine == null ? 'İlaç Ekle' : 'İlacı Düzenle'),
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: name,
              textCapitalization: TextCapitalization.sentences,
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'İlaç adı zorunludur' : null,
              decoration: InputDecoration(
                labelText: 'İlaç adı',
                suffixIcon: IconButton(
                  icon: catalogLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.manage_search),
                  onPressed: catalogLoading ? null : searchCatalog,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: dosage,
              keyboardType: TextInputType.text,
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Geçerli bir doz girin'
                  : null,
              decoration: const InputDecoration(
                labelText: 'Doz / kullanım miktarı',
                hintText: 'Örn. 1 tablet',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: medicineType,
              decoration: const InputDecoration(labelText: 'İlaç türü'),
              items: const [
                'Tablet',
                'Kapsül',
                'Şurup',
                'Enjeksiyon',
                'Damla',
                'Diğer',
              ].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) => setState(() => medicineType = v!),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: frequency,
              decoration: const InputDecoration(
                labelText: 'Günlük kullanım sıklığı',
              ),
              items: List.generate(6, (i) => i + 1)
                  .map(
                    (v) =>
                        DropdownMenuItem(value: v, child: Text('$v kez/gün')),
                  )
                  .toList(),
              onChanged: (v) => setState(() => frequency = v!),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => pickDate(true),
                    icon: const Icon(Icons.calendar_today),
                    label: Text(
                      'Başlangıç\n${DateFormat('d MMM yyyy').format(start)}',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => pickDate(false),
                    icon: const Icon(Icons.event),
                    label: Text(
                      'Bitiş\n${DateFormat('d MMM yyyy').format(end)}',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Hatırlatma Saatleri',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...times.map(
                  (time) => InputChip(
                    label: Text(time.format(context)),
                    onPressed: () => editTime(time),
                    onDeleted: () => setState(() => times.remove(time)),
                  ),
                ),
                ActionChip(
                  avatar: const Icon(Icons.add, size: 18),
                  label: const Text('Saat ekle'),
                  onPressed: pickTime,
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: description,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Açıklama (isteğe bağlı)',
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: saving ? null : save,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              child: saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      widget.medicine == null
                          ? 'İlacı Kaydet'
                          : 'Değişiklikleri Kaydet',
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
