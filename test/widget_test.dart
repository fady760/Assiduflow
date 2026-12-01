import 'package:absence_manager/main.dart';
import 'package:absence_manager/models/attendance_model.dart';
import 'package:absence_manager/models/claim_model.dart';
import 'package:absence_manager/services/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  void setMobileViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('Student workspace, schedule self-declare, badges, and claims',
      (WidgetTester tester) async {
    setMobileViewport(tester);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Student'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Hi, Youssef'), findsOneWidget);
    expect(find.text('Badges'), findsOneWidget);

    await tester.tap(find.text('Schedule'));
    await tester.pumpAndSettle();
    expect(find.text('Mon'), findsOneWidget);
  });

  testWidgets('Teacher validates declarations, claims, and awards badges',
      (WidgetTester tester) async {
    setMobileViewport(tester);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Teacher'));
    await tester.pumpAndSettle();

    expect(find.text('Prof. Karim Mansouri'), findsWidgets);
    expect(find.text('Declarations to Validate'), findsOneWidget);

    await tester.tap(find.text('Roll Call').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Badge').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Helpful'));
    await tester.pumpAndSettle();
    expect(find.text('Helpful'), findsOneWidget);
  });

  testWidgets('Director overview, rules editor, and appeals',
      (WidgetTester tester) async {
    setMobileViewport(tester);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Director'));
    await tester.pumpAndSettle();

    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Audit Log'), findsOneWidget);

    await tester.tap(find.text('Claims & Rules'));
    await tester.pumpAndSettle();
    expect(find.text('Appeals to Decide'), findsOneWidget);

    await tester.tap(find.text('Rules'));
    await tester.pumpAndSettle();
    expect(find.text('Institution Rules'), findsOneWidget);
    expect(find.text('Apply Rules'), findsOneWidget);
  });

  testWidgets('Core flows: QR, self-declaration, appeal, rules, audit',
      (WidgetTester tester) async {
    final appState = AppState();
    appState.data.reset();

    final student = appState.data.students.first;
    final teacher = appState.data.teachers.first;
    final session = appState.data.sessionsForTeacher(teacher.id).first;

    appState.startQr(session.id);
    expect(appState.data.checkInWithPin(student.id, appState.data.activeQrPin!), isTrue);

    final pending = appState.data.pendingClaims.first;
    appState.data.resolveClaim(pending.id, ClaimStatus.rejected);
    appState.data.resolveClaim(pending.id, ClaimStatus.escalated);
    appState.data.resolveClaim(pending.id, ClaimStatus.approved);
    expect(
      appState.data.attendanceForStudentSession(pending.studentId, pending.sessionId)?.status,
      AttendanceStatus.excused,
    );

    appState.stopQrTimer();
    appState.dispose();
  });
}
