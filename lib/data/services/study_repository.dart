import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../models/lecture.dart';
import '../models/task.dart';
import 'db_service.dart';

final studyRepositoryProvider = Provider<StudyRepository>((ref) => StudyRepository());

final todayLecturesProvider = StreamProvider<List<Lecture>>((ref) {
  final weekday = DateTime.now().weekday;
  return DBService.isar.lectures.filter().dayOfWeekEqualTo(weekday).sortBySlotIndex().watch(fireImmediately: true);
});

final todayTasksProvider = StreamProvider<List<Task>>((ref) {
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day);
  final end = start.add(const Duration(days: 1));
  return DBService.isar.tasks.filter().isPostponedEqualTo(false).createdAtBetween(start, end).watch(fireImmediately: true);
});

final postponedTasksProvider = StreamProvider<List<Task>>((ref) {
  return DBService.isar.tasks.filter().isPostponedEqualTo(true).watch(fireImmediately: true);
});

class StudyRepository {
  Isar get _isar => DBService.isar;

  Future<void> addTask(String title) async {
    final task = Task()..title = title..createdAt = DateTime.now();
    await _isar.writeTxn(() => _isar.tasks.put(task));
  }

  Future<void> toggleTask(Task task) async {
    task.isCompleted = !task.isCompleted;
    if (task.isCompleted) task.isPostponed = false;
    await _isar.writeTxn(() => _isar.tasks.put(task));
  }

  Future<void> deleteTask(Id id) async {
    await _isar.writeTxn(() => _isar.tasks.delete(id));
  }

  Future<List<Lecture>> getLecturesByDay(int day) {
    return _isar.lectures.filter().dayOfWeekEqualTo(day).sortBySlotIndex().findAll();
  }

  Future<void> saveDay(int day, List<String> subjects) async {
    await _isar.writeTxn(() async {
      final old = await _isar.lectures.filter().dayOfWeekEqualTo(day).findAll();
      for (final lecture in old) {
        await _isar.lectures.delete(lecture.id);
      }
      for (var i = 0; i < subjects.length; i++) {
        final subject = subjects[i].trim();
        if (subject.isEmpty) continue;
        final lecture = Lecture()
          ..subjectName = subject
          ..dayOfWeek = day
          ..slotIndex = i + 1;
        await _isar.lectures.put(lecture);
      }
    });
  }

  Future<void> postponeOverdueTasks() async {
    final start = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final tasks = await _isar.tasks.filter().isCompletedEqualTo(false).isPostponedEqualTo(false).createdAtLessThan(start).findAll();
    if (tasks.isEmpty) return;
    await _isar.writeTxn(() async {
      for (final task in tasks) {
        task.isPostponed = true;
        await _isar.tasks.put(task);
      }
    });
  }
}
