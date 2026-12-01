class AuditEntry {
  final String id;
  final String actor;
  final String action;
  final String detail;
  final DateTime timestamp;

  const AuditEntry({
    required this.id,
    required this.actor,
    required this.action,
    required this.detail,
    required this.timestamp,
  });
}
