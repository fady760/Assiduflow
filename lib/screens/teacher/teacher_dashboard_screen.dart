import 'package:flutter/material.dart';
import '../../models/attendance_model.dart';
import '../../models/claim_model.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/qr_widgets.dart';
import '../../widgets/status_badge.dart';

class TeacherDashboardScreen extends StatelessWidget {
  const TeacherDashboardScreen({super.key});

  static const _days = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final teacher = state.currentUser!;
    final data = state.data;
    final sessions = data.sessionsForTeacher(teacher.id);
    final claims = data.claimsForTeacher(teacher.id);
    final toValidate = data.pendingDeclarationsForTeacher(teacher.id);
    final qrSession =
        data.isQrActive ? data.getSessionById(data.activeQrSessionId!) : null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Greeting + Quick QR Button
        Row(
          children: [
            Expanded(
              child: Text(
                teacher.name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            if (sessions.isNotEmpty)
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor:
                      data.isQrActive ? AppColors.success : AppColors.primary,
                ),
                onPressed: () => showTeacherQrModal(
                  context,
                  state,
                  qrSession ?? sessions.first,
                ),
                icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                label: Text(
                  data.isQrActive ? 'QR: ${data.activeQrPin}' : 'Start QR',
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),

        // 2-Stat Row
        Row(
          children: [
            Expanded(
              child: _statCard(
                label: 'To Validate',
                value: '${toValidate.length}',
                icon: Icons.fact_check_outlined,
                color: toValidate.isNotEmpty ? AppColors.warning : AppColors.success,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _statCard(
                label: 'Claims',
                value: '${claims.length}',
                icon: Icons.assignment_late_outlined,
                color: claims.isNotEmpty ? AppColors.danger : AppColors.success,
              ),
            ),
          ],
        ),

        // Self-Declarations Queue
        if (toValidate.isNotEmpty) ...[
          const SizedBox(height: 20),
          const Text(
            'Declarations to Validate',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          ...toValidate.map((a) {
            final stName = data.studentName(a.studentId);
            final course = data.sessionCourseName(a.sessionId);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      UserAvatar(name: stName, size: 34),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              '$course • ${attendanceLabel(a.status)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Mark Absent',
                        icon: const Icon(Icons.close_rounded, color: AppColors.danger),
                        onPressed: () {
                          data.validateDeclaration(
                            a.id,
                            correctedStatus: AttendanceStatus.absent,
                            actor: teacher.name,
                          );
                          state.refresh();
                        },
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () {
                          data.validateDeclaration(a.id, actor: teacher.name);
                          state.refresh();
                        },
                        icon: const Icon(Icons.check_rounded, size: 16),
                        label: const Text('Validate'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
        const SizedBox(height: 20),

        // Pending Claims
        const Text(
          'Pending Claims',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        if (claims.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'No pending claims.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ),
          )
        else
          ...claims.map((c) {
            final studentName = data.studentName(c.studentId);
            final courseName = data.sessionCourseName(c.sessionId);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          UserAvatar(name: studentName, size: 32),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  studentName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  courseName,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StatusChip.claim(c.status),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        c.reason,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                data.resolveClaim(
                                  c.id,
                                  ClaimStatus.rejected,
                                  actor: teacher.name,
                                );
                                state.refresh();
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.danger,
                              ),
                              icon: const Icon(Icons.close_rounded, size: 16),
                              label: const Text('Reject'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () {
                                data.resolveClaim(
                                  c.id,
                                  ClaimStatus.approved,
                                  actor: teacher.name,
                                );
                                state.refresh();
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.success,
                              ),
                              icon: const Icon(Icons.check_rounded, size: 16),
                              label: const Text('Approve'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        const SizedBox(height: 18),

        // My Classes
        const Text(
          'My Classes',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        ...sessions.map((s) {
          final course = data.getCourseById(s.courseId);
          final color = course != null ? parseHex(course.color) : AppColors.info;
          final isQrLive = data.isQrActive && data.activeQrSessionId == s.id;

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            course?.name ?? s.courseId,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_days[s.dayOfWeek]} ${s.startTime} • ${s.room}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.qr_code_2_rounded,
                        color: isQrLive ? AppColors.success : AppColors.primary,
                      ),
                      tooltip: 'Start QR',
                      onPressed: () => showTeacherQrModal(context, state, s),
                    ),
                    const SizedBox(width: 4),
                    FilledButton.tonal(
                      onPressed: () => state.openRollCallForSession(s.id),
                      child: const Text('Roll Call'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _statCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
