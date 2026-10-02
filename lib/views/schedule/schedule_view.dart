import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/services/study_repository.dart';

class ScheduleView extends ConsumerStatefulWidget {
  const ScheduleView({super.key});

  @override
  ConsumerState<ScheduleView> createState() => _ScheduleViewState();
}

class _ScheduleViewState extends ConsumerState<ScheduleView> {
  static const days = [
    (6, 'السبت'),
    (7, 'الأحد'),
    (1, 'الإثنين'),
    (2, 'الثلاثاء'),
    (3, 'الأربعاء'),
    (4, 'الخميس'),
    (5, 'الجمعة'),
  ];

  int selectedDay = DateTime.now().weekday;
  int slots = 5;
  List<TextEditingController> controllers = [];
  bool loading = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    slots = (prefs.getInt('max_lectures') ?? 5).clamp(1, 12);
    _rebuildControllers();
    await _load();
    if (mounted) setState(() => loading = false);
  }

  void _rebuildControllers() {
    for (final controller in controllers) {
      controller.dispose();
    }
    controllers = List.generate(slots, (_) => TextEditingController());
  }

  Future<void> _load() async {
    if (mounted) setState(() => loading = true);
    final lectures = await ref.read(studyRepositoryProvider).getLecturesByDay(selectedDay);
    for (var i = 0; i < controllers.length; i++) {
      controllers[i].text = lectures
              .where((lecture) => lecture.slotIndex == i + 1)
              .firstOrNull
              ?.subjectName ??
          '';
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _changeSlots(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('max_lectures', value);
    setState(() {
      slots = value;
      _rebuildControllers();
    });
    await _load();
  }

  Future<void> _save() async {
    setState(() => saving = true);
    await ref.read(studyRepositoryProvider).saveDay(
          selectedDay,
          controllers.map((controller) => controller.text).toList(),
        );
    if (!mounted) return;
    setState(() => saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('تم حفظ جدول اليوم.'),
      ),
    );
  }

  @override
  void dispose() {
    for (final controller in controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = days.firstWhere((day) => day.$1 == selectedDay).$2;
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('الجدول الأسبوعي', style: TextStyle(fontWeight: FontWeight.w800)),
            Text('رتّب محاضراتك في ثوانٍ', style: TextStyle(fontSize: 12)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: days
                  .map(
                    (day) => Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(day.$2),
                        selected: day.$1 == selectedDay,
                        onSelected: (_) async {
                          setState(() => selectedDay = day.$1);
                          await _load();
                        },
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'عدد المحاضرات اليومية',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      DropdownButton<int>(
                        value: slots,
                        items: List.generate(
                          12,
                          (i) => DropdownMenuItem(
                            value: i + 1,
                            child: Text('${i + 1}'),
                          ),
                        ),
                        onChanged: _changeSlots,
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  if (loading)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    )
                  else
                    ...List.generate(
                      slots,
                      (i) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TextField(
                          controller: controllers[i],
                          textInputAction: i == slots - 1
                              ? TextInputAction.done
                              : TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'المحاضرة ${i + 1}',
                            prefixIcon: const Icon(Icons.menu_book_outlined),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: saving || loading ? null : _save,
                      icon: saving
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(saving ? 'جاري الحفظ...' : 'حفظ $name'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
