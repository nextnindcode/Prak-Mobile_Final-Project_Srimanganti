import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'screens/splash_screen.dart';
import 'services/notification_service.dart';
import 'services/polygon_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: ".env");

  await initializeDateFormatting('id_ID', null);

  await Supabase.initialize(
    url: 'https://ekyzvgrqmcthugakpvgy.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImVreXp2Z3JxbWN0aHVnYWtwdmd5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTI1ODU5OTUsImV4cCI6MjEwODE2MTk5NX0.690AByEVWj4eXN0SW3Rt_96qbz9nLa5l4vRa831EVv0',
  );
  final polygonService = PolygonService();

  try {
    final hasil = await polygonService.cekBatasWallet();
    debugPrint('HASIL CEK WALLET: $hasil');
  } catch (e) {
    debugPrint('GAGAL CEK WALLET: $e');
  }
  await NotificationService.init();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Srimanganti App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF7F5F0),
        primaryColor: const Color(0xFF1A3C2F),
        fontFamily: 'serif',
      ),
      home: const SplashScreen(),
    );
  }
}
