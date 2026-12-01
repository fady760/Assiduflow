import 'dart:async';
import 'dart:math';
import '../models/user_model.dart';
import '../models/course_model.dart';
import '../models/session_model.dart';
import '../models/attendance_model.dart';
import '../models/claim_model.dart';
import '../models/badge_model.dart';
import '../models/rules_model.dart';
import '../models/audit_model.dart';
import 'mysql_api_service.dart';

class MockDataService {
  bool syncToApi;
  bool dbConnected = false;
  int serverVersion = 0;

  MockDataService({this.syncToApi = true}) {
    _seed();
  }

  final List<UserModel> users = [];
  final List<CourseModel> courses = [];
  final List<SessionModel> sessions = [];
  final List<AttendanceModel> attendance = [];
  final List<ClaimModel> claims = [];
  final List<BadgeModel> badges = [];
  final List<AuditEntry> auditLogs = [];
  InstitutionRules rules = InstitutionRules();

  // QR state
  String? activeQrSessionId;
  String? activeQrPin;
  DateTime? qrExpiresAt;
  final Set<String> qrCheckedInStudentIds = {};

  int _nextId = 100;
  String _genId(String prefix) =>
      '${prefix}_${_nextId++}_${DateTime.now().millisecondsSinceEpoch % 100000}';

  void reset() {
    syncToApi = false;
    users.clear();
    courses.clear();
    sessions.clear();
    attendance.clear();
    claims.clear();
    badges.clear();
    auditLogs.clear();
    rules = InstitutionRules();
    stopQr(sync: false);
    _nextId = 100;
    _seed();
  }

  Future<bool> loadFromMySql() async {
    final json = await MysqlApiService.fetchState();
    if (json == null) {
      dbConnected = false;
      return false;
    }

    dbConnected = true;
    serverVersion = (json['version'] as num?)?.toInt() ?? serverVersion;

    users
      ..clear()
      ..addAll((json['users'] as List).map((u) => UserModel(
            id: u['id'] as String,
            name: u['name'] as String,
            email: u['email'] as String,
            role: UserRole.values.firstWhere(
              (r) => r.name == u['role'],
              orElse: () => UserRole.student,
            ),
            groupId: u['group_id'] as String?,
          )));

    courses
      ..clear()
      ..addAll((json['courses'] as List).map((c) => CourseModel(
            id: c['id'] as String,
            name: c['name'] as String,
            teacherId: c['teacher_id'] as String,
            color: c['color'] as String,
          )));

    sessions
      ..clear()
      ..addAll((json['sessions'] as List).map((s) => SessionModel(
            id: s['id'] as String,
            courseId: s['course_id'] as String,
            room: s['room'] as String,
            dayOfWeek: (s['day_of_week'] as num).toInt(),
            startTime: s['start_time'] as String,
            endTime: s['end_time'] as String,
          )));

    attendance
      ..clear()
      ..addAll((json['attendance'] as List).map((a) => AttendanceModel(
            id: a['id'] as String,
            studentId: a['student_id'] as String,
            sessionId: a['session_id'] as String,
            status: AttendanceStatus.values.firstWhere(
              (st) => st.name == a['status'],
              orElse: () => AttendanceStatus.present,
            ),
            declaredBy: (a['declared_by'] as String?) ?? 'teacher',
            validated: a['validated'] == 1 || a['validated'] == true,
            date: DateTime.tryParse('${a['date']}') ?? DateTime.now(),
          )));

    claims
      ..clear()
      ..addAll((json['claims'] as List).map((c) => ClaimModel(
            id: c['id'] as String,
            studentId: c['student_id'] as String,
            sessionId: c['session_id'] as String,
            reason: c['reason'] as String,
            status: ClaimStatus.values.firstWhere(
              (st) => st.name == c['status'],
              orElse: () => ClaimStatus.pending,
            ),
            createdAt:
                DateTime.tryParse('${c['created_at']}') ?? DateTime.now(),
          )));

    badges
      ..clear()
      ..addAll((json['badges'] as List).map((b) => BadgeModel(
            id: b['id'] as String,
            studentId: b['student_id'] as String,
            sessionId: b['session_id'] as String,
            emoji: b['emoji'] as String,
            label: b['label'] as String,
            isPositive: b['is_positive'] == 1 || b['is_positive'] == true,
            timestamp: DateTime.tryParse('${b['timestamp']}') ?? DateTime.now(),
          )));

    final r = json['rules'] as Map<String, dynamic>?;
    if (r != null) {
      rules = InstitutionRules(
        minAttendanceRate:
            (r['min_attendance_rate'] as num?)?.toDouble() ?? 75.0,
        maxAbsences: (r['max_absences'] as num?)?.toInt() ?? 4,
        lateGraceMinutes: (r['late_grace_minutes'] as num?)?.toInt() ?? 15,
        allowSelfDeclaration:
            r['allow_self_declaration'] == 1 ||
            r['allow_self_declaration'] == true,
      );
    }

    auditLogs
      ..clear()
      ..addAll((json['auditLogs'] as List).map((l) => AuditEntry(
            id: l['id'] as String,
            actor: l['actor'] as String,
            action: l['action'] as String,
            detail: l['detail'] as String,
            timestamp: DateTime.tryParse('${l['timestamp']}') ?? DateTime.now(),
          )));

    final qr = json['qrSession'] as Map<String, dynamic>?;
    if (qr != null && qr['session_id'] != null && qr['expires_at'] != null) {
      final exp = DateTime.tryParse('${qr['expires_at']}');
      if (exp != null && DateTime.now().isBefore(exp)) {
        activeQrSessionId = qr['session_id'] as String;
        activeQrPin = qr['pin'] as String?;
        qrExpiresAt = exp;
        qrCheckedInStudentIds
          ..clear()
          ..addAll(
            ((qr['checked_in_student_ids'] as List?) ?? []).cast<String>(),
          );
      } else {
        stopQr(sync: false);
      }
    } else {
      stopQr(sync: false);
    }

    return true;
  }

