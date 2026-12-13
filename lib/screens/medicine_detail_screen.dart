import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/medicine.dart';
import '../providers/medicine_provider.dart';
import '../services/notification_service.dart';
import '../utils/app_colors.dart';
import 'add_medicine_screen.dart';

class MedicineDetailScreen extends StatelessWidget {
  final Medicine medicine;
  const MedicineDetailScreen({super.key, required this.medicine});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('İlaç Detayı'),
        actions: [
          IconButton(
            tooltip: 'Düzenle',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => AddMedicineScreen(medicine: medicine),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 32,
                    backgroundColor: AppColors.primaryLight,
                    child: Icon(
                      Icons.medication_rounded,
                      size: 34,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    medicine.name,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    medicine.isActive
                        ? 'Aktif kullanım'
                        : 'Kullanım tamamlandı',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                _DetailRow(label: 'Doz', value: medicine.dosage),
                _DetailRow(label: 'Tür', value: medicine.medicineType),
                _DetailRow(
                  label: 'Sıklık',
                  value: '${medicine.frequency} kez/gün',
                ),
                _DetailRow(label: 'Başlangıç', value: medicine.startDate),
                _DetailRow(label: 'Bitiş', value: medicine.endDate),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.notifications_outlined,
                color: AppColors.primary,
              ),
              title: const Text('Hatırlatma Saatleri'),
              subtitle: Text(
                medicine.reminderTimes.isEmpty
                    ? 'Saat seçilmedi'
                    : medicine.reminderTimes.join(' • '),
              ),
            ),
          ),
          if (medicine.description.isNotEmpty)
            Card(
              child: ListTile(
                leading: const Icon(Icons.notes_outlined),
                title: const Text('Açıklama'),
                subtitle: Text(medicine.description),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AddMedicineScreen(medicine: medicine),
              ),
            ),
            icon: const Icon(Icons.edit),
            label: const Text('Bilgileri Düzenle'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('İlacı sil'),
                  content: const Text('Bu ilaç ve hatırlatmaları silinsin mi?'),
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
              if (confirmed == true) {
                var notificationFailure = false;
                if (medicine.id != null) {
                  try {
                    await NotificationService.instance
                        .cancelMedicineNotifications(medicine.id!);
                  } catch (_) {
                    notificationFailure = true;
                  }
                }
                if (!context.mounted) return;
                try {
                  await context.read<MedicineProvider>().delete(medicine.id!);
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('İlaç silinemedi.')),
                    );
                  }
                  return;
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        notificationFailure
                            ? 'İlaç silindi; hatırlatma iptal edilemedi.'
                            : 'İlaç silindi.',
                      ),
                    ),
                  );
                  Navigator.pop(context);
                }
              }
            },
            icon: const Icon(Icons.delete_outline),
            label: const Text('İlacı Sil'),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}
