import 'package:flutter/material.dart';
import '../../models/claim_model.dart';
import '../../models/rules_model.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/status_badge.dart';

class DirectorClaimsScreen extends StatefulWidget {
  const DirectorClaimsScreen({super.key});

  @override
  State<DirectorClaimsScreen> createState() => _DirectorClaimsScreenState();
}

class _DirectorClaimsScreenState extends State<DirectorClaimsScreen> {
  bool _showRules = false;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final appealsCount = state.data.escalatedClaims.length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(
            children: [
              _pill(
                label: appealsCount > 0 ? 'Appeals ($appealsCount)' : 'Appeals',
                selected: !_showRules,
                onTap: () => setState(() => _showRules = false),
              ),
              const SizedBox(width: 8),
              _pill(
                label: 'Rules',
                selected: _showRules,
                onTap: () => setState(() => _showRules = true),
              ),
            ],
          ),
        ),
        Expanded(
          child: _showRules
              ? _RulesEditor(state: state)
              : _buildAppealsList(context, state),
        ),
      ],
    );
  }

  Widget _pill({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.textSecondary,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildAppealsList(BuildContext context, AppState state) {
    final data = state.data;
    final escalated = data.escalatedClaims;
    final others = data.claims
        .where((c) => c.status != ClaimStatus.escalated)
        .toList();
    final directorName = state.currentUser?.name ?? 'Director';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Appeals to Decide',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        if (escalated.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Row(
                children: [
                  Icon(Icons.verified_rounded, color: AppColors.success),
                  SizedBox(width: 10),
                  Text(
                    'No pending appeals',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...escalated.map((c) {
            final studentName = data.studentName(c.studentId);
            final courseName = data.sessionCourseName(c.sessionId);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: AppColors.purple.withValues(alpha: 0.35),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          UserAvatar(name: studentName, size: 34),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  studentName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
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
                                  actor: directorName,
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
                                  actor: directorName,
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
        if (others.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Text(
            'History',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          ...others.reversed.map((c) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  dense: true,
                  title: Text(
                    '${data.studentName(c.studentId)} • ${data.sessionCourseName(c.sessionId)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  subtitle: Text(
                    c.reason,
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: StatusChip.claim(c.status),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}

class _RulesEditor extends StatefulWidget {
  final AppState state;
  const _RulesEditor({required this.state});

  @override
  State<_RulesEditor> createState() => _RulesEditorState();
}

class _RulesEditorState extends State<_RulesEditor> {
  late double _minRate;
  late int _maxAbsences;
  late int _lateGrace;
  late bool _allowSelfDeclare;

  @override
  void initState() {
    super.initState();
    final r = widget.state.data.rules;
    _minRate = r.minAttendanceRate;
    _maxAbsences = r.maxAbsences;
    _lateGrace = r.lateGraceMinutes;
    _allowSelfDeclare = r.allowSelfDeclaration;
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Institution Rules',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),

        // Min Attendance Rate
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Minimum Attendance Rate',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    StatusChip(
                      label: '${_minRate.round()}%',
                      color: AppColors.primary,
                    ),
                  ],
                ),
                Slider(
                  value: _minRate,
                  min: 50,
                  max: 95,
                  divisions: 9,
                  label: '${_minRate.round()}%',
                  onChanged: (v) => setState(() => _minRate = v),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Max Absences Stepper
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Max Unjustified Absences',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  onPressed: _maxAbsences > 1
                      ? () => setState(() => _maxAbsences--)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                ),
                Text(
                  '$_maxAbsences',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                IconButton(
                  onPressed: _maxAbsences < 10
                      ? () => setState(() => _maxAbsences++)
                      : null,
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Late Tolerance
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Late Tolerance',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    StatusChip(
                      label: '$_lateGrace min',
                      color: AppColors.warning,
                    ),
                  ],
                ),
                Slider(
                  value: _lateGrace.toDouble(),
                  min: 5,
                  max: 30,
                  divisions: 5,
                  label: '$_lateGrace min',
                  onChanged: (v) => setState(() => _lateGrace = v.round()),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Student Self-Declaration Switch
        Card(
          child: SwitchListTile(
            title: const Text(
              'Student Self-Declaration',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            subtitle: const Text(
              'Allow students to declare status in schedule',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            value: _allowSelfDeclare,
            onChanged: (v) => setState(() => _allowSelfDeclare = v),
          ),
        ),
        const SizedBox(height: 18),

        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            icon: const Icon(Icons.save_rounded),
            label: const Text('Apply Rules'),
            onPressed: () {
              widget.state.data.updateRules(
                InstitutionRules(
                  minAttendanceRate: _minRate,
                  maxAbsences: _maxAbsences,
                  lateGraceMinutes: _lateGrace,
                  allowSelfDeclaration: _allowSelfDeclare,
                ),
                actor: widget.state.currentUser?.name ?? 'Director',
              );
              widget.state.refresh();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Institution rules updated'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
