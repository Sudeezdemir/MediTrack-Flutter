import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/medicine_provider.dart';
import '../utils/app_colors.dart';
import '../widgets/empty_state.dart';
import '../services/notification_service.dart';
import 'add_medicine_screen.dart';
import 'medicine_detail_screen.dart';

class MedicinesScreen extends StatefulWidget {
  const MedicinesScreen({super.key});
  @override
  State<MedicinesScreen> createState() => _MedicinesScreenState();
}

class _MedicinesScreenState extends State<MedicinesScreen> {
  String query = '';
  String filter = 'Tümü';

  Future<void> _openAddMedicine() => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const AddMedicineScreen()),
  );

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MedicineProvider>();
    var medicines = provider.medicines
        .where((m) => m.name.toLowerCase().contains(query.toLowerCase()))
        .toList();
    if (filter == 'Aktif')
      medicines = medicines.where((m) => m.isActive).toList();
    if (filter == 'Tamamlanan')
      medicines = medicines.where((m) => !m.isActive).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('İlaçlarım'),
        actions: [
          IconButton(
            tooltip: 'İlaç ekle',
            icon: const Icon(Icons.add),
            onPressed: _openAddMedicine,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              onChanged: (value) => setState(() => query = value),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'İlaç adına göre ara',
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Tümü', label: Text('Tümü')),
                ButtonSegment(value: 'Aktif', label: Text('Aktif')),
                ButtonSegment(value: 'Tamamlanan', label: Text('Tamamlanan')),
              ],
              selected: {filter},
              onSelectionChanged: (values) =>
                  setState(() => filter = values.first),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: provider.loading
                ? const Center(child: CircularProgressIndicator())
                : medicines.isEmpty
                ? EmptyState(
                    icon: Icons.medication_outlined,
                    title: 'İlaç bulunamadı',
                    message:
                        'Yeni bir ilaç ekleyerek takibinizi başlatabilirsiniz.',
                    actionLabel: 'İlaç Ekle',
                    onAction: _openAddMedicine,
                  )
                : RefreshIndicator(
                    onRefresh: provider.load,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: medicines.length,
                      itemBuilder: (_, index) {
                        final medicine = medicines[index];
                        return Card(
                          child: InkWell(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    MedicineDetailScreen(medicine: medicine),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryLight,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.medication_rounded,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          medicine.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 16,
                                          ),
                                        ),
                                        Text(
                                          '${medicine.dosage} • ${medicine.medicineType}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${medicine.startDate} — ${medicine.endDate}',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Chip(
                                        label: Text(
                                          medicine.isActive
                                              ? 'Aktif'
                                              : 'Tamamlandı',
                                        ),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      PopupMenuButton<String>(
                                        onSelected: (value) async {
                                          if (value == 'edit') {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    AddMedicineScreen(
                                                      medicine: medicine,
                                                    ),
                                              ),
                                            );
                                          } else if (value == 'delete') {
                                            final confirmed =
                                                await showDialog<bool>(
                                                  context: context,
                                                  builder: (_) => AlertDialog(
                                                    title: const Text(
                                                      'İlacı sil',
                                                    ),
                                                    content: Text(
                                                      '${medicine.name} silinsin mi?',
                                                    ),
                                                    actions: [
                                                      TextButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                              context,
                                                              false,
                                                            ),
                                                        child: const Text(
                                                          'Vazgeç',
                                                        ),
                                                      ),
                                                      FilledButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                              context,
                                                              true,
                                                            ),
                                                        child: const Text(
                                                          'Sil',
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                            if (confirmed == true) {
                                              var notificationFailure = false;
                                              if (medicine.id != null) {
                                                try {
                                                  await NotificationService
                                                      .instance
                                                      .cancelMedicineNotifications(
                                                        medicine.id!,
                                                      );
                                                } catch (_) {
                                                  notificationFailure = true;
                                                }
                                              }
                                              try {
                                                await provider.delete(
                                                  medicine.id!,
                                                );
                                              } catch (_) {
                                                if (context.mounted) {
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                        const SnackBar(
                                                          content: Text(
                                                            'İlaç silinemedi.',
                                                          ),
                                                        ),
                                                      );
                                                }
                                                return;
                                              }
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                      SnackBar(
                                                        content: Text(
                                                          notificationFailure
                                                              ? 'İlaç silindi; hatırlatma iptal edilemedi.'
                                                              : 'İlaç silindi.',
                                                        ),
                                                      ),
                                                    );
                                              }
                                            }
                                          }
                                        },
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(
                                            value: 'edit',
                                            child: Text('Düzenle'),
                                          ),
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: Text('Sil'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
