enum ClaimStatus { pending, approved, rejected, escalated }

class ClaimModel {
  final String id;
  final String studentId;
  final String sessionId;
  final String reason;
  ClaimStatus status;
  final DateTime createdAt;

  ClaimModel({
    required this.id,
    required this.studentId,
    required this.sessionId,
    required this.reason,
    this.status = ClaimStatus.pending,
    required this.createdAt,
  });
}
