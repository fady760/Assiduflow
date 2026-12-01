import 'dart:async';
import 'package:flutter/material.dart';
import 'mock_data_service.dart';
import 'mysql_api_service.dart';
import '../models/user_model.dart';

class AppState extends ChangeNotifier {
  final MockDataService data;
  UserModel? currentUser;
  int navIndex = 0;
  String? selectedTeacherSessionId;
  bool isSyncing = false;
  bool _pollingVersion = false;
  Timer? _qrTimer;
  Timer? _realtimeTimer;

  AppState({bool syncToApi = true}) : data = MockDataService(syncToApi: syncToApi);

  Future<void> syncWithDatabase({bool silent = false}) async {
    if (!data.syncToApi) return;
    if (!silent) {
      isSyncing = true;
      notifyListeners();
    }
    await data.loadFromMySql();
    if (data.dbConnected) {
      _startRealtimePolling();
    }
    if (data.isQrActive) {
      _startLocalQrTicker();
    } else {
      _qrTimer?.cancel();
    }
    isSyncing = false;
    notifyListeners();
  }

  void _startRealtimePolling() {
    if (_realtimeTimer != null) return;
    _realtimeTimer = Timer.periodic(
      const Duration(milliseconds: 1500),
      (_) async {
        if (_pollingVersion || !data.syncToApi) return;
        _pollingVersion = true;
        try {
          final v = await MysqlApiService.fetchVersion();
          if (v != null && v != data.serverVersion) {
            await syncWithDatabase(silent: true);
          }
        } finally {
          _pollingVersion = false;
        }
      },
    );
  }

  void login(UserModel user) {
    currentUser = user;
    navIndex = 0;
    if (user.role == UserRole.teacher) {
      final list = data.sessionsForTeacher(user.id);
      selectedTeacherSessionId = list.isNotEmpty ? list.first.id : null;
    } else {
      selectedTeacherSessionId = null;
    }
    notifyListeners();
  }

  Future<String?> loginWithCredentials(String email, String password) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || password.isEmpty) {
      return 'Enter email and password';
    }

    if (data.syncToApi && data.dbConnected) {
      final res = await MysqlApiService.loginUser(
        email: trimmedEmail,
        password: password,
      );
      if (res.error != null || res.user == null) {
        return res.error ?? 'Invalid credentials';
      }
      await data.loadFromMySql();
      final u = res.user!;
      final user = UserModel(
        id: u['id'] as String,
        name: u['name'] as String,
        email: u['email'] as String,
        role: UserRole.values.firstWhere(
          (r) => r.name == u['role'],
          orElse: () => UserRole.student,
        ),
        groupId: u['group_id'] as String?,
      );
      login(user);
      return null;
    }

    for (final u in data.users) {
      if (u.email.toLowerCase() == trimmedEmail.toLowerCase() &&
          password == '123456') {
        login(u);
        return null;
      }
    }
    return 'Invalid email or password (demo: 123456)';
  }

  Future<String?> registerAccount({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String? groupId,
  }) async {
    if (name.trim().isEmpty || email.trim().isEmpty || password.length < 4) {
      return 'Fill all fields (password 4+ chars)';
    }

    if (data.syncToApi && data.dbConnected) {
      final res = await MysqlApiService.registerUser(
        name: name.trim(),
        email: email.trim(),
        password: password,
        role: role.name,
        groupId: role == UserRole.student ? (groupId?.trim() ?? 'CS-2A') : null,
      );
      if (res.error != null || res.user == null) {
        return res.error ?? 'Registration failed';
      }
      await data.loadFromMySql();
      final u = res.user!;
      final user = UserModel(
        id: u['id'] as String,
        name: u['name'] as String,
        email: u['email'] as String,
        role: UserRole.values.firstWhere(
          (r) => r.name == u['role'],
          orElse: () => role,
        ),
        groupId: u['group_id'] as String?,
      );
      login(user);
      return null;
    }

    final local = UserModel(
      id: 'u_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      email: email.trim().toLowerCase(),
      role: role,
      groupId: role == UserRole.student ? (groupId?.trim() ?? 'CS-2A') : null,
    );
    data.users.add(local);
    login(local);
    return null;
  }

  void logout() {
    _qrTimer?.cancel();
    currentUser = null;
    navIndex = 0;
    selectedTeacherSessionId = null;
    notifyListeners();
  }

  void setNavIndex(int index) {
    if (navIndex == index) return;
    navIndex = index;
    notifyListeners();
  }

  void openRollCallForSession(String sessionId) {
    selectedTeacherSessionId = sessionId;
    navIndex = 2;
    notifyListeners();
  }

  void selectTeacherSession(String sessionId) {
    selectedTeacherSessionId = sessionId;
    notifyListeners();
  }

  void refresh() => notifyListeners();

  void startQr(String sessionId) {
    data.startQr(
      sessionId,
      actor: currentUser?.name ?? 'Teacher',
    );
    _startLocalQrTicker();
    notifyListeners();
  }

  void _startLocalQrTicker() {
    _qrTimer?.cancel();
    _qrTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!data.isQrActive) {
        _qrTimer?.cancel();
      }
      notifyListeners();
    });
  }

  void stopQrTimer() {
    _qrTimer?.cancel();
    data.stopQr();
    notifyListeners();
  }

  @override
  void dispose() {
    _qrTimer?.cancel();
    _realtimeTimer?.cancel();
    super.dispose();
  }
}

class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState state,
    required super.child,
  }) : super(notifier: state);

  static AppState of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppStateScope>()!.notifier!;
  }
}
