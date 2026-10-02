import 'package:isar/isar.dart';

part 'lecture.g.dart';

@collection
class Lecture {
  Id id = Isar.autoIncrement;
  late String subjectName;
  String? room;
  late int dayOfWeek;
  late int slotIndex;
  int colorHex = 0xFF4F46E5;
}
