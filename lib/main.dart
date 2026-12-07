import 'package:atendease_app/providers/attendance_provider.dart';
import 'package:atendease_app/providers/leave_provider.dart';
import 'package:atendease_app/providers/user_provider.dart';
import 'package:atendease_app/screens/dashboard_page.dart';
import 'package:atendease_app/screens/login_page.dart';
import 'package:atendease_app/Core/app_color.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AttendEaseApp());
}

class AttendEaseApp extends StatelessWidget {
  const AttendEaseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => AttendanceProvider()),
        ChangeNotifierProvider(create: (_) => LeaveProvider()),
      ],
      child: MaterialApp(
        title: 'AttendEase',
        theme: AppTheme.theme,
        debugShowCheckedModeBanner: false,

        // --- THE FIX: Wrap in a Builder so we can talk to the Providers! ---
        home: Builder(
          builder: (innerContext) {
            return FutureBuilder<bool>(
              
              // 1. Force the app to do all the heavy lifting BEFORE drawing the screen
              future: () async {
                final prefs = await SharedPreferences.getInstance();
                final isLoggedIn = prefs.getBool('is_logged_in') ?? false;

                if (isLoggedIn) {
                  // ignore: use_build_context_synchronously
                  final userProvider = Provider.of<UserProvider>(innerContext, listen: false);
                  
                  // AWAIT the cache: The app will not proceed until this is done!
                  await userProvider.loadCachedUser(); 
                  
                  // Fetch fresh API data quietly in the background
                  userProvider.fetchProfile(); 
                }
                return isLoggedIn;
              }(),
              
              builder: (context, snapshot) {
                // 2. Show spinner while we read memory
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(body: Center(child: CircularProgressIndicator()));
                }

                // 3. Memory is fully loaded, safe to draw screens now!
                final isLoggedIn = snapshot.data ?? false;
                if (isLoggedIn) {
                  return const DashboardScreen();
                } else {
                  return const LoginScreen();
                }
              },
            );
          }
        ),
      ),
    );
  }
}