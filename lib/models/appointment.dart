class Appointment {
  final int? id;
  final String doctorName;
  final String hospitalName;
  final String appointmentDate;
  final String appointmentTime;
  final String description;

  const Appointment({
    this.id,
    required this.doctorName,
    required this.hospitalName,
    required this.appointmentDate,
    required this.appointmentTime,
    this.description = '',
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'doctor_name': doctorName,
    'hospital_name': hospitalName,
    'appointment_date': appointmentDate,
    'appointment_time': appointmentTime,
    'description': description,
  };

  factory Appointment.fromMap(Map<String, dynamic> map) => Appointment(
    id: map['id'] as int?,
    doctorName: map['doctor_name'] as String,
    hospitalName: map['hospital_name'] as String,
    appointmentDate: map['appointment_date'] as String,
    appointmentTime: map['appointment_time'] as String,
    description: (map['description'] as String?) ?? '',
  );

  DateTime get dateTime {
    final date = DateTime.tryParse(appointmentDate);
    final parts = appointmentTime.split(':');
    if (date == null || parts.length != 2) return DateTime.now();
    return DateTime(
      date.year,
      date.month,
      date.day,
      int.tryParse(parts[0]) ?? 0,
      int.tryParse(parts[1]) ?? 0,
    );
  }
}
