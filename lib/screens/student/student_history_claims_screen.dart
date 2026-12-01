import 'package:flutter/material.dart';
import '../../models/attendance_model.dart';
import '../../models/claim_model.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/status_badge.dart';

class StudentHistoryClaimsScreen extends StatefulWidget {
  const StudentHistoryClaimsScreen({super.key});

  @override
  State<StudentHistoryClaimsScreen> createState() =>
      _StudentHistoryClaimsScreenState();
}

class _StudentHistoryClaimsScreenState
    extends State<StudentHistoryClaimsScreen> {
  bool _showClaims = true;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final userId = state.currentUser!.id;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(
            children: [
              _TabChip(
                label: 'Claims',
                selected: _showClaims,
                onTap: () => setState(() => _showClaims = true),
              ),
              const SizedBox(width: 8),
              _TabChip(
                label: 'Attendance',
                selected: !_showClaims,
                onTap: () => setState(() => _showClaims = false),
              ),
            ],
          ),
        ),
        Expanded(
          child: _showClaims
              ? _buildClaims(state, userId)
              : _buildHistory(state, userId),
        ),
      ],
    );
  }

  Widget _buildHistory(AppState state, String userId) {
    final records = state.data.attendanceForStudent(userId);
    if (records.isEmpty) {
      return const Center(
        child: Text(
          'No attendance records yet',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: records.length,
      itemBuilder: (_, i) {
        final a = records[records.length - 1 - i];
        final session = state.data.getSessionById(a.sessionId);
        final hasClaim = state.data
            .claimsForStudent(userId)
            .any((c) => c.sessionId == a.sessionId);

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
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
                state.data.courseName(session?.courseId ?? ''),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                '${session?.startTime ?? ''} – ${session?.endTime ?? ''}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              trailing: a.status == AttendanceStatus.absent && !hasClaim
                  ? OutlinedButton(
                      onPressed: () => _showSubmitClaim(
                        context,
                        state,
                        userId,
                        preselectedSessionId: a.sessionId,
                      ),
                      child: const Text('Claim'),
                    )
                  : StatusChip.attendance(a.status),
            ),
          ),
        );
      },
    );
  }

  Widget _buildClaims(AppState state, String userId) {
    final myClaims = state.data.claimsForStudent(userId);

    return Column(
      children: [
        Expanded(
          child: myClaims.isEmpty
              ? const Center(
                  child: Text(
                    'No claims yet',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: myClaims.length,
                  itemBuilder: (_, i) {
                    final c = myClaims[myClaims.length - 1 - i];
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
                                  Expanded(
                                    child: Text(
                                      state.data.sessionCourseName(c.sessionId),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  StatusChip.claim(c.status),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                c.reason,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (c.status == ClaimStatus.rejected) ...[
                                const SizedBox(height: 10),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: FilledButton.tonalIcon(
                                    onPressed: () {
                                      state.data.resolveClaim(
                                        c.id,
                                        ClaimStatus.escalated,
                                      );
                                      state.refresh();
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Appealed to Director',
                                          ),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.gavel_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Appeal to Director'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              icon: const Icon(Icons.add_rounded),
              label: const Text('New Claim'),
              onPressed: () => _showSubmitClaim(context, state, userId),
            ),
          ),
        ),
      ],
    );
  }

  void _showSubmitClaim(
    BuildContext context,
    AppState state,
    String userId, {
    String? preselectedSessionId,
  }) {
    final reasonCtrl = TextEditingController();
    final absentRecords = state.data
        .attendanceForStudent(userId)
        .where((a) => a.status == AttendanceStatus.absent)
        .toList();

    String? selectedSession = preselectedSessionId ??
        (absentRecords.isNotEmpty ? absentRecords.first.sessionId : null);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: StatefulBuilder(
          builder: (_, setModalState) => Column(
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
              const Text(
                'New Claim',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              if (absentRecords.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'You have no absences to claim.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              else ...[
                DropdownButtonFormField<String>(
                  initialValue: selectedSession,
                  decoration: InputDecoration(
                    labelText: 'Class',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: absentRecords.map((a) {
                    return DropdownMenuItem(
                      value: a.sessionId,
                      child: Text(state.data.sessionCourseName(a.sessionId)),
                    );
                  }).toList(),
                  onChanged: (v) => setModalState(() => selectedSession = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  decoration: InputDecoration(
                    labelText: 'Reason',
                    hintText: 'Medical appointment, transport...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      if (selectedSession != null &&
                          reasonCtrl.text.trim().isNotEmpty) {
                        state.data.submitClaim(
                          userId,
                          selectedSession!,
                          reasonCtrl.text.trim(),
                        );
                        state.refresh();
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Claim sent to teacher'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                    child: const Text('Submit'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _TabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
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
}
