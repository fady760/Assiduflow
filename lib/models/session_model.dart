class SessionModel {
  final String id;
  final String courseId;
  final String room;
  final int dayOfWeek; // 1=Mon..5=Fri
  final String startTime;
  final String endTime;

  const SessionModel({
    required this.id,
    required this.courseId,
    required this.room,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
  });
}
