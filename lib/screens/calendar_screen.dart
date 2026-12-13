import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../providers/medicine_provider.dart';
import '../utils/app_colors.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime focused = DateTime.now();
  DateTime selected = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MedicineProvider>();
    final dateKey = DateFormat('yyyy-MM-dd').format(selected);
    final dayMedicines = provider.medicines.where((medicine) {
      final start = DateTime.tryParse(medicine.startDate);
      final end = DateTime.tryParse(medicine.endDate);
      return start != null &&
          end != null &&
          !selected.isBefore(start) &&
          !selected.isAfter(end);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('İlaç Takvimi')),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: TableCalendar(
              locale: 'tr_TR',
              firstDay: DateTime.utc(2020),
              lastDay: DateTime.utc(2100),
              focusedDay: focused,
              selectedDayPredicate: (day) => isSameDay(selected, day),
              calendarFormat: CalendarFormat.month,
              eventLoader: (day) {
                return provider.medicines.where((medicine) {
                  final start = DateTime.tryParse(medicine.startDate);
                  final end = DateTime.tryParse(medicine.endDate);
                  return start != null &&
                      end != null &&
                      !day.isBefore(start) &&
                      !day.isAfter(end);
                }).toList();
              },
              availableCalendarFormats: const {
                CalendarFormat.month: 'Aylık',
                CalendarFormat.week: 'Haftalık',
              },
              onDaySelected: (selectedDay, focusedDay) => setState(() {
                selected = selectedDay;
                focused = focusedDay;
              }),
              onPageChanged: (day) => focused = day,
              headerStyle: const HeaderStyle(
                formatButtonVisible: true,
                titleCentered: true,
              ),
              calendarStyle: const CalendarStyle(
                todayDecoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                todayTextStyle: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
                selectedDecoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    DateFormat('d MMMM yyyy, EEEE', 'tr_TR').format(selected),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                Text(
                  '${dayMedicines.length} ilaç',
                  style: const TextStyle(color: AppColors.primary),
                ),
              ],
            ),
          ),
          Expanded(
            child: dayMedicines.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.event_available_outlined, size: 48),
                        SizedBox(height: 8),
                        Text('Bu güne ait ilaç yok'),
                      ],
                    ),
                  )
                : FutureBuilder<List<dynamic>>(
                    future: provider.logsForDate(dateKey),
                    builder: (_, snapshot) {
                      final logs = snapshot.data ?? const <dynamic>[];
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        children: [
                          for (final medicine in dayMedicines)
                            for (final time in medicine.reminderTimes)
                              Builder(
                                builder: (context) {
                                  final log = logs
                                      .cast<dynamic>()
                                      .where(
                                        (item) =>
                                            item.medicineId == medicine.id &&
                                            item.scheduledTime == time,
                                      )
                                      .toList();
                                  final status = log.isEmpty
                                      ? 'pending'
                                      : log.first.status as String;
                                  return Card(
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: status == 'taken'
                                            ? const Color(0xFFE4F3EA)
                                            : status == 'skipped'
                                            ? const Color(0xFFFFEDEC)
                                            : AppColors.primaryLight,
                                        child: Icon(
                                          status == 'taken'
                                              ? Icons.check
                                              : status == 'skipped'
                                              ? Icons.close
                                              : Icons.schedule,
                                          color: status == 'taken'
                                              ? AppColors.softGreen
                                              : status == 'skipped'
                                              ? Colors.red
                                              : AppColors.primary,
                                        ),
                                      ),
                                      title: Text(
                                        medicine.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '$time • ${medicine.dosage}',
                                      ),
                                      trailing: PopupMenuButton<String>(
                                        initialValue: status,
                                        onSelected: (value) async {
                                          await provider.setLogStatus(
                                            medicine.id!,
                                            dateKey,
                                            time,
                                            value,
                                          );
                                          setState(() {});
                                        },
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(
                                            value: 'taken',
                                            child: Text('Alındı'),
                                          ),
                                          PopupMenuItem(
                                            value: 'skipped',
                                            child: Text('Atlandı'),
                                          ),
                                          PopupMenuItem(
                                            value: 'pending',
                                            child: Text('Bekliyor'),
                                          ),
                                        ],
                                        child: Text(
                                          status == 'taken'
                                              ? 'Alındı'
                                              : status == 'skipped'
                                              ? 'Atlandı'
                                              : 'Bekliyor',
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