  void _seed() {
    users.addAll([
      const UserModel(
        id: 's1',
        name: 'Youssef Ben Ali',
        email: 'youssef.benali@univ.tn',
        role: UserRole.student,
        groupId: 'CS-2A',
      ),
      const UserModel(
        id: 's2',
        name: 'Salma Trabelsi',
        email: 'salma.trabelsi@univ.tn',
        role: UserRole.student,
        groupId: 'CS-2A',
      ),
      const UserModel(
        id: 's3',
        name: 'Amine Gharbi',
        email: 'amine.gharbi@univ.tn',
        role: UserRole.student,
        groupId: 'CS-2A',
      ),
      const UserModel(
        id: 's4',
        name: 'Nour Khelifi',
        email: 'nour.khelifi@univ.tn',
        role: UserRole.student,
        groupId: 'CS-2A',
      ),
      const UserModel(
        id: 's5',
        name: 'Mehdi Mansour',
        email: 'mehdi.mansour@univ.tn',
        role: UserRole.student,
        groupId: 'CS-2A',
      ),
      const UserModel(
        id: 't1',
        name: 'Prof. Karim Mansouri',
        email: 'k.mansouri@univ.tn',
        role: UserRole.teacher,
      ),
      const UserModel(
        id: 't2',
        name: 'Prof. Nadia Haddad',
        email: 'n.haddad@univ.tn',
        role: UserRole.teacher,
      ),
      const UserModel(
        id: 'd1',
        name: 'Dir. Tarek Chaabane',
        email: 't.chaabane@univ.tn',
        role: UserRole.director,
      ),
    ]);

    courses.addAll([
      const CourseModel(
        id: 'c1',
        name: 'Flutter & Mobile Dev',
        teacherId: 't1',
        color: '#4F46E5',
      ),
      const CourseModel(
        id: 'c2',
        name: 'Databases & SQL',
        teacherId: 't1',
        color: '#10B981',
      ),
      const CourseModel(
        id: 'c3',
        name: 'Algorithms & Data Structures',
        teacherId: 't2',
        color: '#3B82F6',
      ),
      const CourseModel(
        id: 'c4',
        name: 'Web Engineering',
        teacherId: 't2',
        color: '#8B5CF6',
      ),
      const CourseModel(
        id: 'c5',
        name: 'Computer Networks',
        teacherId: 't1',
        color: '#F59E0B',
      ),
    ]);

    sessions.addAll([
      const SessionModel(id: 'se1', courseId: 'c1', room: 'Lab M2', dayOfWeek: 1, startTime: '08:30', endTime: '10:00'),
      const SessionModel(id: 'se2', courseId: 'c2', room: 'Room B12', dayOfWeek: 1, startTime: '10:15', endTime: '11:45'),
      const SessionModel(id: 'se3', courseId: 'c3', room: 'Amphi A', dayOfWeek: 2, startTime: '08:30', endTime: '10:00'),
      const SessionModel(id: 'se4', courseId: 'c4', room: 'Lab W1', dayOfWeek: 2, startTime: '14:00', endTime: '15:30'),
      const SessionModel(id: 'se5', courseId: 'c5', room: 'Net Lab', dayOfWeek: 3, startTime: '10:15', endTime: '11:45'),
      const SessionModel(id: 'se6', courseId: 'c1', room: 'Lab M2', dayOfWeek: 3, startTime: '14:00', endTime: '15:30'),
      const SessionModel(id: 'se7', courseId: 'c2', room: 'Room B12', dayOfWeek: 4, startTime: '08:30', endTime: '10:00'),
      const SessionModel(id: 'se8', courseId: 'c3', room: 'Amphi A', dayOfWeek: 4, startTime: '10:15', endTime: '11:45'),
      const SessionModel(id: 'se9', courseId: 'c4', room: 'Lab W1', dayOfWeek: 5, startTime: '09:00', endTime: '10:30'),
      const SessionModel(id: 'se10', courseId: 'c5', room: 'Net Lab', dayOfWeek: 5, startTime: '14:00', endTime: '15:30'),
    ]);

    final now = DateTime.now();
    attendance.addAll([
      AttendanceModel(id: 'a1', studentId: 's1', sessionId: 'se1', status: AttendanceStatus.present, declaredBy: 'qr', validated: true, date: now.subtract(const Duration(days: 6))),
      AttendanceModel(id: 'a2', studentId: 's2', sessionId: 'se1', status: AttendanceStatus.absent, declaredBy: 'teacher', validated: true, date: now.subtract(const Duration(days: 6))),
      AttendanceModel(id: 'a3', studentId: 's3', sessionId: 'se1', status: AttendanceStatus.late_, declaredBy: 'student', validated: false, date: now.subtract(const Duration(days: 6))),
      AttendanceModel(id: 'a4', studentId: 's4', sessionId: 'se1', status: AttendanceStatus.present, declaredBy: 'qr', validated: true, date: now.subtract(const Duration(days: 6))),
      AttendanceModel(id: 'a5', studentId: 's5', sessionId: 'se1', status: AttendanceStatus.present, declaredBy: 'teacher', validated: true, date: now.subtract(const Duration(days: 6))),
      AttendanceModel(id: 'a6', studentId: 's1', sessionId: 'se2', status: AttendanceStatus.present, declaredBy: 'student', validated: false, date: now.subtract(const Duration(days: 5))),
      AttendanceModel(id: 'a7', studentId: 's2', sessionId: 'se2', status: AttendanceStatus.present, declaredBy: 'teacher', validated: true, date: now.subtract(const Duration(days: 5))),
      AttendanceModel(id: 'a8', studentId: 's4', sessionId: 'se2', status: AttendanceStatus.absent, declaredBy: 'teacher', validated: true, date: now.subtract(const Duration(days: 5))),
      AttendanceModel(id: 'a9', studentId: 's1', sessionId: 'se3', status: AttendanceStatus.absent, declaredBy: 'teacher', validated: true, date: now.subtract(const Duration(days: 4))),
      AttendanceModel(id: 'a10', studentId: 's2', sessionId: 'se3', status: AttendanceStatus.absent, declaredBy: 'teacher', validated: true, date: now.subtract(const Duration(days: 4))),
      AttendanceModel(id: 'a11', studentId: 's3', sessionId: 'se3', status: AttendanceStatus.present, declaredBy: 'qr', validated: true, date: now.subtract(const Duration(days: 4))),
    ]);

    claims.addAll([
      ClaimModel(
        id: 'cl1',
        studentId: 's1',
        sessionId: 'se3',
        reason: 'Medical appointment (certificate ready)',
        status: ClaimStatus.pending,
        createdAt: now.subtract(const Duration(days: 3)),
      ),
      ClaimModel(
        id: 'cl2',
        studentId: 's2',
        sessionId: 'se1',
        reason: 'Train delay on Tunis-Sousse line',
        status: ClaimStatus.escalated,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      ClaimModel(
        id: 'cl3',
        studentId: 's4',
        sessionId: 'se2',
        reason: 'Family urgent matter',
        status: ClaimStatus.pending,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ]);

    badges.addAll([
      BadgeModel(
        id: 'b1',
        studentId: 's1',
        sessionId: 'se1',
        emoji: '⭐',
        label: 'Great Work',
        isPositive: true,
        timestamp: now.subtract(const Duration(days: 6)),
      ),
      BadgeModel(
        id: 'b2',
        studentId: 's1',
        sessionId: 'se2',
        emoji: '🙋',
        label: 'Participation',
        isPositive: true,
        timestamp: now.subtract(const Duration(days: 5)),
      ),
      BadgeModel(
        id: 'b3',
        studentId: 's3',
        sessionId: 'se1',
        emoji: '📵',
        label: 'Phone Usage',
        isPositive: false,
        timestamp: now.subtract(const Duration(days: 6)),
      ),
    ]);

    auditLogs.addAll([
      AuditEntry(
        id: 'au1',
        actor: 'Prof. Karim Mansouri',
        action: 'QR Session',
        detail: 'Started QR roll call for Flutter & Mobile Dev',
        timestamp: now.subtract(const Duration(days: 6)),
      ),
      AuditEntry(
        id: 'au2',
        actor: 'Salma Trabelsi',
        action: 'Claim Appealed',
        detail: 'Escalated Flutter & Mobile Dev absence to Director',
        timestamp: now.subtract(const Duration(days: 2)),
      ),
      AuditEntry(
        id: 'au3',
        actor: 'Youssef Ben Ali',
        action: 'Self-Declared',
        detail: 'Declared Present for Databases & SQL',
        timestamp: now.subtract(const Duration(days: 1)),
      ),
    ]);
  }

  void log(String actor, String action, String detail) {
    auditLogs.insert(
      0,
      AuditEntry(
        id: _genId('au'),
        actor: actor,
        action: action,
        detail: detail,
        timestamp: DateTime.now(),
      ),
    );
  }

  // --- Lookups ---
  UserModel? getUserById(String id) {
    for (final u in users) {
      if (u.id == id) return u;
    }
    return null;
  }

  CourseModel? getCourseById(String id) {
    for (final c in courses) {
      if (c.id == id) return c;
    }
    return null;
  }

  SessionModel? getSessionById(String id) {
    for (final s in sessions) {
      if (s.id == id) return s;
    }
    return null;
  }

  String courseName(String courseId) => getCourseById(courseId)?.name ?? courseId;
  String studentName(String studentId) => getUserById(studentId)?.name ?? studentId;
  String teacherNameForCourse(String courseId) {
    final c = getCourseById(courseId);
    if (c == null) return '';
    return getUserById(c.teacherId)?.name ?? '';
  }

  String sessionCourseName(String sessionId) => courseName(getSessionById(sessionId)?.courseId ?? '');

  List<UserModel> get students => users.where((u) => u.role == UserRole.student).toList();
  List<UserModel> get teachers => users.where((u) => u.role == UserRole.teacher).toList();
  UserModel get director => users.firstWhere((u) => u.role == UserRole.director);

  List<SessionModel> sessionsForTeacher(String teacherId) {
    final courseIds = courses.where((c) => c.teacherId == teacherId).map((c) => c.id).toSet();
    return sessions.where((s) => courseIds.contains(s.courseId)).toList();
  }

  List<UserModel> studentsInSession(String sessionId) => students;

  List<AttendanceModel> attendanceForStudent(String studentId) =>
      attendance.where((a) => a.studentId == studentId).toList();

  AttendanceModel? attendanceForStudentSession(String studentId, String sessionId) {
    for (final a in attendance) {
      if (a.studentId == studentId && a.sessionId == sessionId) return a;
    }
    return null;
  }

  List<AttendanceModel> attendanceForSession(String sessionId) =>
      attendance.where((a) => a.sessionId == sessionId).toList();

  double attendanceRate(String studentId) {
    final records = attendanceForStudent(studentId);
    if (records.isEmpty) return 100.0;
    final ok = records.where((a) => a.status != AttendanceStatus.absent).length;
    return (ok / records.length) * 100;
  }

  int absencesCount(String studentId) =>
      attendanceForStudent(studentId).where((a) => a.status == AttendanceStatus.absent).length;

  bool isAtRisk(String studentId) =>
      attendanceRate(studentId) < rules.minAttendanceRate ||
      absencesCount(studentId) >= rules.maxAbsences;

  List<AttendanceModel> pendingDeclarationsForTeacher(String teacherId) {
    final mySessionIds = sessionsForTeacher(teacherId).map((s) => s.id).toSet();
    return attendance
        .where((a) => !a.validated && mySessionIds.contains(a.sessionId))
        .toList();
  }

  List<ClaimModel> claimsForStudent(String studentId) =>
      claims.where((c) => c.studentId == studentId).toList();

  List<ClaimModel> claimsForTeacher(String teacherId) {
    final mySessions = sessionsForTeacher(teacherId).map((s) => s.id).toSet();
    return claims.where((c) => c.status == ClaimStatus.pending && mySessions.contains(c.sessionId)).toList();
  }

  List<ClaimModel> get pendingClaims =>
      claims.where((c) => c.status == ClaimStatus.pending).toList();

  List<ClaimModel> get escalatedClaims =>
      claims.where((c) => c.status == ClaimStatus.escalated).toList();

  List<BadgeModel> badgesForStudent(String studentId) =>
      badges.where((b) => b.studentId == studentId).toList();

  List<BadgeModel> badgesForStudentSession(String studentId, String sessionId) =>
      badges.where((b) => b.studentId == studentId && b.sessionId == sessionId).toList();

  // --- Actions (Optimistic + MySQL sync) ---
  void markAttendance(String studentId, String sessionId, AttendanceStatus status, {String actor = 'Teacher'}) {
    String id = _genId('a');
    var found = false;
    for (final a in attendance) {
      if (a.studentId == studentId && a.sessionId == sessionId) {
        a.status = status;
        a.declaredBy = 'teacher';
        a.validated = true;
        id = a.id;
        found = true;
        break;
      }
    }
    if (!found) {
      attendance.add(AttendanceModel(
        id: id,
        studentId: studentId,
        sessionId: sessionId,
        status: status,
        declaredBy: 'teacher',
        validated: true,
        date: DateTime.now(),
      ));
    }
    final detail = '${studentName(studentId)} → ${status.name} (${sessionCourseName(sessionId)})';
    final action = found ? 'Attendance Updated' : 'Attendance Marked';
    log(actor, action, detail);
    if (syncToApi) {
      unawaited(MysqlApiService.saveAttendance(
        id: id,
        studentId: studentId,
        sessionId: sessionId,
        status: status.name,
        declaredBy: 'teacher',
        validated: true,
        actor: actor,
        auditAction: action,
        auditDetail: detail,
      ));
    }
  }

  bool declareAttendance(String studentId, String sessionId, AttendanceStatus status) {
    if (!rules.allowSelfDeclaration) return false;
    String id = _genId('a');
    var found = false;
    for (final a in attendance) {
      if (a.studentId == studentId && a.sessionId == sessionId) {
        a.status = status;
        a.declaredBy = 'student';
        a.validated = false;
        id = a.id;
        found = true;
        break;
      }
    }
    if (!found) {
      attendance.add(AttendanceModel(
        id: id,
        studentId: studentId,
        sessionId: sessionId,
        status: status,
        declaredBy: 'student',
        validated: false,
        date: DateTime.now(),
      ));
    }
    final actor = studentName(studentId);
    final detail = '${status.name} in ${sessionCourseName(sessionId)}';
    log(actor, 'Self-Declared', detail);
    if (syncToApi) {
      unawaited(MysqlApiService.saveAttendance(
        id: id,
        studentId: studentId,
        sessionId: sessionId,
        status: status.name,
        declaredBy: 'student',
        validated: false,
        actor: actor,
        auditAction: 'Self-Declared',
        auditDetail: detail,
      ));
    }
    return true;
  }

  void validateDeclaration(String attendanceId, {AttendanceStatus? correctedStatus, String actor = 'Teacher'}) {
    for (final a in attendance) {
      if (a.id == attendanceId) {
        if (correctedStatus != null) {
          a.status = correctedStatus;
        }
        a.validated = true;
        final detail = '${studentName(a.studentId)} → ${a.status.name} (${sessionCourseName(a.sessionId)})';
        log(actor, correctedStatus != null ? 'Corrected & Validated' : 'Validated', detail);
        if (syncToApi) {
          unawaited(MysqlApiService.validateAttendance(
            id: attendanceId,
            status: correctedStatus?.name,
            actor: actor,
            auditDetail: detail,
          ));
        }
        return;
      }
    }
  }

  void submitClaim(String studentId, String sessionId, String reason) {
    final id = _genId('cl');
    claims.add(ClaimModel(
      id: id,
      studentId: studentId,
      sessionId: sessionId,
      reason: reason,
      createdAt: DateTime.now(),
    ));
    final actor = studentName(studentId);
    final detail = '${sessionCourseName(sessionId)}: $reason';
    log(actor, 'Claim Submitted', detail);
    if (syncToApi) {
      unawaited(MysqlApiService.createClaim(
        id: id,
        studentId: studentId,
        sessionId: sessionId,
        reason: reason,
        actor: actor,
        auditDetail: detail,
      ));
    }
  }

  void resolveClaim(String claimId, ClaimStatus newStatus, {String actor = 'Staff'}) {
    for (final c in claims) {
      if (c.id == claimId) {
        c.status = newStatus;
        if (newStatus == ClaimStatus.approved) {
          markAttendance(c.studentId, c.sessionId, AttendanceStatus.excused, actor: actor);
        }
        final detail = '${studentName(c.studentId)} (${sessionCourseName(c.sessionId)})';
        log(actor, 'Claim ${newStatus.name}', detail);
        if (syncToApi) {
          unawaited(MysqlApiService.resolveClaim(
            id: claimId,
            status: newStatus.name,
            studentId: c.studentId,
            sessionId: c.sessionId,
            actor: actor,
            auditDetail: detail,
          ));
        }
        return;
      }
    }
  }

  void addBadge(String studentId, String sessionId, String emoji, String label, bool isPositive, {String actor = 'Teacher'}) {
    final id = _genId('b');
    badges.add(BadgeModel(
      id: id,
      studentId: studentId,
      sessionId: sessionId,
      emoji: emoji,
      label: label,
      isPositive: isPositive,
      timestamp: DateTime.now(),
    ));
    final detail = '$emoji $label → ${studentName(studentId)}';
    log(actor, 'Badge Awarded', detail);
    if (syncToApi) {
      unawaited(MysqlApiService.createBadge(
        id: id,
        studentId: studentId,
        sessionId: sessionId,
        emoji: emoji,
        label: label,
        isPositive: isPositive,
        actor: actor,
        auditDetail: detail,
      ));
    }
  }

  void removeBadge(String badgeId) {
    badges.removeWhere((b) => b.id == badgeId);
    if (syncToApi) {
      unawaited(MysqlApiService.deleteBadge(badgeId));
    }
  }

  void updateRules(InstitutionRules updated, {String actor = 'Director'}) {
    rules = updated;
    log(
      actor,
      'Rules Updated',
      'Min ${rules.minAttendanceRate.round()}% • Max ${rules.maxAbsences} abs • Self-declare: ${rules.allowSelfDeclaration ? "ON" : "OFF"}',
    );
    if (syncToApi) {
      unawaited(MysqlApiService.saveRules(
        minAttendanceRate: updated.minAttendanceRate,
        maxAbsences: updated.maxAbsences,
        lateGraceMinutes: updated.lateGraceMinutes,
        allowSelfDeclaration: updated.allowSelfDeclaration,
        actor: actor,
      ));
    }
  }

  // --- QR ---
  void startQr(String sessionId, {String actor = 'Teacher'}) {
    activeQrSessionId = sessionId;
    activeQrPin = '${Random().nextInt(9000) + 1000}';
    qrExpiresAt = DateTime.now().add(const Duration(minutes: 5));
    qrCheckedInStudentIds.clear();
    final detail = 'Opened QR check-in for ${sessionCourseName(sessionId)}';
    log(actor, 'QR Started', detail);
    if (syncToApi) {
      unawaited(MysqlApiService.startQr(
        sessionId: sessionId,
        pin: activeQrPin!,
        actor: actor,
        auditDetail: detail,
      ));
    }
  }

  void stopQr({bool sync = true}) {
    activeQrSessionId = null;
    activeQrPin = null;
    qrExpiresAt = null;
    qrCheckedInStudentIds.clear();
    if (sync && syncToApi) {
      unawaited(MysqlApiService.stopQr());
    }
  }

  bool get isQrActive =>
      activeQrSessionId != null &&
      qrExpiresAt != null &&
      DateTime.now().isBefore(qrExpiresAt!);

  int get qrSecondsLeft {
    if (!isQrActive) return 0;
    return qrExpiresAt!.difference(DateTime.now()).inSeconds.clamp(0, 300);
  }

  bool checkInWithPin(String studentId, String pin) {
    if (!isQrActive || pin.trim() != activeQrPin) return false;
    _markQrPresent(studentId);
    return true;
  }

  /// Parses scanned QR payload formatted as `ASSIDUFLOW:<sessionId>:<pin>`
  bool checkInWithQrPayload(String studentId, String raw) {
    final trimmed = raw.trim();
    if (trimmed.startsWith('ASSIDUFLOW:')) {
      final parts = trimmed.split(':');
      if (parts.length == 3) {
        final sessionId = parts[1];
        final pin = parts[2];
        if (isQrActive && sessionId == activeQrSessionId && pin == activeQrPin) {
          _markQrPresent(studentId);
          return true;
        }
      }
      return false;
    }
    return checkInWithPin(studentId, trimmed);
  }

  bool checkInDirectQr(String studentId) {
    if (!isQrActive) return false;
    _markQrPresent(studentId);
    return true;
  }

  void _markQrPresent(String studentId) {
    final sessionId = activeQrSessionId!;
    var found = false;
    for (final a in attendance) {
      if (a.studentId == studentId && a.sessionId == sessionId) {
        a.status = AttendanceStatus.present;
        a.declaredBy = 'qr';
        a.validated = true;
        found = true;
        break;
      }
    }
    if (!found) {
      attendance.add(AttendanceModel(
        id: _genId('a'),
        studentId: studentId,
        sessionId: sessionId,
        status: AttendanceStatus.present,
        declaredBy: 'qr',
        validated: true,
        date: DateTime.now(),
      ));
    }
    qrCheckedInStudentIds.add(studentId);
    final actor = studentName(studentId);
    final detail = sessionCourseName(sessionId);
    log(actor, 'QR Check-In', detail);
    if (syncToApi) {
      unawaited(MysqlApiService.qrCheckIn(
        studentId: studentId,
        sessionId: sessionId,
        actor: actor,
        auditDetail: detail,
      ));
    }
  }

  // --- Stats ---
  int get totalAbsences => attendance.where((a) => a.status == AttendanceStatus.absent).length;
  int get totalPresent => attendance.where((a) => a.status == AttendanceStatus.present).length;
  int get totalLate => attendance.where((a) => a.status == AttendanceStatus.late_).length;
  int get totalExcused => attendance.where((a) => a.status == AttendanceStatus.excused).length;

  double get overallRate {
    if (attendance.isEmpty) return 100.0;
    final ok = attendance.where((a) => a.status != AttendanceStatus.absent).length;
    return (ok / attendance.length) * 100;
  }
}
