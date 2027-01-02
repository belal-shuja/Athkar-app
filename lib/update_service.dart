import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class UpdateService {
  static const String _repoOwner = 'athkari-app-ba';
  static const String _repoName = 'Athkar-app';

  static Future<void> checkForUpdates(BuildContext context) async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final currentBuild = int.tryParse(packageInfo.buildNumber) ?? 0;

      final response = await http
          .get(Uri.parse(
              'https://api.github.com/repos/$_repoOwner/$_repoName/releases/latest'))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) return;

      final data = json.decode(response.body) as Map<String, dynamic>;
      final tagName = (data['tag_name'] as String?) ?? '';
      final htmlUrl = (data['html_url'] as String?) ??
          'https://github.com/$_repoOwner/$_repoName/releases/latest';

      // استخراج رقم البناء من آخر جزء في tag_name (مثل v1.0.59 -> 59)
      final match = RegExp(r'(\d+)$').firstMatch(tagName);
      final latestBuild = match != null ? int.tryParse(match.group(1)!) ?? 0 : 0;

      // البحث عن رابط التحميل المباشر لملف APK داخل assets
      String? apkDownloadUrl;
      final assets = data['assets'] as List<dynamic>?;
      if (assets != null) {
        for (final asset in assets) {
          final name = (asset['name'] as String?) ?? '';
          if (name.toLowerCase().endsWith('.apk')) {
            apkDownloadUrl = asset['browser_download_url'] as String?;
            break;
          }
        }
      }

      if (latestBuild > currentBuild && context.mounted) {
        _showUpdateDialog(
          context,
          tagName: tagName,
          apkUrl: apkDownloadUrl,
          releasePageUrl: htmlUrl,
        );
      }
    } catch (_) {
      // تجاهل أخطاء الاتصال بصمت عند فتح التطبيق بدون إنترنت
    }
  }

  static void _showUpdateDialog(
    BuildContext context, {
    required String tagName,
    required String? apkUrl,
    required String releasePageUrl,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _UpdateProgressDialog(
        tagName: tagName,
        apkUrl: apkUrl,
        releasePageUrl: releasePageUrl,
      ),
    );
  }
}

class _UpdateProgressDialog extends StatefulWidget {
  final String tagName;
  final String? apkUrl;
  final String releasePageUrl;

  const _UpdateProgressDialog({
    required this.tagName,
    required this.apkUrl,
    required this.releasePageUrl,
  });

  @override
  State<_UpdateProgressDialog> createState() => _UpdateProgressDialogState();
}

class _UpdateProgressDialogState extends State<_UpdateProgressDialog> {
  bool _isDownloading = false;
  bool _isCompleted = false;
  double _progress = 0.0;
  String? _errorMessage;
  String? _downloadedFilePath;

  Future<void> _startDownload() async {
    if (widget.apkUrl == null) {
      await launchUrl(Uri.parse(widget.releasePageUrl),
          mode: LaunchMode.externalApplication);
      return;
    }

    setState(() {
      _isDownloading = true;
      _errorMessage = null;
      _progress = 0.0;
    });

    try {
      final request = http.Request('GET', Uri.parse(widget.apkUrl!));
      final streamedResponse = await http.Client().send(request);

      if (streamedResponse.statusCode != 200) {
        throw Exception('رمز الخطأ: ${streamedResponse.statusCode}');
      }

      final totalBytes = streamedResponse.contentLength ?? 0;
      int receivedBytes = 0;

      final dir = await getTemporaryDirectory();
      final filePath = '${dir.path}/athkari_update_${widget.tagName}.apk';
      final file = File(filePath);
      final sink = file.openWrite();

      await for (final chunk in streamedResponse.stream) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        if (totalBytes > 0 && mounted) {
          setState(() {
            _progress = receivedBytes / totalBytes;
          });
        }
      }

      await sink.flush();
      await sink.close();

      if (mounted) {
        setState(() {
          _isDownloading = false;
          _isCompleted = true;
          _progress = 1.0;
          _downloadedFilePath = filePath;
        });

        // فتح مثبت الأندرويد تلقائياً بعد اكتمال التحميل
        await OpenFilex.open(filePath);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _errorMessage = 'تعذر تحميل التحديث. تأكد من الاتصال بالإنترنت أو حمل النسخة من المتصفح.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final percent = (_progress * 100).toStringAsFixed(0);

    return AlertDialog(
      title: Row(
        children: [
          Icon(
            _isCompleted
                ? Icons.check_circle_rounded
                : Icons.system_update_rounded,
            color: _isCompleted
                ? Colors.green
                : Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Text(
            _isCompleted ? 'اكتمل التحميل!' : 'تحديث جديد متوفر',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!_isDownloading && !_isCompleted)
            Text(
              'يتوفر إصدار جديد من تطبيق أذكاري (${widget.tagName}).\n'
              'اضغط على "تحميل التحديث" للحصول على أحدث المزايا والتحسينات.',
            ),
          if (_isDownloading) ...[
            const Text('جاري تحميل التحديث، يرجى الانتظار...'),
            const SizedBox(height: 16),
            LinearProgressIndicator(value: _progress > 0 ? _progress : null),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '$percent%',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
          if (_isCompleted) ...[
            const Text(
              'تم تحميل التحديث بنجاح! اضغط على "تثبيت الآن" إذا لم تفتح نافذة التثبيت تلقائياً.',
            ),
          ],
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              style: TextStyle(color: Colors.red.shade700, fontSize: 13),
            ),
          ],
        ],
      ),
      actions: [
        if (!_isDownloading && !_isCompleted) ...[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('لاحقاً'),
          ),
          FilledButton.icon(
            onPressed: _startDownload,
            icon: const Icon(Icons.download_rounded),
            label: const Text('تحميل التحديث'),
          ),
        ],
        if (_errorMessage != null && !_isDownloading)
          TextButton(
            onPressed: () => launchUrl(
              Uri.parse(widget.releasePageUrl),
              mode: LaunchMode.externalApplication,
            ),
            child: const Text('فتح في المتصفح'),
          ),
        if (_isCompleted) ...[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إغلاق'),
          ),
          FilledButton.icon(
            onPressed: () {
              if (_downloadedFilePath != null) {
                OpenFilex.open(_downloadedFilePath!);
              }
            },
            icon: const Icon(Icons.install_mobile_rounded),
            label: const Text('تثبيت الآن'),
          ),
        ],
      ],
    );
  }
}
