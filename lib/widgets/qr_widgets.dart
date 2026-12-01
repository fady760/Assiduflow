import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/session_model.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';

String _formatSeconds(int sec) {
  final m = sec ~/ 60;
  final s = sec % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

/// Real scannable QR broadcast modal for the teacher
void showTeacherQrModal(
  BuildContext context,
  AppState state,
  SessionModel session,
) {
  if (state.data.activeQrSessionId != session.id || !state.data.isQrActive) {
    state.startQr(session.id);
  }

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => ListenableBuilder(
      listenable: state,
      builder: (_, _) {
        final active = state.data.isQrActive &&
            state.data.activeQrSessionId == session.id;
        final pin = state.data.activeQrPin ?? '----';
        final secLeft = state.data.qrSecondsLeft;
        final course = state.data.getCourseById(session.courseId);
        final checkedCount = state.data.qrCheckedInStudentIds.length;
        final totalStudents = state.data.studentsInSession(session.id).length;
        final qrPayload = 'ASSIDUFLOW:${session.id}:$pin';

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  course?.name ?? session.courseId,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${session.startTime} – ${session.endTime} • ${session.room}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 18),

                // Real Scannable QR Code
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: QrImageView(
                    data: qrPayload,
                    version: QrVersions.auto,
                    size: 186,
                    backgroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 14),

                // PIN Pill
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'PIN ',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        pin,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 4,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Countdown & Real-Time Check-In Counter
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.timer_outlined,
                          size: 16,
                          color: active ? AppColors.success : AppColors.danger,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          active ? _formatSeconds(secLeft) : 'Expired',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color:
                                active ? AppColors.textPrimary : AppColors.danger,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '$checkedCount / $totalStudents checked in',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: secLeft / 300.0,
                    minHeight: 6,
                    backgroundColor: AppColors.border,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(height: 20),

                // Actions
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          state.stopQrTimer();
                          Navigator.pop(ctx);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                        ),
                        child: const Text('Stop QR'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Keep Active'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Real camera QR scanner + PIN fallback for students
void showStudentQrSheet(BuildContext context, AppState state) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _StudentCameraScannerSheet(
      state: state,
      parentContext: context,
    ),
  );
}

class _StudentCameraScannerSheet extends StatefulWidget {
  final AppState state;
  final BuildContext parentContext;

  const _StudentCameraScannerSheet({
    required this.state,
    required this.parentContext,
  });

  @override
  State<_StudentCameraScannerSheet> createState() =>
      _StudentCameraScannerSheetState();
}

class _StudentCameraScannerSheetState
    extends State<_StudentCameraScannerSheet> {
  final _pinCtrl = TextEditingController();
  late final MobileScannerController _cameraController;
  bool _processing = false;
  String? _scanError;

  @override
  void initState() {
    super.initState();
    _cameraController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      formats: const [BarcodeFormat.qrCode],
    );
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    _cameraController.dispose();
    super.dispose();
  }

  Future<void> _handleCode(String raw) async {
    if (_processing) return;
    final messenger = ScaffoldMessenger.of(widget.parentContext);
    setState(() {
      _processing = true;
      _scanError = null;
    });

    // Pull latest active QR from MySQL if local cache wasn't synced yet
    if (!widget.state.data.isQrActive) {
      await widget.state.syncWithDatabase(silent: true);
    }

    final studentId = widget.state.currentUser!.id;
    final ok = widget.state.data.checkInWithQrPayload(studentId, raw);

    if (!mounted) return;
    if (ok) {
      final courseName = widget.state.data.activeQrSessionId != null
          ? widget.state.data
              .sessionCourseName(widget.state.data.activeQrSessionId!)
          : 'class';
      widget.state.refresh();
      Navigator.pop(context);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Checked in to $courseName!'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      setState(() {
        _processing = false;
        _scanError = 'Invalid or expired QR / PIN';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.state.data;
    final studentId = widget.state.currentUser!.id;
    final alreadyIn =
        data.isQrActive && data.qrCheckedInStudentIds.contains(studentId);
    final activeCourse = data.isQrActive && data.activeQrSessionId != null
        ? data.sessionCourseName(data.activeQrSessionId!)
        : null;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Scan Class QR',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Flip Camera',
                  icon: const Icon(Icons.cameraswitch_outlined),
                  onPressed: () => _cameraController.switchCamera(),
                ),
              ],
            ),
            if (activeCourse != null) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '$activeCourse • ${_formatSeconds(data.qrSecondsLeft)} left',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.success,
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ] else
              const SizedBox(height: 6),
            if (alreadyIn) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.success.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 48,
                      color: AppColors.success,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Checked in for $activeCourse',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              // Live Camera Scanner
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  height: 240,
                  width: double.infinity,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      MobileScanner(
                        controller: _cameraController,
                        onDetect: (capture) {
                          final raw = capture.barcodes.firstOrNull?.rawValue;
                          if (raw != null && raw.isNotEmpty) {
                            _handleCode(raw);
                          }
                        },
                        errorBuilder: (_, error) => Container(
                          color: AppColors.bg,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.videocam_off_outlined,
                                size: 36,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Camera unavailable',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Enter the 4-digit PIN below (${error.errorCode.name})',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IgnorePointer(
                        child: Container(
                          width: 165,
                          height: 165,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.85),
                              width: 2.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_scanError != null) ...[
                const SizedBox(height: 10),
                Text(
                  _scanError!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.danger,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              const Text(
                'Or enter 4-digit PIN',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _pinCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 6,
                      ),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: '0000',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: _processing
                        ? null
                        : () => _handleCode(_pinCtrl.text),
                    child: const Text('Submit'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
