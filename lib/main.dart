import 'package:flutter/material.dart';
import 'services/app_state.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState();
  await appState.syncWithDatabase();
  runApp(MyApp(appState: appState));
}

class MyApp extends StatefulWidget {
  final AppState? appState;
  const MyApp({super.key, this.appState});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AppState _appState;
  late final bool _ownsState;

  @override
  void initState() {
    super.initState();
    _ownsState = widget.appState == null;
    _appState = widget.appState ?? AppState(syncToApi: false);
  }

  @override
  void dispose() {
    if (_ownsState) _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppStateScope(
      state: _appState,
      child: MaterialApp(
        title: 'AssiduFlow',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: ListenableBuilder(
          listenable: _appState,
          builder: (context, _) {
            if (_appState.currentUser == null) {
              return const LoginScreen();
            }
            return const MainShell();
          },
        ),
      ),
    );
  }
}
