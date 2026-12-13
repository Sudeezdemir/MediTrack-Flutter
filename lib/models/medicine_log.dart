class MedicineLog {
  final int? id;
  final int medicineId;
  final String scheduledDate;
  final String scheduledTime;
  final String status;
  final String? completedAt;

  const MedicineLog({
    this.id,
    required this.medicineId,
    required this.scheduledDate,
    required this.scheduledTime,
    required this.status,
    this.completedAt,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'medicine_id': medicineId,
    'scheduled_date': scheduledDate,
    'scheduled_time': scheduledTime,
    'status': status,
    'completed_at': completedAt,
  };

  factory MedicineLog.fromMap(Map<String, dynamic> map) => MedicineLog(
    id: map['id'] as int?,
    medicineId: map['medicine_id'] as int,
    scheduledDate: map['scheduled_date'] as String,
    scheduledTime: map['scheduled_time'] as String,
    status: map['status'] as String,
    completedAt: map['completed_at'] as String?,
  );
}
