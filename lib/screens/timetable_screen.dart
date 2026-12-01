import 'package:flutter/material.dart';
import '../models/attendance_model.dart';
import '../models/session_model.dart';
import '../models/user_model.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/qr_widgets.dart';
import '../widgets/status_badge.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  // 0 = All Week, 1..5 = Mon..Fri
  late int _selectedDay;

  static const _dayShort = ['All', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
  static const _dayFull = [
    'Full Week',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
  ];

  @override
  void initState() {
    super.initState();
    final wd = DateTime.now().weekday;
    _selectedDay = (wd >= 1 && wd <= 5) ? wd : 0;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final data = state.data;
    final user = state.currentUser!;
    final today = DateTime.now().weekday;

    final allSessions = user.role == UserRole.teacher
        ? data.sessionsForTeacher(user.id)
        : data.sessions;

    final daysToShow =
        _selectedDay == 0 ? [1, 2, 3, 4, 5] : [_selectedDay];

    return Column(
      children: [
        // Sleek Day Selector Strip
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: List.generate(6, (index) {
              final selected = _selectedDay == index;
              final count = index == 0
                  ? allSessions.length
                  : allSessions.where((s) => s.dayOfWeek == index).length;
              final isToday = index == today;

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _selectedDay = index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary : AppColors.bg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? AppColors.primary
                              : (isToday
                                  ? AppColors.primary.withValues(alpha: 0.45)
                                  : AppColors.border),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            _dayShort[index],
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$count',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.white.withValues(alpha: 0.85)
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const Divider(height: 1, color: AppColors.border),

        // Timeline List
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            children: [
              for (final d in daysToShow) ...[
                if (_selectedDay == 0) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 8),
                    child: Row(
                      children: [
                        Text(
                          _dayFull[d],
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (d == today) ...[
                          const SizedBox(width: 8),
                          const StatusChip(
                            label: 'Today',
                            color: AppColors.primary,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                ...allSessions
                    .where((s) => s.dayOfWeek == d)
                    .map((s) => _buildSessionCard(context, state, user, s)),
              ],
              if (daysToShow.every(
                  (d) => allSessions.where((s) => s.dayOfWeek == d).isEmpty))
                const Padding(
                  padding: EdgeInsets.only(top: 48),
                  child: Center(
                    child: Text(
                      'No classes scheduled',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSessionCard(
    BuildContext context,
    AppState state,
    UserModel user,
    SessionModel session,
  ) {
    final data = state.data;
    final course = data.getCourseById(session.courseId);
    final color = course != null ? parseHex(course.color) : AppColors.primary;
    final isQrLive =
        data.isQrActive && data.activeQrSessionId == session.id;
    final teacherName = data.teacherNameForCourse(session.courseId);

    Widget? trailing;
    if (isQrLive) {
      trailing = const StatusChip(label: 'QR Live', color: AppColors.success);
    } else if (user.role == UserRole.student) {
      final rec = data.attendanceForStudentSession(user.id, session.id);
      if (rec != null) {
        trailing = Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            StatusChip.attendance(rec.status),
            if (!rec.validated) ...[
              const SizedBox(height: 3),
              const Text(
                'Pending',
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.warning,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        );
      } else {
        trailing = const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.textSecondary,
        );
      }
    } else {
      final records = data.attendanceForSession(session.id);
      final present =
          records.where((a) => a.status != AttendanceStatus.absent).length;
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (records.isNotEmpty)
            Text(
              '$present/${data.students.length}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textSecondary,
          ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openSessionSheet(context, state, user, session),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Time Column
                SizedBox(
                  width: 48,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.startTime,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        session.endTime,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                // Accent Bar
                Container(
                  width: 4,
                  height: 44,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                // Course & Room
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course?.name ?? session.courseId,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              session.room,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: color,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              teacherName,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openSessionSheet(
    BuildContext context,
    AppState state,
    UserModel user,
    SessionModel session,
  ) {
    final data = state.data;
    final course = data.getCourseById(session.courseId);
    final color = course != null ? parseHex(course.color) : AppColors.primary;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => ListenableBuilder(
        listenable: state,
        builder: (_, _) {
          final isQrLive =
              data.isQrActive && data.activeQrSessionId == session.id;

          return SafeArea(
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
                  Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          course?.name ?? session.courseId,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_dayFull[session.dayOfWeek]} • ${session.startTime} – ${session.endTime} • ${session.room}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (user.role == UserRole.student)
                    ..._studentSheetActions(ctx, context, state, user, session, isQrLive)
                  else if (user.role == UserRole.teacher)
                    ..._teacherSheetActions(ctx, context, state, session, isQrLive)
                  else
                    ..._directorSheetInfo(state, session),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _studentSheetActions(
    BuildContext sheetCtx,
    BuildContext parentCtx,
    AppState state,
    UserModel user,
    SessionModel session,
    bool isQrLive,
  ) {
    final data = state.data;
    final rec = data.attendanceForStudentSession(user.id, session.id);

    return [
      if (isQrLive) ...[
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.success),
            icon: const Icon(Icons.qr_code_scanner_rounded),
            label: const Text('Scan QR Check-In'),
            onPressed: () {
              Navigator.pop(sheetCtx);
              showStudentQrSheet(parentCtx, state);
            },
          ),
        ),
        const SizedBox(height: 14),
      ],
      const Text(
        'Self-Declare Status',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
      const SizedBox(height: 8),
      if (!data.rules.allowSelfDeclaration)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: const Text(
            'Self-declaration is disabled by Director rules.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        )
      else
        Row(
          children: [
            AttendanceStatus.present,
            AttendanceStatus.late_,
            AttendanceStatus.absent,
          ].map((st) {
            final selected = rec?.status == st;
            final c = attendanceColor(st);
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: OutlinedButton(
                  onPressed: () {
                    data.declareAttendance(user.id, session.id, st);
                    state.refresh();
                    Navigator.pop(sheetCtx);
                    ScaffoldMessenger.of(parentCtx).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Declared ${attendanceLabel(st)} (pending teacher validation)',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    backgroundColor:
                        selected ? c.withValues(alpha: 0.14) : AppColors.surface,
                    foregroundColor: selected ? c : AppColors.textPrimary,
                    side: BorderSide(color: selected ? c : AppColors.border),
                  ),
                  child: Text(
                    attendanceLabel(st),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
    ];
  }

  List<Widget> _teacherSheetActions(
    BuildContext sheetCtx,
    BuildContext parentCtx,
    AppState state,
    SessionModel session,
    bool isQrLive,
  ) {
    final data = state.data;
    final records = data.attendanceForSession(session.id);
    final present =
        records.where((a) => a.status == AttendanceStatus.present).length;
    final lateCount =
        records.where((a) => a.status == AttendanceStatus.late_).length;
    final absent =
        records.where((a) => a.status == AttendanceStatus.absent).length;

    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _miniStat('Present', '$present', AppColors.success),
          _miniStat('Late', '$lateCount', AppColors.warning),
          _miniStat('Absent', '$absent', AppColors.danger),
        ],
      ),
      const SizedBox(height: 18),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.qr_code_2_rounded),
              label: Text(isQrLive ? 'View QR' : 'Start QR'),
              onPressed: () {
                Navigator.pop(sheetCtx);
                showTeacherQrModal(parentCtx, state, session);
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton.icon(
              icon: const Icon(Icons.groups_rounded),
              label: const Text('Roll Call'),
              onPressed: () {
                Navigator.pop(sheetCtx);
                state.openRollCallForSession(session.id);
              },
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _directorSheetInfo(AppState state, SessionModel session) {
    final data = state.data;
    final records = data.attendanceForSession(session.id);
    final present =
        records.where((a) => a.status == AttendanceStatus.present).length;
    final lateCount =
        records.where((a) => a.status == AttendanceStatus.late_).length;
    final absent =
        records.where((a) => a.status == AttendanceStatus.absent).length;
    final pending = records.where((a) => !a.validated).length;

    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _miniStat('Present', '$present', AppColors.success),
          _miniStat('Late', '$lateCount', AppColors.warning),
          _miniStat('Absent', '$absent', AppColors.danger),
          _miniStat('Pending', '$pending', AppColors.purple),
        ],
      ),
    ];
  }

  Widget _miniStat(String label, String val, Color color) {
    return Column(
      children: [
        Text(
          val,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
