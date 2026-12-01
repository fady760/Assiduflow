import 'package:flutter/material.dart';
import '../../models/attendance_model.dart';
import '../../models/badge_model.dart';
import '../../models/user_model.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/qr_widgets.dart';
import '../../widgets/status_badge.dart';

class TeacherSessionScreen extends StatelessWidget {
  const TeacherSessionScreen({super.key});

  static const _days = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final teacher = state.currentUser!;
    final data = state.data;
    final sessions = data.sessionsForTeacher(teacher.id);

    if (sessions.isEmpty) {
      return const Center(
        child: Text(
          'No classes assigned',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    final currentSession = sessions.firstWhere(
      (s) => s.id == state.selectedTeacherSessionId,
      orElse: () => sessions.first,
    );
    final students = data.studentsInSession(currentSession.id);
    final isQrLive =
        data.isQrActive && data.activeQrSessionId == currentSession.id;

    int presentCount = 0;
    int absentCount = 0;
    for (final st in students) {
      final rec = data.attendanceForStudentSession(st.id, currentSession.id);
      if (rec?.status == AttendanceStatus.present ||
          rec?.status == AttendanceStatus.excused) {
        presentCount++;
      } else if (rec?.status == AttendanceStatus.absent) {
        absentCount++;
      }
    }

    return Column(
      children: [
        // Class Switcher Pills
        SizedBox(
          height: 54,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            itemCount: sessions.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final s = sessions[i];
              final selected = s.id == currentSession.id;
              return ChoiceChip(
                label: Text(
                  '${data.courseName(s.courseId)} • ${_days[s.dayOfWeek]}',
                ),
                selected: selected,
                onSelected: (_) => state.selectTeacherSession(s.id),
              );
            },
          ),
        ),

        // Quick Summary + QR Action
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '$presentCount/${students.length} Present • $absentCount Absent',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor:
                          isQrLive ? AppColors.success : AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    onPressed: () =>
                        showTeacherQrModal(context, state, currentSession),
                    icon: const Icon(Icons.qr_code_2_rounded, size: 17),
                    label: Text(isQrLive ? '${data.activeQrPin}' : 'QR'),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Student Roll Call + Badges List
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            itemCount: students.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final st = students[i];
              final rec =
                  data.attendanceForStudentSession(st.id, currentSession.id);
              final badges =
                  data.badgesForStudentSession(st.id, currentSession.id);
              final needsValidation = rec != null && !rec.validated;

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Name + Pending chip + Add Badge button
                      Row(
                        children: [
                          UserAvatar(name: st.name, size: 36),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  st.name,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                if (needsValidation)
                                  const Text(
                                    'Self-declared • tap to confirm',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.warning,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (needsValidation) ...[
                            IconButton(
                              tooltip: 'Validate',
                              icon: const Icon(
                                Icons.verified_outlined,
                                color: AppColors.warning,
                                size: 20,
                              ),
                              onPressed: () {
                                data.validateDeclaration(
                                  rec.id,
                                  actor: teacher.name,
                                );
                                state.refresh();
                              },
                            ),
                          ],
                          OutlinedButton.icon(
                            onPressed: () => _showBadgePicker(
                              context,
                              state,
                              st,
                              currentSession.id,
                              teacher.name,
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(Icons.add_reaction_outlined,
                                size: 16),
                            label: const Text(
                              'Badge',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),

                      // Assigned Badges Row
                      if (badges.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: badges.map((b) {
                            final c = b.isPositive
                                ? AppColors.success
                                : AppColors.danger;
                            return InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () {
                                data.removeBadge(b.id);
                                state.refresh();
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: c.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: c.withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(b.emoji,
                                        style: const TextStyle(fontSize: 13)),
                                    const SizedBox(width: 4),
                                    Text(
                                      b.label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: c,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(Icons.close_rounded,
                                        size: 12, color: c),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],

                      const SizedBox(height: 10),
                      // Status Selector Row
                      Row(
                        children: [
                          AttendanceStatus.present,
                          AttendanceStatus.late_,
                          AttendanceStatus.absent,
                          AttendanceStatus.excused,
                        ].map((status) {
                          final active = rec?.status == status;
                          final color = attendanceColor(status);
                          return Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 2),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () {
                                  data.markAttendance(
                                    st.id,
                                    currentSession.id,
                                    status,
                                    actor: teacher.name,
                                  );
                                  state.refresh();
                                },
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 7),
                                  decoration: BoxDecoration(
                                    color: active
                                        ? color.withValues(alpha: 0.16)
                                        : AppColors.bg,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: active ? color : AppColors.border,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    attendanceLabel(status),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: active
                                          ? color
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showBadgePicker(
    BuildContext context,
    AppState state,
    UserModel student,
    String sessionId,
    String teacherName,
  ) {
    final good = badgePresets.where((b) => b.isPositive).toList();
    final bad = badgePresets.where((b) => !b.isPositive).toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Badge for ${student.name}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Good',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: good
                    .map((b) => _badgeChoiceChip(
                        ctx, state, student.id, sessionId, b, teacherName))
                    .toList(),
              ),
              const SizedBox(height: 16),
              const Text(
                'Needs Improvement',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.danger,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: bad
                    .map((b) => _badgeChoiceChip(
                        ctx, state, student.id, sessionId, b, teacherName))
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badgeChoiceChip(
    BuildContext ctx,
    AppState state,
    String studentId,
    String sessionId,
    BadgePreset preset,
    String teacherName,
  ) {
    final color = preset.isPositive ? AppColors.success : AppColors.danger;
    return ActionChip(
      avatar: Text(preset.emoji, style: const TextStyle(fontSize: 16)),
      label: Text(
        preset.label,
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
      backgroundColor: color.withValues(alpha: 0.08),
      side: BorderSide(color: color.withValues(alpha: 0.3)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onPressed: () {
        state.data.addBadge(
          studentId,
          sessionId,
          preset.emoji,
          preset.label,
          preset.isPositive,
          actor: teacherName,
        );
        state.refresh();
        Navigator.pop(ctx);
      },
    );
  }
}
