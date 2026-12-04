import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_and_stats.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AzkariApp());
}

class DhikrItem {
  final String id;
  String text;
  int repeat;
  int currentCount;

  DhikrItem({
    required this.id,
    required this.text,
    required this.repeat,
    this.currentCount = 0,
  });

  factory DhikrItem.fromJson(Map<String, dynamic> json) {
    return DhikrItem(
      id: json['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      text: json['text']?.toString() ?? '',
      repeat: int.tryParse(json['repeat']?.toString() ?? '1') ?? 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'repeat': repeat,
      };
}

class AzkariAppState extends ChangeNotifier {
  List<DhikrItem> morningAzkar = [];
  List<DhikrItem> eveningAzkar = [];
  List<DhikrItem> customDuas = [];

  bool isDarkMode = false;
  double fontSize = 22.0;
  Map<String, int> dailyStats = {}; // YYYY-MM-DD -> count

  AzkariAppState() {
    _initAll();
  }

  Future<void> _initAll() async {
    await _loadSettingsAndStats();
    await loadAzkar();
    await _loadCustomDuas();
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadSettingsAndStats() async {
    final prefs = await SharedPreferences.getInstance();
    isDarkMode = prefs.getBool('is_dark_mode') ?? false;
    fontSize = prefs.getDouble('font_size') ?? 22.0;

    final statsStr = prefs.getString('daily_stats');
    if (statsStr != null) {
      final decoded = json.decode(statsStr) as Map<String, dynamic>;
      dailyStats = decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
    }
    notifyListeners();
  }

  Future<void> toggleDarkMode() async {
    isDarkMode = !isDarkMode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_dark_mode', isDarkMode);
  }

  Future<void> updateFontSize(double newSize) async {
    fontSize = newSize.clamp(16.0, 36.0);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('font_size', fontSize);
  }

  Future<void> recordTasbeeh([int amount = 1]) async {
    final key = _todayKey();
    dailyStats[key] = (dailyStats[key] ?? 0) + amount;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('daily_stats', json.encode(dailyStats));
  }

  int get todayCount => dailyStats[_todayKey()] ?? 0;

  int get weekCount {
    final now = DateTime.now();
    int sum = 0;
    for (int i = 0; i < 7; i++) {
      final d = now.subtract(Duration(days: i));
      final k =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      sum += dailyStats[k] ?? 0;
    }
    return sum;
  }

  int get monthCount {
    final now = DateTime.now();
    final prefix = '${now.year}-${now.month.toString().padLeft(2, '0')}-';
    int sum = 0;
    dailyStats.forEach((k, v) {
      if (k.startsWith(prefix)) sum += v;
    });
    return sum;
  }

  int get yearCount {
    final prefix = '${DateTime.now().year}-';
    int sum = 0;
    dailyStats.forEach((k, v) {
      if (k.startsWith(prefix)) sum += v;
    });
    return sum;
  }

  // --- تحميل الأذكار وتطبيق الترتيب المحفوظ ---
  Future<void> loadAzkar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = await rootBundle.loadString('assets/adhkar.json');
      final Map<String, dynamic> data = json.decode(jsonStr);

      final loadedMorning = (data['morning'] as List? ?? [])
          .map((e) => DhikrItem.fromJson(e))
          .toList();
      final loadedEvening = (data['evening'] as List? ?? [])
          .map((e) => DhikrItem.fromJson(e))
          .toList();

      final mOrder = prefs.getStringList('morning_order');
      if (mOrder != null && mOrder.isNotEmpty) {
        loadedMorning.sort((a, b) {
          final idxA = mOrder.indexOf(a.id);
          final idxB = mOrder.indexOf(b.id);
          return (idxA == -1 ? 999 : idxA).compareTo(idxB == -1 ? 999 : idxB);
        });
      }

      final eOrder = prefs.getStringList('evening_order');
      if (eOrder != null && eOrder.isNotEmpty) {
        loadedEvening.sort((a, b) {
          final idxA = eOrder.indexOf(a.id);
          final idxB = eOrder.indexOf(b.id);
          return (idxA == -1 ? 999 : idxA).compareTo(idxB == -1 ? 999 : idxB);
        });
      }

      morningAzkar = loadedMorning;
      eveningAzkar = loadedEvening;
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading azkar: $e');
    }
  }

  // --- إدارة الأدعية الخاصة ---
  Future<void> _loadCustomDuas() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('custom_duas');
    if (raw != null) {
      final list = json.decode(raw) as List;
      customDuas = list.map((e) => DhikrItem.fromJson(e)).toList();
      notifyListeners();
    }
  }

  Future<void> _saveCustomDuas() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'custom_duas',
      json.encode(customDuas.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> addCustomDua(String text, int repeat) async {
    customDuas.add(
      DhikrItem(
        id: 'c_${DateTime.now().millisecondsSinceEpoch}',
        text: text,
        repeat: repeat,
      ),
    );
    notifyListeners();
    await _saveCustomDuas();
  }

  Future<void> editCustomDua(String id, String newText, int newRepeat) async {
    final idx = customDuas.indexWhere((e) => e.id == id);
    if (idx != -1) {
      customDuas[idx].text = newText;
      customDuas[idx].repeat = newRepeat;
      notifyListeners();
      await _saveCustomDuas();
    }
  }

  Future<void> deleteCustomDua(String id) async {
    customDuas.removeWhere((e) => e.id == id);
    notifyListeners();
    await _saveCustomDuas();
  }

  // --- دوال إعادة الترتيب وحفظها لجميع القوائم ---
  Future<void> reorderMorningAzkar(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex -= 1;
    final item = morningAzkar.removeAt(oldIndex);
    morningAzkar.insert(newIndex, item);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        'morning_order', morningAzkar.map((e) => e.id).toList());
  }

  Future<void> reorderEveningAzkar(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex -= 1;
    final item = eveningAzkar.removeAt(oldIndex);
    eveningAzkar.insert(newIndex, item);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        'evening_order', eveningAzkar.map((e) => e.id).toList());
  }

  Future<void> reorderCustomDuas(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex -= 1;
    final item = customDuas.removeAt(oldIndex);
    customDuas.insert(newIndex, item);
    notifyListeners();
    await _saveCustomDuas();
  }
}

class AzkariApp extends StatefulWidget {
  const AzkariApp({super.key});

  @override
  State<AzkariApp> createState() => _AzkariAppState();
}

class _AzkariAppState extends State<AzkariApp> {
  final AzkariAppState appState = AzkariAppState();
  static const Color primaryGreen = Color(0xFF1B5E20);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return MaterialApp(
          title: 'أذكاري',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          themeMode: appState.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: primaryGreen,
              primary: primaryGreen,
              surface: const Color(0xFFF6F9F7),
            ),
            scaffoldBackgroundColor: const Color(0xFFF6F9F7),
            cardColor: const Color(0xFFE9F0EC),
          ),
          darkTheme: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.fromSeed(
              seedColor: primaryGreen,
              brightness: Brightness.dark,
            ),
          ),
          home: HomeScreen(appState: appState),
        );
      },
    );
  }
}
