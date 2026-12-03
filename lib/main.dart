import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final authService = AuthService();
  final loggedIn = await authService.hasSession();

  runApp(
    AccesoPvApp(
      authService: authService,
      initialLoggedIn: loggedIn,
    ),
  );
}

class AccesoPvApp extends StatelessWidget {
  const AccesoPvApp({
    super.key,
    required this.authService,
    required this.initialLoggedIn,
  });

  final AuthService authService;
  final bool initialLoggedIn;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Acceso PV',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: initialLoggedIn
          ? HomeScreen(authService: authService)
          : LoginScreen(authService: authService),
    );
  }
}