class MedicineSchedule {
  final int? id;
  final int medicineId;
  final String reminderTime;
  final bool isActive;

  const MedicineSchedule({
    this.id,
    required this.medicineId,
    required this.reminderTime,
    this.isActive = true,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'medicine_id': medicineId,
    'reminder_time': reminderTime,
    'is_active': isActive ? 1 : 0,
  };

  factory MedicineSchedule.fromMap(Map<String, dynamic> map) =>
      MedicineSchedule(
        id: map['id'] as int?,
        medicineId: map['medicine_id'] as int,
        reminderTime: map['reminder_time'] as String,
        isActive: (map['is_active'] as int) == 1,
      );
}
