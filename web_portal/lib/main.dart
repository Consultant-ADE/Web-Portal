import 'package:flutter/material.dart';
import 'core/auth/auth_service.dart';
import 'features/login/login_page.dart';
import 'features/portal/portal_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi AuthService dan load token tersimpan
  final authService = AuthService();
  await authService.init();

  runApp(MyApp(authService: authService));
}

class MyApp extends StatelessWidget {
  final AuthService authService;

  const MyApp({super.key, required this.authService});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: authService,
      builder: (context, _) {
        return MaterialApp(
          title: 'Web Portal',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorSchemeSeed: Colors.indigo,
            useMaterial3: true,
          ),
          // Routing otomatis berdasarkan status login
          home: authService.isLoggedIn
              ? PortalPage(auth: authService)
              : LoginPage(auth: authService),
        );
      },
    );
  }
}