import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/app_theme.dart';
import 'services/supabase_service.dart';
import 'providers/quran_provider.dart';
import 'providers/selection_provider.dart';
import 'providers/notes_provider.dart';
import 'providers/chat_provider.dart';
import 'screens/main_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  await SupabaseService.initialize();

  // Note: Authentication is optional for reading Quran
  // Enable anonymous sign-in in Supabase dashboard for notes feature

  runApp(const TadabburApp());
}

class TadabburApp extends StatelessWidget {
  const TadabburApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => QuranProvider()),
        ChangeNotifierProvider(create: (_) => SelectionProvider()),
        ChangeNotifierProvider(create: (_) => NotesProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
      ],
      child: MaterialApp(
        title: 'Tadabbur',
        debugShowCheckedModeBanner: false,
        theme: TadabburTheme.lightTheme(),
        darkTheme: TadabburTheme.darkTheme(),
        themeMode: ThemeMode.system,
        home: const MainShell(),
      ),
    );
  }
}
