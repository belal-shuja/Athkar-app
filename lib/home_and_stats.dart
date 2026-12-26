import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main.dart';
import 'reading_and_list.dart';
import 'khatm_quran_screen.dart';
import 'update_service.dart';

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      UpdateService.checkForUpdates(context);
    });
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
            leading: IconButton(
              tooltip: 'إغلاق التطبيق',
              icon: const Icon(Icons.exit_to_app_rounded),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('إغلاق التطبيق'),
                    content: const Text('هل تريد إغلاق التطبيق بالفعل؟'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('إلغاء'),
                      ),
                      FilledButton(
                        onPressed: () => SystemNavigator.pop(),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.red.shade700,
                        ),
                        child: const Text('خروج'),
                      ),
                    ],
                  ),
                );
              },
            ),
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
            const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: color.withOpacity(0.15),
          child: Icon(icon, color: color, size: 28),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                title,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            if (isDoneToday) ...[
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_rounded,
                        size: 14, color: Colors.green.shade700),
                    const SizedBox(width: 3),
                    Text(
                      'تم اليوم',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 18),
        onTap: onTap,
      ),
    );
  }
}

// ==========================================
// 2. شاشة الإحصائيات (StatsScreen)
// ==========================================
class StatsScreen extends StatelessWidget {
  final AzkariAppState appState;
  const StatsScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('إحصائيات الإنجاز')),
          body: GridView.count(
            crossAxisCount: 2,
            padding: const EdgeInsets.all(16),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            children: [
              _StatBox(
                label: 'اليوم',
                percent: appState.todayPercent,
                count: appState.todayCount,
                icon: Icons.today,
              ),
              _StatBox(
                label: 'آخر 7 أيام',
                percent: appState.weekPercent,
                count: appState.weekCount,
                icon: Icons.date_range,
              ),
              _StatBox(
                label: 'هذا الشهر',
                percent: appState.monthPercent,
                count: appState.monthCount,
                icon: Icons.calendar_month,
              ),
              _StatBox(
                label: 'هذا العام',
                percent: appState.yearPercent,
                count: appState.yearCount,
                icon: Icons.auto_graph,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final int percent;
  final int count;
  final IconData icon;

  const _StatBox({
    required this.label,
    required this.percent,
    required this.count,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 30, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 8),
            Text(
              '$percent%',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
            ),
            const SizedBox(height: 4),
            Text(label,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(
              '($count تسبيحة)',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 3. شاشة إدارة وترتيب الأذكار الخاصة بكل مستخدم
// ==========================================
class ManageCustomDuasScreen extends StatelessWidget {
  final AzkariAppState appState;
  const ManageCustomDuasScreen({super.key, required this.appState});

  void _showAddOrEditDialog(
    BuildContext context, {
    required String initialCategory,
    DhikrItem? existing,
  }) {
    final textCtrl = TextEditingController(text: existing?.text ?? '');
    final repeatCtrl =
        TextEditingController(text: (existing?.repeat ?? 1).toString());
    String selectedCategory = initialCategory;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'إضافة ذكر جديد' : 'تعديل الذكر'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (existing == null) ...[
                  DropdownButtonFormField<String>(
                    value: selectedCategory,
                    decoration: const InputDecoration(
                      labelText: 'القائمة (أين يُضاف؟)',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: 'morning', child: Text('أذكار الصباح')),
                      DropdownMenuItem(
                          value: 'evening', child: Text('أذكار المساء')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedCategory = val);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: textCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'نص الذكر أو الدعاء',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: repeatCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'عدد التكرار',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء')),
            FilledButton(
              onPressed: () {
                final text = textCtrl.text.trim();
                final rep = int.tryParse(repeatCtrl.text) ?? 1;
                if (text.isNotEmpty) {
                  if (existing == null) {
                    appState.addDhikr(
                        selectedCategory, text, rep > 0 ? rep : 1);
                  } else {
                    appState.editDhikr(
                        selectedCategory, existing.id, text, rep > 0 ? rep : 1);
                  }
                  Navigator.pop(ctx);
                }
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReorderableTab({
    required BuildContext context,
    required String category,
    required List<DhikrItem> items,
    required Function(int, int) onReorder,
  }) {
    if (items.isEmpty) {
      return const Center(
        child: Text('لا توجد أذكار في هذه القائمة حالياً.',
            style: TextStyle(fontSize: 16)),
      );
    }

    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 85),
      itemCount: items.length,
      onReorder: onReorder,
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          key: ValueKey(item.id),
          margin: const EdgeInsets.symmetric(vertical: 5),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            leading: CircleAvatar(
              radius: 14,
              child: Text('${index + 1}', style: const TextStyle(fontSize: 12)),
            ),
            title: Text(
              item.text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, height: 1.5),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('التكرار: ${item.repeat}'),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'تعديل',
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: () => _showAddOrEditDialog(
                    context,
                    initialCategory: category,
                    existing: item,
                  ),
                ),
                IconButton(
                  tooltip: 'حذف',
                  icon: const Icon(Icons.delete_outline,
                      color: Colors.red, size: 20),
                  onPressed: () => appState.deleteDhikr(category, item.id),
                ),
                ReorderableDragStartListener(
                  index: index,
                  child: const Padding(
                    padding: EdgeInsets.all(6.0),
                    child: Icon(Icons.drag_handle, color: Colors.grey),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return DefaultTabController(
          length: 2,
          child: Builder(
            builder: (tabContext) => Scaffold(
              appBar: AppBar(
                title: const Text('إدارة وترتيب الأذكار'),
                bottom: const TabBar(
                  tabs: [
                    Tab(text: 'أذكار الصباح'),
                    Tab(text: 'أذكار المساء'),
                  ],
                ),
              ),
              floatingActionButton: FloatingActionButton.extended(
                onPressed: () {
                  final idx = DefaultTabController.of(tabContext).index;
                  final currentCat = idx == 0 ? 'morning' : 'evening';
                  _showAddOrEditDialog(context, initialCategory: currentCat);
                },
                icon: const Icon(Icons.add),
                label: const Text('إضافة ذكر'),
              ),
              body: TabBarView(
                children: [
                  _buildReorderableTab(
                    context: context,
                    category: 'morning',
                    items: appState.morningAzkar,
                    onReorder: appState.reorderMorningAzkar,
                  ),
                  _buildReorderableTab(
                    context: context,
                    category: 'evening',
                    items: appState.eveningAzkar,
                    onReorder: appState.reorderEveningAzkar,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
