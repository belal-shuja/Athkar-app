import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main.dart';
import 'home_and_stats.dart';

class ReadingScreen extends StatefulWidget {
  final String title;
  final String categoryKey;
  final List<DhikrItem> items;
  final AzkariAppState appState;

  const ReadingScreen({
    super.key,
    required this.title,
    required this.categoryKey,
    required this.items,
    required this.appState,
  });

  @override
  State<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends State<ReadingScreen> {
  late PageController _pageController;
  int _currentIndex = 0;
  bool _alreadyCompletedToday = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _checkSavedProgress();
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  String get _prefsPrefix => 'progress_${widget.categoryKey}';
  String get _completedDateKey => 'completed_${widget.categoryKey}_date';

  Future<void> _saveProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('${_prefsPrefix}_date', _todayKey());
    await prefs.setInt('${_prefsPrefix}_index', _currentIndex);
    final counts = widget.items.map((e) => e.currentCount).toList();
    await prefs.setString('${_prefsPrefix}_counts', json.encode(counts));
  }

  Future<void> _clearProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('${_prefsPrefix}_date');
    await prefs.remove('${_prefsPrefix}_index');
    await prefs.remove('${_prefsPrefix}_counts');
  }

  Future<void> _markCompletedToday() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_completedDateKey, _todayKey());
    _alreadyCompletedToday = true;
  }

  Future<void> _checkSavedProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayKey();

    // التحقق مما إذا كان المستخدم قد أنهى هذه الفئة بالفعل اليوم
    final completedDate = prefs.getString(_completedDateKey);
    if (completedDate == today) {
      _alreadyCompletedToday = true;
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => AlertDialog(
              title: Text('تم إتمام ${widget.title}'),
              content: Text(
                'لقد انتهيت من ${widget.title} اليوم. هل تريد فتحها مرة أخرى؟\n(لن تُحتسب مرة أخرى في السجل)',
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.of(context).pop();
                  },
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _resetAll(saveClear: true);
                  },
                  child: const Text('فتح مرة أخرى'),
                ),
              ],
            ),
          );
        });
      }
      return;
    }

    final savedDate = prefs.getString('${_prefsPrefix}_date');
    final savedIndex = prefs.getInt('${_prefsPrefix}_index') ?? 0;
    final savedCountsStr = prefs.getString('${_prefsPrefix}_counts');

    // إذا كان يوماً جديداً أو لا يوجد حفظ سابق -> بداية جديدة تلقائياً
    if (savedDate != today || savedCountsStr == null) {
      await _clearProgress();
      if (mounted) _resetAll(saveClear: false);
      return;
    }

    final List<dynamic> decodedCounts = json.decode(savedCountsStr);
    final hasAnyProgress =
        savedIndex > 0 || decodedCounts.any((c) => (c as num) > 0);

    if (!hasAnyProgress || !mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: Text('استكمال ${widget.title}'),
          content: const Text(
            'لقد بدأت بهذه الأذكار اليوم ولم تُنهها بعد. هل تريد الاستكمال من حيث توقفت أم البدء من جديد؟',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _resetAll();
              },
              child: const Text('بداية جديدة'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() {
                  for (int i = 0; i < widget.items.length; i++) {
                    if (i < decodedCounts.length) {
                      widget.items[i].currentCount =
                          (decodedCounts[i] as num).toInt();
                    }
                  }
                  _currentIndex = savedIndex.clamp(0, widget.items.length - 1);
                });
                if (_pageController.hasClients) {
                  _pageController.jumpToPage(_currentIndex);
                }
              },
              child: const Text('استكمال'),
            ),
          ],
        ),
      );
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _incrementDhikr(DhikrItem item) {
    if (item.currentCount < item.repeat) {
      HapticFeedback.lightImpact();
      setState(() {
        item.currentCount++;
      });
      // لا يُحتسب في السجل مرة أخرى إذا كانت الفئة قد أُتمّت بالفعل اليوم
      if (!_alreadyCompletedToday) {
        widget.appState.recordTasbeeh(1);
      }
      _saveProgress();

      if (item.currentCount == item.repeat) {
        if (_currentIndex < widget.items.length - 1) {
          Future.delayed(const Duration(milliseconds: 350), () {
            if (mounted) {
              _pageController.nextPage(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            }
          });
        } else {
          Future.delayed(const Duration(milliseconds: 450), () async {
            await _markCompletedToday();
            await _clearProgress();
            if (mounted) {
              _resetAll(saveClear: false);
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (_) => CompletionScreen(
                    categoryTitle: widget.title,
                    appState: widget.appState,
                  ),
                ),
              );
            }
          });
        }
      }
    }
  }

  void _resetCurrent(DhikrItem item) {
    setState(() {
      item.currentCount = 0;
    });
    _saveProgress();
  }

  void _resetAll({bool saveClear = true}) {
    setState(() {
      for (var item in widget.items) {
        item.currentCount = 0;
      }
      _currentIndex = 0;
    });
    if (saveClear) _clearProgress();
    if (_pageController.hasClients) {
      _pageController.jumpToPage(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: const Center(
          child: Text('لا توجد أذكار في هذه القائمة حالياً.',
              style: TextStyle(fontSize: 18)),
        ),
      );
    }

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(widget.title),
            actions: [
              IconButton(
                tooltip: 'تصغير الخط',
                icon: const Icon(Icons.text_decrease),
                onPressed: () => widget.appState
                    .updateFontSize(widget.appState.fontSize - 2),
              ),
              IconButton(
                tooltip: 'تكبير الخط',
                icon: const Icon(Icons.text_increase),
                onPressed: () => widget.appState
                    .updateFontSize(widget.appState.fontSize + 2),
              ),
              IconButton(
                tooltip: 'تصفير الكل',
                icon: const Icon(Icons.refresh),
                onPressed: () => _resetAll(),
              ),
            ],
          ),
          body: Column(
            children: [
              LinearProgressIndicator(
                value: (_currentIndex + 1) / widget.items.length,
                minHeight: 5,
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'الذكر ${_currentIndex + 1} من ${widget.items.length}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'نسخ الذكر',
                          icon: const Icon(Icons.copy_rounded, size: 20),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(
                                text: widget.items[_currentIndex].text));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('تم نسخ الذكر'),
                                  duration: Duration(seconds: 1)),
                            );
                          },
                        ),
                        IconButton(
                          tooltip: 'مشاركة الذكر',
                          icon: const Icon(Icons.share_rounded, size: 20),
                          onPressed: () {
                            Share.share(widget.items[_currentIndex].text);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: widget.items.length,
                  onPageChanged: (idx) {
                    setState(() => _currentIndex = idx);
                    _saveProgress();
                  },
                  itemBuilder: (context, index) {
                    final item = widget.items[index];
                    final isDone = item.currentCount >= item.repeat;
                    final progress = item.repeat > 0
                        ? (item.currentCount / item.repeat).clamp(0.0, 1.0)
                        : 0.0;
                    final isDark =
                        Theme.of(context).brightness == Brightness.dark;
                    final baseCardColor = Theme.of(context).cardColor;
                    final doneCardColor = isDark
                        ? Colors.green.shade900.withOpacity(0.55)
                        : Colors.green.shade200;
                    final cardBgColor = item.currentCount == 0
                        ? baseCardColor
                        : Color.lerp(
                            isDark
                                ? Colors.green.shade900.withOpacity(0.18)
                                : Colors.green.shade50,
                            doneCardColor,
                            progress,
                          );

                    return GestureDetector(
                      onTap: () => _incrementDhikr(item),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        child: Card(
                          color: cardBgColor,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color: isDone
                                  ? Colors.green.withOpacity(0.6)
                                  : Theme.of(context)
                                      .dividerColor
                                      .withOpacity(0.2),
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            children: [
                              Expanded(
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.all(22),
                                  child: Center(
                                    child: Text(
                                      item.text,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: widget.appState.fontSize,
                                        height: 1.8,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const Divider(height: 1),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 14),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    IconButton(
                                      tooltip: 'إعادة عداد هذا الذكر',
                                      icon:
                                          const Icon(Icons.restart_alt_rounded),
                                      onPressed: () => _resetCurrent(item),
                                    ),
                                    FilledButton.icon(
                                      onPressed: () => _incrementDhikr(item),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: isDone
                                            ? Colors.green.shade700
                                            : null,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 28, vertical: 12),
                                      ),
                                      icon: Icon(isDone
                                          ? Icons.check_circle
                                          : Icons.touch_app),
                                      label: Text(
                                        '${item.currentCount} /${item.repeat}',
                                        style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    const SizedBox(width: 40),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class CompletionScreen extends StatelessWidget {
  final String categoryTitle;
  final AzkariAppState appState;

  const CompletionScreen({
    super.key,
    required this.categoryTitle,
    required this.appState,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(
                  color: primaryColor.withOpacity(0.25),
                  width: 1.5,
                ),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: primaryColor.withOpacity(0.12),
                      child: Icon(
                        Icons.check_circle_rounded,
                        size: 52,
                        color: primaryColor,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'تم بحمد الله إتمام $categoryTitle',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'تقبل الله منكم صالح الأعمال\nولا تنسونا من دعائكم',
                      textAlign: TextAlign.center,
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                height: 1.7,
                              ),
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        icon: const Icon(Icons.home_rounded),
                        label: const Text(
                          'العودة للرئيسية',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        onPressed: () {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => StatsScreen(appState: appState),
                            ),
                          );
                        },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        icon: const Icon(Icons.bar_chart_rounded),
                        label: const Text(
                          'السجل والإحصائيات',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => SystemNavigator.pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade700,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        icon: const Icon(Icons.exit_to_app_rounded),
                        label: const Text(
                          'إغلاق التطبيق',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
