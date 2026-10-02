import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/task.dart';
import '../../data/services/study_repository.dart';

class HomeView extends ConsumerStatefulWidget {
  const HomeView({super.key});

  @override
  ConsumerState<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends ConsumerState<HomeView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(studyRepositoryProvider).postponeOverdueTasks(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lectures = ref.watch(todayLecturesProvider);
    final tasks = ref.watch(todayTasksProvider);
    final postponed = ref.watch(postponedTasksProvider);
    final theme = Theme.of(context);
    final date = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ذاكر Pro', style: TextStyle(fontWeight: FontWeight.w800)),
            Text('مساحتك اليومية للدراسة', style: TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: CircleAvatar(
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(Icons.school_rounded, color: theme.colorScheme.primary),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _HeroCard(tasks: tasks, date: date),
          const SizedBox(height: 24),
          _SectionHeader(title: 'محاضرات اليوم', icon: Icons.menu_book_rounded),
          const SizedBox(height: 10),
          lectures.when(
            data: (items) => items.isEmpty
                ? const _EmptyState(
                    icon: Icons.event_available_outlined,
                    text: 'لا توجد محاضرات مسجلة لهذا اليوم.',
                  )
                : Column(children: items.map(_LectureCard.new).toList()),
            loading: () => const _Loading(),
            error: (e, _) => _ErrorState(message: e.toString()),
          ),
          const SizedBox(height: 24),
          _SectionHeader(
            title: 'مهام اليوم',
            icon: Icons.task_alt_rounded,
            action: IconButton.filledTonal(
              onPressed: () => _addTask(context),
              icon: const Icon(Icons.add_rounded),
              tooltip: 'إضافة مهمة',
            ),
          ),
          const SizedBox(height: 10),
          tasks.when(
            data: (items) => items.isEmpty
                ? const _EmptyState(
                    icon: Icons.add_task_rounded,
                    text: 'أضف أول مهمة وابدأ يومك بخطوة واضحة.',
                  )
                : Column(
                    children: items.map((task) => _TaskCard(task: task)).toList(),
                  ),
            loading: () => const _Loading(),
            error: (e, _) => _ErrorState(message: e.toString()),
          ),
          postponed.when(
            data: (items) => items.isEmpty
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _SectionHeader(
                          title: 'مهام مؤجلة',
                          icon: Icons.history_rounded,
                        ),
                        const SizedBox(height: 10),
                        ...items.map((task) => _TaskCard(task: task)),
                      ],
                    ),
                  ),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Future<void> _addTask(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('مهمة جديدة'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            hintText: 'مثال: مراجعة الفصل الثالث',
            prefixIcon: Icon(Icons.edit_note_rounded),
          ),
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null && result.isNotEmpty && mounted) {
      await ref.read(studyRepositoryProvider).addTask(result);
    }
  }
}

class _HeroCard extends StatelessWidget {
  final AsyncValue<List<Task>> tasks;
  final DateTime date;
  const _HeroCard({required this.tasks, required this.date});

  @override
  Widget build(BuildContext context) {
    final items = tasks.valueOrNull ?? const <Task>[];
    final done = items.where((task) => task.isCompleted).length;
    final progress = items.isEmpty ? 0.0 : done / items.length;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [scheme.primary, scheme.primaryContainer],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _greeting(),
                  style: TextStyle(
                    color: scheme.onPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${date.day}/${date.month}',
                style: TextStyle(color: scheme.onPrimary.withOpacity(.8)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            items.isEmpty ? 'ابدأ بخطوة صغيرة اليوم.' : 'أنجزت $done من ${items.length} مهام اليوم.',
            style: TextStyle(
              color: scheme.onPrimary,
              fontSize: 24,
              height: 1.2,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              backgroundColor: scheme.onPrimary.withOpacity(.18),
              color: scheme.onPrimary,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            items.isEmpty ? 'أضف مهمة من قسم مهام اليوم.' : '${(progress * 100).round()}% مكتمل',
            style: TextStyle(color: scheme.onPrimary.withOpacity(.85)),
          ),
        ],
      ),
    );
  }

  String _greeting() {
    final hour = date.hour;
    if (hour < 12) return 'صباح الدراسة';
    if (hour < 18) return 'مساء الإنجاز';
    return 'مساء هادئ للمراجعة';
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget? action;
  const _SectionHeader({required this.title, required this.icon, this.action});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, size: 21, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ),
          if (action != null) action!,
        ],
      );
}

class _LectureCard extends StatelessWidget {
  final dynamic lecture;
  const _LectureCard(this.lecture);

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          leading: CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
            child: Text('${lecture.slotIndex}'),
          ),
          title: Text(
            lecture.subjectName,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          subtitle: Text(
            lecture.room?.isNotEmpty == true
                ? 'القاعة: ${lecture.room}'
                : 'بدون تحديد قاعة',
          ),
        ),
      );
}

class _TaskCard extends ConsumerWidget {
  final Task task;
  const _TaskCard({required this.task});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          contentPadding: const EdgeInsetsDirectional.only(start: 8, end: 8),
          leading: Checkbox(
            value: task.isCompleted,
            onChanged: (_) => ref.read(studyRepositoryProvider).toggleTask(task),
          ),
          title: Text(
            task.title,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              decoration: task.isCompleted ? TextDecoration.lineThrough : null,
              color: task.isCompleted
                  ? Theme.of(context).colorScheme.outline
                  : null,
            ),
          ),
          trailing: IconButton(
            tooltip: 'حذف',
            onPressed: () => ref.read(studyRepositoryProvider).deleteTask(task.id),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ),
      );
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  const _EmptyState({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(icon, size: 34, color: Theme.of(context).colorScheme.outline),
              const SizedBox(height: 10),
              Text(text, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

class _Loading extends StatelessWidget {
  const _Loading();
  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(),
        ),
      );
}

class _ErrorState extends StatelessWidget {
  final String message;
  const _ErrorState({required this.message});
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(message, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ),
      );
}
