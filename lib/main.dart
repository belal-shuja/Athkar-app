import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'home_and_stats.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // إخفاء شريط التنقل السفلي للنظام أثناء استخدام التطبيق
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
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
  // رابط ملف الأذكار المباشر من مستودعك على GitHub للتحديث التلقائي أونلاين
  static const String _remoteJsonUrl =
      'https://raw.githubusercontent.com/belal-shuja/Athkar-app/main/assets/adhkar.json';

  List<DhikrItem> morningAzkar = [];
  List<DhikrItem> eveningAzkar = [];

  bool isDarkMode = false;
  double fontSize = 22.0;
  Map<String, int> dailyStats = {}; // YYYY-MM-DD -> count

  AzkariAppState() {
    _initAll();
  }

  Future<void> _initAll() async {
    await _loadSettingsAndStats();
    await loadAzkar();
    // محاولة جلب التحديثات أونلاين في الخلفية دون تأخير فتح التطبيق
    syncOnlineAzkar();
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

  // --- حساب الهدف اليومي ونسب الإنجاز المئوية ---
  int get dailyTarget {
    int total = 0;
    for (final item in morningAzkar) {
      total += item.repeat;
    }
    for (final item in eveningAzkar) {
      total += item.repeat;
    }
    return total > 0 ? total : 100;
  }

  int _calcPercent(int count, int days) {
    final target = dailyTarget * days;
    if (target <= 0) return 0;
    return ((count / target) * 100).round().clamp(0, 100);
  }

  int get todayPercent => _calcPercent(todayCount, 1);
  int get weekPercent => _calcPercent(weekCount, 7);
  int get monthPercent {
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    return _calcPercent(monthCount, daysInMonth);
  }

  int get yearPercent => _calcPercent(yearCount, 365);

  // --- تحميل الأذكار المحلية ---
  Future<void> loadAzkar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedMorning = prefs.getString('saved_morning_azkar');
      final savedEvening = prefs.getString('saved_evening_azkar');

      if (savedMorning != null && savedEvening != null) {
        morningAzkar = (json.decode(savedMorning) as List)
            .map((e) => DhikrItem.fromJson(e))
            .toList();
        eveningAzkar = (json.decode(savedEvening) as List)
            .map((e) => DhikrItem.fromJson(e))
            .toList();
      } else {
        final jsonStr = await rootBundle.loadString('assets/adhkar.json');
        final Map<String, dynamic> data = json.decode(jsonStr);

        morningAzkar = (data['morning'] as List? ?? [])
            .map((e) => DhikrItem.fromJson(e))
            .toList();
        eveningAzkar = (data['evening'] as List? ?? [])
            .map((e) => DhikrItem.fromJson(e))
            .toList();
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading azkar: $e');
    }
  }

  // --- المزامنة أونلاين من GitHub عند توفر الإنترنت ---
  Future<bool> syncOnlineAzkar({bool forceOverwrite = false}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final hasLocalEdits = prefs.getBool('has_local_edits') ?? false;
      // إذا كان المستخدم عدّل أذكاره محلياً، لا نستبدلها إلا إذا طلب التحديث يدوياً
      if (hasLocalEdits && !forceOverwrite) return false;

      final response = await http
          .get(Uri.parse(_remoteJsonUrl))
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final decodedBody = utf8.decode(response.bodyBytes);
        final Map<String, dynamic> data = json.decode(decodedBody);

        final remoteMorning = (data['morning'] as List? ?? [])
            .map((e) => DhikrItem.fromJson(e))
            .toList();
        final remoteEvening = (data['evening'] as List? ?? [])
            .map((e) => DhikrItem.fromJson(e))
            .toList();

        if (remoteMorning.isNotEmpty && remoteEvening.isNotEmpty) {
          morningAzkar = remoteMorning;
          eveningAzkar = remoteEvening;
          await _saveMorningAzkar(markEdited: false);
          await _saveEveningAzkar(markEdited: false);
          if (forceOverwrite) {
            await prefs.setBool('has_local_edits', false);
          }
          notifyListeners();
          return true;
        }
      }
    } catch (e) {
      debugPrint('Online sync skipped: $e');
    }
    return false;
  }

  Future<void> _saveMorningAzkar({bool markEdited = true}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'saved_morning_azkar',
      json.encode(morningAzkar.map((e) => e.toJson()).toList()),
    );
    if (markEdited) await prefs.setBool('has_local_edits', true);
  }

  Future<void> _saveEveningAzkar({bool markEdited = true}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'saved_evening_azkar',
      json.encode(eveningAzkar.map((e) => e.toJson()).toList()),
    );
    if (markEdited) await prefs.setBool('has_local_edits', true);
  }

  // --- دوال الإضافة والتعديل والحذف لأذكار الصباح والمساء فقط ---
  Future<void> addDhikr(String category, String text, int repeat) async {
    final item = DhikrItem(
      id: '${category}_${DateTime.now().millisecondsSinceEpoch}',
      text: text,
      repeat: repeat,
    );
    if (category == 'morning') {
      morningAzkar.add(item);
      notifyListeners();
      await _saveMorningAzkar();
    } else {
      eveningAzkar.add(item);
      notifyListeners();
      await _saveEveningAzkar();
    }
  }

  Future<void> editDhikr(
      String category, String id, String newText, int newRepeat) async {
    final list = category == 'morning' ? morningAzkar : eveningAzkar;
    final idx = list.indexWhere((e) => e.id == id);
    if (idx != -1) {
      list[idx].text = newText;
      list[idx].repeat = newRepeat;
      notifyListeners();
      if (category == 'morning') {
        await _saveMorningAzkar();
      } else {
        await _saveEveningAzkar();
      }
    }
  }

  Future<void> deleteDhikr(String category, String id) async {
    if (category == 'morning') {
      morningAzkar.removeWhere((e) => e.id == id);
      notifyListeners();
      await _saveMorningAzkar();
    } else {
      eveningAzkar.removeWhere((e) => e.id == id);
      notifyListeners();
      await _saveEveningAzkar();
    }
  }

  // تصدير أذكار الصباح والمساء كـ JSON لنسخه إلى assets/adhkar.json
  String exportAllToJson() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert({
      'morning': morningAzkar.map((e) => e.toJson()).toList(),
      'evening': eveningAzkar.map((e) => e.toJson()).toList(),
    });
  }

  // --- دوال إعادة الترتيب ---
  Future<void> reorderMorningAzkar(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex -= 1;
    final item = morningAzkar.removeAt(oldIndex);
    morningAzkar.insert(newIndex, item);
    notifyListeners();
    await _saveMorningAzkar();
  }

  Future<void> reorderEveningAzkar(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex -= 1;
    final item = eveningAzkar.removeAt(oldIndex);
    eveningAzkar.insert(newIndex, item);
    notifyListeners();
    await _saveEveningAzkar();
  }
}

class AzkariApp extends StatefulWidget {
  const AzkariApp({super.key});

  @override
  State<AzkariApp> createState() => _AzkariAppState();
}

class _AzkariAppState extends State<AzkariApp> with WidgetsBindingObserver {
  final AzkariAppState appState = AzkariAppState();
  static const Color primaryGreen = Color(0xFF1B5E20);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return MaterialApp(
          title: 'Athkar',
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
