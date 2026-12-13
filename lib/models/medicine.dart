class Medicine {
  final int? id;
  final String name;
  final String dosage;
  final String medicineType;
  final int frequency;
  final String startDate;
  final String endDate;
  final String description;
  final String createdAt;
  final List<String> reminderTimes;

  const Medicine({
    this.id,
    required this.name,
    required this.dosage,
    required this.medicineType,
    required this.frequency,
    required this.startDate,
    required this.endDate,
    this.description = '',
    required this.createdAt,
    this.reminderTimes = const [],
  });

  Medicine copyWith({
    int? id,
    String? name,
    String? dosage,
    String? medicineType,
    int? frequency,
    String? startDate,
    String? endDate,
    String? description,
    String? createdAt,
    List<String>? reminderTimes,
  }) {
    return Medicine(
      id: id ?? this.id,
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      medicineType: medicineType ?? this.medicineType,
      frequency: frequency ?? this.frequency,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      reminderTimes: reminderTimes ?? this.reminderTimes,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'dosage': dosage,
    'medicine_type': medicineType,
    'frequency': frequency,
    'start_date': startDate,
    'end_date': endDate,
    'description': description,
    'created_at': createdAt,
  };

  factory Medicine.fromMap(
    Map<String, dynamic> map, {
    List<String> reminderTimes = const [],
  }) {
    return Medicine(
      id: map['id'] as int?,
      name: map['name'] as String,
      dosage: map['dosage'] as String,
      medicineType: map['medicine_type'] as String,
      frequency: map['frequency'] as int,
      startDate: map['start_date'] as String,
      endDate: map['end_date'] as String,
      description: (map['description'] as String?) ?? '',
      createdAt: map['created_at'] as String,
      reminderTimes: reminderTimes,
    );
  }

  bool get isActive {
    final today = DateTime.now();
    final start = DateTime.tryParse(startDate);
    final end = DateTime.tryParse(endDate);
    if (start == null || end == null) return false;
    final todayDate = DateTime(today.year, today.month, today.day);
    return !todayDate.isBefore(start) && !todayDate.isAfter(end);
  }
}
