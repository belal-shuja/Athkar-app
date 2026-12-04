import 'package:flutter/material.dart';
import 'main.dart';
import 'reading_and_list.dart';

// ==========================================
// 1. الشاشة الرئيسية (HomeScreen)
// ==========================================
class HomeScreen extends StatelessWidget {
  final AzkariAppState appState;
  const HomeScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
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
                        builder: (_) => StatsScreen(appState: appState)),
                  );
                },
              ),
              IconButton(
                tooltip: appState.isDarkMode ? 'الوضع النهاري' : 'الوضع الليلي',
                icon: Icon(
                    appState.isDarkMode ? Icons.light_mode : Icons.dark_mode),
                onPressed: () => appState.toggleDarkMode(),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // بطاقة ملخص اليوم السريعة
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
                            'تسبيحات اليوم',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${appState.todayCount} ذكر',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                          ),
                        ],
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    StatsScreen(appState: appState)),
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

              // بطاقة أذكار الصباح
              _CategoryCard(
                title: 'أذكار الصباح',
                subtitle: '${appState.morningAzkar.length} ذكراً',
                icon: Icons.wb_sunny_rounded,
                color: Colors.orange.shade700,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ReadingScreen(
                        title: 'أذكار الصباح',
                        items: appState.morningAzkar,
                        appState: appState,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),

              // بطاقة أذكار المساء
              _CategoryCard(
                title: 'أذكار المساء',
                subtitle: '${appState.eveningAzkar.length} ذكراً',
                icon: Icons.nights_stay_rounded,
                color: Colors.indigo.shade600,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ReadingScreen(
                        title: 'أذكار المساء',
                        items: appState.eveningAzkar,
                        appState: appState,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),

              // بطاقة أدعيتي الخاصة
              _CategoryCard(
                title: 'أدعيتي الخاصة',
                subtitle: '${appState.customDuas.length} دعاءً',
                icon: Icons.favorite_rounded,
                color: Colors.teal.shade700,
                onTap: () {
                  if (appState.customDuas.isEmpty) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ManageCustomDuasScreen(appState: appState),
                      ),
                    );
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReadingScreen(
                          title: 'أدعيتي الخاصة',
                          items: appState.customDuas,
                          appState: appState,
                        ),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: 12),

              // بطاقة إدارة وترتيب الأذكار
              _CategoryCard(
                title: 'إدارة وترتيب الأذكار',
                subtitle: 'تقديم وتأخير الأذكار وإضافة أدعية جديدة',
                icon: Icons.reorder_rounded,
                color: Theme.of(context).colorScheme.primary,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ManageCustomDuasScreen(appState: appState),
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

  const _CategoryCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: color.withOpacity(0.15),
          child: Icon(icon, color: color, size: 28),
        ),
        title: Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
          appBar: AppBar(title: const Text('إحصائيات الأذكار')),
          body: GridView.count(
            crossAxisCount: 2,
            padding: const EdgeInsets.all(16),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            children: [
              _StatBox(
                  label: 'اليوم',
                  value: appState.todayCount,
                  icon: Icons.today),
              _StatBox(
                  label: 'آخر 7 أيام',
                  value: appState.weekCount,
                  icon: Icons.date_range),
              _StatBox(
                  label: 'هذا الشهر',
                  value: appState.monthCount,
                  icon: Icons.calendar_month),
              _StatBox(
                  label: 'هذا العام',
                  value: appState.yearCount,
                  icon: Icons.auto_graph),
            ],
          ),
        );
      },
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;

  const _StatBox(
      {required this.label, required this.value, required this.icon});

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
            Icon(icon, size: 32, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 10),
            Text(
              '$value',
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 3. شاشة إدارة وترتيب الأذكار (ManageCustomDuasScreen)
// ==========================================
class ManageCustomDuasScreen extends StatelessWidget {
  final AzkariAppState appState;
  const ManageCustomDuasScreen({super.key, required this.appState});

  void _showAddOrEditDialog(BuildContext context, {DhikrItem? existing}) {
    final textCtrl = TextEditingController(text: existing?.text ?? '');
    final repeatCtrl =
        TextEditingController(text: (existing?.repeat ?? 1).toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'إضافة دعاء جديد' : 'تعديل الدعاء'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: textCtrl,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'نص الدعاء أو الذكر',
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
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () {
              final text = textCtrl.text.trim();
              final rep = int.tryParse(repeatCtrl.text) ?? 1;
              if (text.isNotEmpty) {
                if (existing == null) {
                  appState.addCustomDua(text, rep > 0 ? rep : 1);
                } else {
                  appState.editCustomDua(existing.id, text, rep > 0 ? rep : 1);
                }
                Navigator.pop(ctx);
              }
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  Widget _buildReorderableTab({
    required BuildContext context,
    required List<DhikrItem> items,
    required Function(int, int) onReorder,
    required bool isCustom,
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
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
                if (isCustom) ...[
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: () =>
                        _showAddOrEditDialog(context, existing: item),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        color: Colors.red, size: 20),
                    onPressed: () => appState.deleteCustomDua(item.id),
                  ),
                ],
                ReorderableDragStartListener(
                  index: index,
                  child: const Padding(
                    padding: EdgeInsets.all(8.0),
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
          length: 3,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('إدارة وترتيب الأذكار'),
              bottom: const TabBar(
                tabs: [
                  Tab(text: 'أذكار الصباح'),
                  Tab(text: 'أذكار المساء'),
                  Tab(text: 'أدعيتي الخاصة'),
                ],
              ),
            ),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () => _showAddOrEditDialog(context),
              icon: const Icon(Icons.add),
              label: const Text('إضافة دعاء'),
            ),
            body: TabBarView(
              children: [
                _buildReorderableTab(
                  context: context,
                  items: appState.morningAzkar,
                  onReorder: appState.reorderMorningAzkar,
                  isCustom: false,
                ),
                _buildReorderableTab(
                  context: context,
                  items: appState.eveningAzkar,
                  onReorder: appState.reorderEveningAzkar,
                  isCustom: false,
                ),
                _buildReorderableTab(
                  context: context,
                  items: appState.customDuas,
                  onReorder: appState.reorderCustomDuas,
                  isCustom: true,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
