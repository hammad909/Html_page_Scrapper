import 'package:data_browser/models/authentication.dart';
import 'package:data_browser/services/history_provider.dart';
import 'package:data_browser/services/extraction_provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'theme/theme_provider.dart';
import 'my_app.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive
  await Hive.initFlutter();

  // Initialize HistoryProvider
  final historyProvider = HistoryProvider();
  await historyProvider.init();

  // Initialize ExtractionProvider and its saved files
  final extractionProvider = ExtractionProvider();
  await extractionProvider.initSavedFiles();

  //initialize Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: historyProvider),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider.value(value: extractionProvider),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: const MyApp(),
    ),
  );
}
