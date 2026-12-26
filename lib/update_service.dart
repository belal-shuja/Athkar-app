import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class UpdateService {
  static const String _latestReleaseApi =
      'https://api.github.com/repos/belal-shuja/Athkar-app/releases/latest';
  static const String _latestReleasePage =
      'https://github.com/belal-shuja/Athkar-app/releases/latest';

  static Future<void> checkForUpdates(BuildContext context) async {
    try {
      final response = await http
          .get(Uri.parse(_latestReleaseApi))
          .timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) return;

      final data = json.decode(response.body) as Map<String, dynamic>;
      final tagName = (data['tag_name'] as String?) ?? '';
      // مثال: v1.0.48 -> نستخرج الرقم الأخير (48) كرقم البناء
      final remoteBuild = _extractBuildNumber(tagName);
      if (remoteBuild == null) return;

      final packageInfo = await PackageInfo.fromPlatform();
      final currentBuild = int.tryParse(packageInfo.buildNumber) ?? 0;

      if (remoteBuild > currentBuild && context.mounted) {
        final downloadUrl = (data['html_url'] as String?) ?? _latestReleasePage;
        _showUpdateDialog(context, tagName, downloadUrl);
      }
    } catch (_) {
      // في حال عدم توفر إنترنت أو فشل الاتصال، نتجاهل بصمت حتى لا نزعج المستخدم
    }
  }

  static int? _extractBuildNumber(String tag) {
    final parts = tag.replaceAll('v', '').trim().split('.');
    if (parts.isEmpty) return null;
    return int.tryParse(parts.last);
  }

  static void _showUpdateDialog(
    BuildContext context,
    String newVersion,
    String url,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.system_update_rounded, color: Colors.green),
            SizedBox(width: 8),
            Text('تحديث جديد متوفر'),
          ],
        ),
        content: Text(
          'يتوفر إصدار جديد من تطبيق أذكاري ($newVersion).\nاضغط على "تحميل التحديث" للحصول على أحدث المزايا والتحسينات.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('لاحقاً'),
          ),
          FilledButton.icon(
            onPressed: () async {
              Navigator.pop(ctx);
              final uri = Uri.parse(url);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
            icon: const Icon(Icons.download_rounded),
            label: const Text('تحميل التحديث'),
          ),
        ],
      ),
    );
  }
}
