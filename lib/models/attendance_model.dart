enum AttendanceStatus { present, absent, late_, excused }

class AttendanceModel {
  final String id;
  final String studentId;
  final String sessionId;
  AttendanceStatus status;
  String declaredBy; // 'qr', 'student', 'teacher'
  bool validated;
  final DateTime date;

  AttendanceModel({
    required this.id,
    required this.studentId,
    required this.sessionId,
    required this.status,
    this.declaredBy = 'teacher',
    this.validated = true,
    required this.date,
  });
}
