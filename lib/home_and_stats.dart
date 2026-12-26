import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main.dart';
import 'reading_and_list.dart';
import 'khatm_quran_screen.dart';

// ==========================================
// 1. الشاشة الرئيسية (HomeScreen)
// ==========================================
class HomeScreen extends StatefulWidget {
  final AzkariAppState appState;
  const HomeScreen({super.key, required this.appState});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _morningDoneToday = false;
  bool _eveningDoneToday = false;

  @override
  void initState() {
    super.initState();
    _loadCompletionStatus();
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadCompletionStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayKey();
    final morningDate = prefs.getString('completed_morning_date');
    final eveningDate = prefs.getString('completed_evening_date');

    if (mounted) {
      setState(() {
        _morningDoneToday = morningDate == today;
        _eveningDoneToday = eveningDate == today;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('أذكاري',
                style: TextStyle(fontWeight: FontWeight.bold)),
            centerTitle: true,
            actions: [
              IconButton(
                tooltip: 'الإحصائيات',
                icon: const Icon(Icons.bar_chart_rounded),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => StatsScreen(appState: widget.appState)),
                  );
                },
              ),
              IconButton(
                tooltip: widget.appState.isDarkMode
                    ? 'الوضع النهاري'
                    : 'الوضع الليلي',
                icon: Icon(widget.appState.isDarkMode
                    ? Icons.light_mode
                    : Icons.dark_mode),
                onPressed: () => widget.appState.toggleDarkMode(),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'إنجاز اليوم',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '${widget.appState.todayPercent}%',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                    ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '(${widget.appState.todayCount} /${widget.appState.dailyTarget})',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ],
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    StatsScreen(appState: widget.appState)),
                          );
                        },
                        icon: const Icon(Icons.insights),
                        label: const Text('السجل'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              _CategoryCard(
                title: 'أذكار الصباح',
                subtitle: '${widget.appState.morningAzkar.length} ذكراً',
                icon: Icons.wb_sunny_rounded,
                color: Colors.orange.shade700,
                isDoneToday: _morningDoneToday,
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ReadingScreen(
                        title: 'أذكار الصباح',
                        categoryKey: 'morning',
                        items: widget.appState.morningAzkar,
                        appState: widget.appState,
                      ),
                    ),
                  );
                  _loadCompletionStatus();
                },
              ),
              const SizedBox(height: 12),

              _CategoryCard(
                title: 'أذكار المساء',
                subtitle: '${widget.appState.eveningAzkar.length} ذكراً',
                icon: Icons.nights_stay_rounded,
                color: Colors.indigo.shade600,
                isDoneToday: _eveningDoneToday,
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ReadingScreen(
                        title: 'أذكار المساء',
                        categoryKey: 'evening',
                        items: widget.appState.eveningAzkar,
                        appState: widget.appState,
                      ),
                    ),
                  );
                  _loadCompletionStatus();
                },
              ),
              const SizedBox(height: 12),

              _CategoryCard(
                title: 'دعاء ختم القرآن',
                subtitle: 'النص الكامل مع إمكانية تكبير الخط والمشاركة',
                icon: Icons.menu_book_rounded,
                color: Colors.teal.shade700,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          KhatmQuranScreen(appState: widget.appState),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),

              _CategoryCard(
                title: 'إدارة وترتيب الأذكار',
                subtitle: 'تعديل وترتيب وإضافة أذكار الصباح والمساء',
                icon: Icons.reorder_rounded,
                color: Theme.of(context).colorScheme.primary,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ManageCustomDuasScreen(appState: widget.appState),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool isDoneToday;

  const _CategoryCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    this.isDoneToday = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isDoneToday
            ? BorderSide(color: Colors.green.withOpacity(0.6), width: 1.5)
            : BorderSide.none,
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
