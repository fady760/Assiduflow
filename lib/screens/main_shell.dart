import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/app_state.dart';
import '../widgets/role_switcher_sheet.dart';
import '../widgets/status_badge.dart';
import 'student/student_dashboard_screen.dart';
import 'student/student_history_claims_screen.dart';
import 'teacher/teacher_dashboard_screen.dart';
import 'teacher/teacher_session_screen.dart';
import 'director/director_dashboard_screen.dart';
import 'director/director_claims_rules_screen.dart';
import 'timetable_screen.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final user = state.currentUser!;
    final role = user.role;

    final destinations = _destinations(role, state);
    final screens = _screens(role);
    final tab = state.navIndex.clamp(0, screens.length - 1);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            UserAvatar(name: user.name, role: role, size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                user.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (state.data.dbConnected)
            IconButton(
              icon: Icon(
                Icons.sync_rounded,
                size: 20,
                color: state.isSyncing ? const Color(0xFF4F46E5) : const Color(0xFF10B981),
              ),
              tooltip: 'MySQL Synced (Tap to refresh)',
              onPressed: state.syncWithDatabase,
            ),
          const RoleSwitcherButton(),
          IconButton(
            icon: const Icon(Icons.logout_rounded, size: 20),
            tooltip: 'Logout',
            onPressed: state.logout,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: screens[tab],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: state.setNavIndex,
        destinations: destinations,
      ),
    );
  }

  List<NavigationDestination> _destinations(UserRole role, AppState state) {
    switch (role) {
      case UserRole.student:
        return const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today_rounded),
            label: 'Schedule',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Claims',
          ),
        ];
      case UserRole.teacher:
        return const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today_rounded),
            label: 'Schedule',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded),
            label: 'Roll Call',
          ),
        ];
      case UserRole.director:
        final appealsCount = state.data.escalatedClaims.length;
        return [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Overview',
          ),
          const NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today_rounded),
            label: 'Schedule',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: appealsCount > 0,
              label: Text('$appealsCount'),
              child: const Icon(Icons.gavel_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: appealsCount > 0,
              label: Text('$appealsCount'),
              child: const Icon(Icons.gavel_rounded),
            ),
            label: 'Claims & Rules',
          ),
        ];
    }
  }

  List<Widget> _screens(UserRole role) {
    switch (role) {
      case UserRole.student:
        return const [
          StudentDashboardScreen(key: ValueKey('s-dash')),
          TimetableScreen(key: ValueKey('s-time')),
          StudentHistoryClaimsScreen(key: ValueKey('s-hist')),
        ];
      case UserRole.teacher:
        return const [
          TeacherDashboardScreen(key: ValueKey('t-dash')),
          TimetableScreen(key: ValueKey('t-time')),
          TeacherSessionScreen(key: ValueKey('t-sess')),
        ];
      case UserRole.director:
        return const [
          DirectorDashboardScreen(key: ValueKey('d-dash')),
          TimetableScreen(key: ValueKey('d-time')),
          DirectorClaimsScreen(key: ValueKey('d-claims')),
        ];
    }
  }
}
