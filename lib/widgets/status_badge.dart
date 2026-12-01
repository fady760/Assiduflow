import 'package:flutter/material.dart';
import '../models/attendance_model.dart';
import '../models/claim_model.dart';
import '../models/user_model.dart';
import '../theme/app_theme.dart';

class StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  const StatusChip({super.key, required this.label, required this.color});

  factory StatusChip.attendance(AttendanceStatus s) =>
      StatusChip(label: attendanceLabel(s), color: attendanceColor(s));

  factory StatusChip.claim(ClaimStatus s) =>
      StatusChip(label: claimLabel(s), color: claimColor(s));

  factory StatusChip.role(UserRole r) =>
      StatusChip(label: roleLabel(r), color: roleColor(r));

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class UserAvatar extends StatelessWidget {
  final String name;
  final double size;
  final UserRole? role;
  const UserAvatar({super.key, required this.name, this.size = 38, this.role});

  @override
  Widget build(BuildContext context) {
    final initials = name
        .split(' ')
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0])
        .join()
        .toUpperCase();
    final color =
        role != null ? roleColor(role!) : Theme.of(context).colorScheme.primary;
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: color.withValues(alpha: 0.14),
      child: Text(
        initials,
        style: TextStyle(
          color: color,
          fontSize: size * 0.35,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
