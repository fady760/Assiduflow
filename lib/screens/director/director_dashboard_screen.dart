import 'package:flutter/material.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/status_badge.dart';

class DirectorDashboardScreen extends StatelessWidget {
  const DirectorDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final data = state.data;
    final rate = data.overallRate;
    final appeals = data.escalatedClaims.length;
    final students = data.students;
    final atRiskCount = students.where((s) => data.isAtRisk(s.id)).length;
    final minRule = data.rules.minAttendanceRate;

    final totalRecords = data.attendance.length.clamp(1, 99999);
    final presentFrac = data.totalPresent / totalRecords;
    final lateFrac = data.totalLate / totalRecords;
    final excusedFrac = data.totalExcused / totalRecords;
    final absentFrac = data.totalAbsences / totalRecords;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Header + Audit Log Button
        Row(
          children: [
            const Expanded(
              child: Text(
                'Overview',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _showAuditLog(context, state),
              icon: const Icon(Icons.history_rounded, size: 17),
              label: const Text('Audit Log'),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 2x2 KPI Grid
        Row(
          children: [
            Expanded(
              child: _kpiCard(
                'Attendance (≥${minRule.round()}%)',
                '${rate.round()}%',
                Icons.trending_up_rounded,
                rate >= minRule ? AppColors.success : AppColors.warning,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _kpiCard(
                'Appeals',
                '$appeals',
                Icons.gavel_rounded,
                appeals > 0 ? AppColors.purple : AppColors.success,
                onTap: () => state.setNavIndex(2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _kpiCard(
                'At Risk',
                '$atRiskCount/${students.length}',
                Icons.warning_amber_rounded,
                atRiskCount > 0 ? AppColors.danger : AppColors.success,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _kpiCard(
                'Absences',
                '${data.totalAbsences}',
                Icons.cancel_outlined,
                AppColors.danger,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Stacked Distribution Bar
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Breakdown',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    height: 12,
                    child: Row(
                      children: [
                        if (presentFrac > 0)
                          Expanded(
                            flex: (presentFrac * 100).round().clamp(1, 100),
                            child: Container(color: AppColors.success),
                          ),
                        if (lateFrac > 0)
                          Expanded(
                            flex: (lateFrac * 100).round().clamp(1, 100),
                            child: Container(color: AppColors.warning),
                          ),
                        if (excusedFrac > 0)
                          Expanded(
                            flex: (excusedFrac * 100).round().clamp(1, 100),
                            child: Container(color: AppColors.info),
                          ),
                        if (absentFrac > 0)
                          Expanded(
                            flex: (absentFrac * 100).round().clamp(1, 100),
                            child: Container(color: AppColors.danger),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    _legendDot(AppColors.success, 'Present (${data.totalPresent})'),
                    _legendDot(AppColors.warning, 'Late (${data.totalLate})'),
                    if (data.totalExcused > 0)
                      _legendDot(AppColors.info, 'Excused (${data.totalExcused})'),
                    _legendDot(AppColors.danger, 'Absent (${data.totalAbsences})'),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Students Summary
        const Text(
          'Students',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        ...students.map((st) {
          final stRate = data.attendanceRate(st.id);
          final stBadges = data.badgesForStudent(st.id);
          final goodCount = stBadges.where((b) => b.isPositive).length;
          final badCount = stBadges.where((b) => !b.isPositive).length;
          final atRisk = data.isAtRisk(st.id);

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                leading: UserAvatar(name: st.name, size: 38),
                title: Text(
                  st.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                subtitle: stBadges.isEmpty
                    ? Text(
                        '${data.absencesCount(st.id)} absences',
                        style: const TextStyle(fontSize: 12),
                      )
                    : Text(
                        '⭐ $goodCount  ⚠️ $badCount  •  ${data.absencesCount(st.id)} abs',
                        style: const TextStyle(fontSize: 12),
                      ),
                trailing: StatusChip(
                  label: '${stRate.round()}%',
                  color: atRisk ? AppColors.danger : AppColors.success,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  void _showAuditLog(BuildContext context, AppState state) {
    final logs = state.data.auditLogs;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        builder: (_, ctrl) => Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                children: [
                  Icon(Icons.verified_user_outlined,
                      size: 20, color: AppColors.primary),
                  SizedBox(width: 8),
                  Text(
                    'Audit Log',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: ListView.separated(
                controller: ctrl,
                padding: const EdgeInsets.all(16),
                itemCount: logs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final log = logs[i];
                  return Card(
                    child: ListTile(
                      dense: true,
                      title: Text(
                        '${log.action} • ${log.actor}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      subtitle: Text(
                        log.detail,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kpiCard(
    String label,
    String value,
    IconData icon,
    Color color, {
    VoidCallback? onTap,
  }) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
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
                        fontSize: 19,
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
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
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
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
