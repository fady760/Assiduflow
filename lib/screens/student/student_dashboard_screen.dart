import 'package:flutter/material.dart';
import '../../models/attendance_model.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/qr_widgets.dart';
import '../../widgets/status_badge.dart';

class StudentDashboardScreen extends StatelessWidget {
  const StudentDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final user = state.currentUser!;
    final data = state.data;
    final rate = data.attendanceRate(user.id);
    final minRule = data.rules.minAttendanceRate;
    final records = data.attendanceForStudent(user.id);
    final badges = data.badgesForStudent(user.id);

    final presentCount = records
        .where((a) =>
            a.status == AttendanceStatus.present ||
            a.status == AttendanceStatus.excused)
        .length;
    final lateCount =
        records.where((a) => a.status == AttendanceStatus.late_).length;
    final absentCount =
        records.where((a) => a.status == AttendanceStatus.absent).length;

    final rateColor = rate >= minRule
        ? AppColors.success
        : rate >= (minRule - 15)
            ? AppColors.warning
            : AppColors.danger;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Greeting + QR Icon Button
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hi, ${user.name.split(' ').first} 👋',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (user.groupId != null)
                    Text(
                      user.groupId!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: () => showStudentQrSheet(context, state),
              icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
              label: const Text('Scan QR'),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Live QR Check-in Banner (only when active)
        if (data.isQrActive) ...[
          Card(
            color: AppColors.success.withValues(alpha: 0.08),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: AppColors.success.withValues(alpha: 0.35)),
            ),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.qr_code_2_rounded,
                  color: AppColors.success,
                  size: 26,
                ),
              ),
              title: Text(
                '${data.sessionCourseName(data.activeQrSessionId!)} QR Live',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              subtitle: const Text(
                'Tap to check in',
                style: TextStyle(fontSize: 12, color: AppColors.success),
              ),
              trailing: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.success),
                onPressed: () => showStudentQrSheet(context, state),
                child: const Text('Check In'),
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Attendance Summary Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                SizedBox(
                  width: 68,
                  height: 68,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: rate / 100,
                        strokeWidth: 7,
                        strokeCap: StrokeCap.round,
                        backgroundColor: AppColors.border,
                        color: rateColor,
                      ),
                      Text(
                        '${rate.round()}%',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Attendance',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Min ${minRule.round()}%',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          _statDot(AppColors.success, '$presentCount Present'),
                          if (lateCount > 0)
                            _statDot(AppColors.warning, '$lateCount Late'),
                          _statDot(AppColors.danger, '$absentCount Absent'),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Badges Section
        const Text(
          'Badges',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        if (badges.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'No badges yet',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: badges.map((b) {
              final color = b.isPositive ? AppColors.success : AppColors.danger;
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color.withValues(alpha: 0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(b.emoji, style: const TextStyle(fontSize: 16)),
                    const SizedBox(width: 6),
                    Text(
                      b.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        const SizedBox(height: 18),

        // Recent Classes
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recent Classes',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            TextButton(
              onPressed: () => state.setNavIndex(1),
              child: const Text('Declare in Schedule'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ...records.reversed.take(4).map((a) {
          final session = data.getSessionById(a.sessionId);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                leading: Icon(
                  a.status == AttendanceStatus.present ||
                          a.status == AttendanceStatus.excused
                      ? Icons.check_circle_rounded
                      : a.status == AttendanceStatus.late_
                          ? Icons.access_time_rounded
                          : Icons.cancel_rounded,
                  color: attendanceColor(a.status),
                ),
                title: Text(
                  data.courseName(session?.courseId ?? ''),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: !a.validated
                    ? const Text(
                        'Waiting validation',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.warning,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    : null,
                trailing: StatusChip.attendance(a.status),
              ),
            ),
          );
        }),
        if (records.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: Text(
                  'No classes recorded yet',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _statDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
