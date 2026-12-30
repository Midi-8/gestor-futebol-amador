import 'package:flutter/material.dart';
import 'data/club_squads_data.dart';
import 'data/portugal_afs_data.dart';
import 'screens/title_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait([
    PortugalAfsData.ensureLoaded(),
    ClubSquadsData.ensureLoaded(),
  ]);
  runApp(const DistritalFcApp());
}

class DistritalFcApp extends StatelessWidget {
  const DistritalFcApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Raça Distrital',
      theme: AppTheme.light(),
      home: const TitleScreen(),
    );
  }
}
