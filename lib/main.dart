import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'data/app_database.dart';
import 'services/reminder_service.dart';
import 'screens/app_shell.dart';

const seedGreen = Color(0xFF789477);
const cream = Color(0xFFF7F5EF);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDatabase.instance.database;
  await ReminderService.initialize();
  runApp(const PlanerApp());
}

class PlanerApp extends StatelessWidget {
  const PlanerApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'پلنر', debugShowCheckedModeBanner: false,
    locale: const Locale('fa'), supportedLocales: const [Locale('fa'), Locale('en')],
    localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
    theme: ThemeData(useMaterial3: true, scaffoldBackgroundColor: cream, colorScheme: ColorScheme.fromSeed(seedColor: seedGreen, surface: cream), fontFamily: 'Roboto', appBarTheme: const AppBarTheme(backgroundColor: cream, centerTitle: true), cardTheme: CardThemeData(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))), inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: const Color(0xFFF8F8F4), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
    home: const AppShell(),
  );
}

String faDigits(String input) => input.replaceAll('0','۰').replaceAll('1','۱').replaceAll('2','۲').replaceAll('3','۳').replaceAll('4','۴').replaceAll('5','۵').replaceAll('6','۶').replaceAll('7','۷').replaceAll('8','۸').replaceAll('9','۹');
String jalaliDate(DateTime date) { final j = Jalali.fromDateTime(date); return '${faDigits(j.day.toString())} ${j.formatter.mN} ${faDigits(j.year.toString())}'; }
String isoDay(DateTime d) => '${d.year.toString().padLeft(4,'0')}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
