import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final authService = AuthService();
  final loggedIn = await authService.hasSession();
  runApp(AccesoPVApp(loggedIn: loggedIn, authService: authService));
}

class AccesoPVApp extends StatelessWidget {
  const AccesoPVApp({
    super.key,
    required this.loggedIn,
    required this.authService,
  });

  final bool loggedIn;
  final AuthService authService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Acceso PV',
      home: loggedIn
          ? HomeScreen(authService: authService)
          : LoginScreen(authService: authService),
    );
  }
}