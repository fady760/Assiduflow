import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../models/attendance_model.dart';
import '../models/claim_model.dart';

class AppColors {
  static const primary = Color(0xFF4F46E5);
  static const bg = Color(0xFFF8FAFC);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE2E8F0);
  static const textPrimary = Color(0xFF0F172A);
  static const textSecondary = Color(0xFF64748B);

  static const success = Color(0xFF10B981);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);
  static const info = Color(0xFF3B82F6);
  static const purple = Color(0xFF8B5CF6);
}

Color parseHex(String hex) {
  final h = hex.replaceFirst('#', '');
  return Color(int.parse('FF$h', radix: 16));
}

Color roleColor(UserRole role) {
  switch (role) {
    case UserRole.student:
      return AppColors.success;
    case UserRole.teacher:
      return AppColors.info;
    case UserRole.director:
      return AppColors.purple;
  }
}

String roleLabel(UserRole role) {
  switch (role) {
    case UserRole.student:
      return 'Student';
    case UserRole.teacher:
      return 'Teacher';
    case UserRole.director:
      return 'Director';
  }
}

Color attendanceColor(AttendanceStatus s) {
  switch (s) {
    case AttendanceStatus.present:
      return AppColors.success;
    case AttendanceStatus.absent:
      return AppColors.danger;
    case AttendanceStatus.late_:
      return AppColors.warning;
    case AttendanceStatus.excused:
      return AppColors.info;
  }
}

String attendanceLabel(AttendanceStatus s) {
  switch (s) {
    case AttendanceStatus.present:
      return 'Present';
    case AttendanceStatus.absent:
      return 'Absent';
    case AttendanceStatus.late_:
      return 'Late';
    case AttendanceStatus.excused:
      return 'Excused';
  }
}

Color claimColor(ClaimStatus s) {
  switch (s) {
    case ClaimStatus.pending:
      return AppColors.warning;
    case ClaimStatus.approved:
      return AppColors.success;
    case ClaimStatus.rejected:
      return AppColors.danger;
    case ClaimStatus.escalated:
      return AppColors.purple;
  }
}

String claimLabel(ClaimStatus s) {
  switch (s) {
    case ClaimStatus.pending:
      return 'Pending';
    case ClaimStatus.approved:
      return 'Approved';
    case ClaimStatus.rejected:
      return 'Rejected';
    case ClaimStatus.escalated:
      return 'Appealed';
  }
}

class AppTheme {
  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      colorSchemeSeed: AppColors.primary,
      scaffoldBackgroundColor: AppColors.bg,
      brightness: Brightness.light,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          side: const BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        height: 68,
        indicatorColor: Color(0xFFE0E7FF),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
    );
  }
}
