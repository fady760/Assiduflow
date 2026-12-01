import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class MysqlApiService {
  /// Use localhost for Web/Windows/macOS, 10.0.2.2 for Android Emulator
  static String get baseUrl {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://localhost:3001/api';
    }
    return 'http://localhost:3001/api';
  }

  static final Map<String, String> _headers = {
    'Content-Type': 'application/json',
  };

  static Future<int?> fetchVersion() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/version'))
          .timeout(const Duration(seconds: 2));
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        return (body['version'] as num?)?.toInt();
      }
    } catch (_) {}
    return null;
  }

  static Future<Map<String, dynamic>?> fetchState() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/state'))
          .timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('MySQL API fetchState skipped/offline: $e');
    }
    return null;
  }

  static Future<({Map<String, dynamic>? user, String? error})> loginUser({
    required String email,
    required String password,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/login'),
            headers: _headers,
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 4));
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200) {
        return (user: body['user'] as Map<String, dynamic>, error: null);
      }
      return (user: null, error: (body['error'] as String?) ?? 'Login failed');
    } catch (e) {
      return (user: null, error: 'Cannot reach server');
    }
  }

  static Future<({Map<String, dynamic>? user, String? error})> registerUser({
    required String name,
    required String email,
    required String password,
    required String role,
    String? groupId,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/register'),
            headers: _headers,
            body: jsonEncode({
              'name': name,
              'email': email,
              'password': password,
              'role': role,
              'groupId': groupId,
            }),
          )
          .timeout(const Duration(seconds: 4));
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200) {
        return (user: body['user'] as Map<String, dynamic>, error: null);
      }
      return (
        user: null,
        error: (body['error'] as String?) ?? 'Registration failed',
      );
    } catch (e) {
      return (user: null, error: 'Cannot reach server');
    }
  }

  static Future<void> _post(String path, Map<String, dynamic> body) async {
    try {
      await http
          .post(
            Uri.parse('$baseUrl$path'),
            headers: _headers,
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('MySQL API POST $path error: $e');
    }
  }

  static Future<void> _put(String path, Map<String, dynamic> body) async {
    try {
      await http
          .put(
            Uri.parse('$baseUrl$path'),
            headers: _headers,
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('MySQL API PUT $path error: $e');
    }
  }

  static Future<void> _delete(String path) async {
    try {
      await http
          .delete(Uri.parse('$baseUrl$path'))
          .timeout(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('MySQL API DELETE $path error: $e');
    }
  }

  static Future<void> saveAttendance({
    required String id,
    required String studentId,
    required String sessionId,
    required String status,
    required String declaredBy,
    required bool validated,
    required String actor,
    required String auditAction,
    required String auditDetail,
  }) =>
      _post('/attendance', {
        'id': id,
        'studentId': studentId,
        'sessionId': sessionId,
        'status': status,
        'declaredBy': declaredBy,
        'validated': validated,
        'actor': actor,
        'auditAction': auditAction,
        'auditDetail': auditDetail,
      });

  static Future<void> validateAttendance({
    required String id,
    String? status,
    required String actor,
    required String auditDetail,
  }) =>
      _post('/attendance/validate', {
        'id': id,
        'status': status,
        'actor': actor,
        'auditDetail': auditDetail,
      });

  static Future<void> createClaim({
    required String id,
    required String studentId,
    required String sessionId,
    required String reason,
    required String actor,
    required String auditDetail,
  }) =>
      _post('/claims', {
        'id': id,
        'studentId': studentId,
        'sessionId': sessionId,
        'reason': reason,
        'actor': actor,
        'auditDetail': auditDetail,
      });

  static Future<void> resolveClaim({
    required String id,
    required String status,
    required String studentId,
    required String sessionId,
    required String actor,
    required String auditDetail,
  }) =>
      _post('/claims/resolve', {
        'id': id,
        'status': status,
        'studentId': studentId,
        'sessionId': sessionId,
        'actor': actor,
        'auditDetail': auditDetail,
      });

  static Future<void> createBadge({
    required String id,
    required String studentId,
    required String sessionId,
    required String emoji,
    required String label,
    required bool isPositive,
    required String actor,
    required String auditDetail,
  }) =>
      _post('/badges', {
        'id': id,
        'studentId': studentId,
        'sessionId': sessionId,
        'emoji': emoji,
        'label': label,
        'isPositive': isPositive,
        'actor': actor,
        'auditDetail': auditDetail,
      });

  static Future<void> deleteBadge(String id) => _delete('/badges/$id');

  static Future<void> saveRules({
    required double minAttendanceRate,
    required int maxAbsences,
    required int lateGraceMinutes,
    required bool allowSelfDeclaration,
    required String actor,
  }) =>
      _put('/rules', {
        'minAttendanceRate': minAttendanceRate,
        'maxAbsences': maxAbsences,
        'lateGraceMinutes': lateGraceMinutes,
        'allowSelfDeclaration': allowSelfDeclaration,
        'actor': actor,
      });

  static Future<void> startQr({
    required String sessionId,
    required String pin,
    required String actor,
    required String auditDetail,
  }) =>
      _post('/qr/start', {
        'sessionId': sessionId,
        'pin': pin,
        'actor': actor,
        'auditDetail': auditDetail,
      });

  static Future<void> stopQr() => _post('/qr/stop', {});

  static Future<void> qrCheckIn({
    required String studentId,
    required String sessionId,
    required String actor,
    required String auditDetail,
  }) =>
      _post('/qr/checkin', {
        'studentId': studentId,
        'sessionId': sessionId,
        'actor': actor,
        'auditDetail': auditDetail,
      });
}
