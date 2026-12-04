import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'main.dart';

class ReadingScreen extends StatefulWidget {
  final String title;
  final List<DhikrItem> items;
  final AzkariAppState appState;

  const ReadingScreen({
    super.key,
    required this.title,
    required this.items,
    required this.appState,
  });

  @override
  State<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends State<ReadingScreen> {
  late PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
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
      widget.appState.recordTasbeeh(1);

      if (item.currentCount == item.repeat &&
          _currentIndex < widget.items.length - 1) {
        Future.delayed(const Duration(milliseconds: 350), () {
          if (mounted) {
            _pageController.nextPage(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          }
        });
      }
    }
  }

  void _resetCurrent(DhikrItem item) {
    setState(() {
      item.currentCount = 0;
    });
  }

  void _resetAll() {
    setState(() {
      for (var item in widget.items) {
        item.currentCount = 0;
      }
      _currentIndex = 0;
    });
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
                onPressed: _resetAll,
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
                  onPageChanged: (idx) => setState(() => _currentIndex = idx),
                  itemBuilder: (context, index) {
                    final item = widget.items[index];
                    final isDone = item.currentCount >= item.repeat;

                    return GestureDetector(
                      onTap: () => _incrementDhikr(item),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        child: Card(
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
                                        '${item.currentCount} / ${item.repeat}',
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
