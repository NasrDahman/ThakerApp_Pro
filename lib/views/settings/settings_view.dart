import 'package:flutter/material.dart';

import '../../core/app_config.dart';
import '../../data/services/notification_service.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  TimeOfDay time = const TimeOfDay(hour: 21, minute: 0);
  bool loading = true;

  @override
  void initState() {
    super.initState();
    NotificationService.getReportTime().then((value) {
      if (mounted) setState(() { time = value; loading = false; });
    });
  }

  @override
  Widget build(BuildContext context) {
    final formatted = time.format(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('الإعدادات', style: TextStyle(fontWeight: FontWeight.w800)),
            Text('التنبيهات وحالة التطبيق', style: TextStyle(fontSize: 12)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _StatusCard(
            title: 'مساعد الذكاء الاصطناعي',
            subtitle: AppConfig.aiConfigured
                ? 'البوابة مهيأة في نسخة التطبيق.'
                : 'البوابة غير مهيأة. يحتاج البناء إلى THAKER_AI_BASE_URL.',
            icon: Icons.auto_awesome_rounded,
            color: AppConfig.aiConfigured ? scheme.primary : scheme.error,
            active: AppConfig.aiConfigured,
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: const Text('التقرير اليومي'),
                  subtitle: Text(loading ? 'جاري التحميل...' : 'كل يوم عند $formatted'),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: loading
                      ? null
                      : () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: time,
                          );
                          if (picked != null) {
                            await NotificationService.saveReportTime(picked);
                            if (mounted) setState(() => time = picked);
                          }
                        },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications_active_outlined),
                  title: const Text('اختبار الإشعار'),
                  subtitle: const Text('إرسال إشعار تجريبي الآن'),
                  onTap: () async {
                    await NotificationService.testReport();
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم إرسال الإشعار التجريبي.')),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.security_rounded, color: scheme.primary),
                      const SizedBox(width: 10),
                      const Text('الأمان', style: TextStyle(fontWeight: FontWeight.w900)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'مفاتيح مزود الذكاء الاصطناعي لا تُخزّن داخل التطبيق. التطبيق يتصل ببوابة مستقلة، والسر يبقى على الخادم.',
                    style: TextStyle(color: scheme.outline, height: 1.5),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: const Text('ذاكر Pro'),
              subtitle: const Text('نسخة حديثة، محلية أولًا، مع مساعد AI مستقل.'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool active;

  const _StatusCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.active,
  });

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.all(12),
          leading: CircleAvatar(
            backgroundColor: color.withOpacity(.12),
            foregroundColor: color,
            child: Icon(icon),
          ),
          title: Row(
            children: [
              Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800))),
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(subtitle),
          ),
        ),
      );
}
