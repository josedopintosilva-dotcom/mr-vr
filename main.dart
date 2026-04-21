import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/mr_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Forçar landscape ou portrait fullscreen
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const MRApp());
}

class MRApp extends StatelessWidget {
  const MRApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MR Mobile',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00FFC8),
          secondary: Color(0xFF4488FF),
        ),
      ),
      home: const MRScreen(),
    );
  }
}
