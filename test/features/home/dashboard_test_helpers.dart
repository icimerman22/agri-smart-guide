import 'package:agri_smart_guide/shared/models/farm_task.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

Timestamp ts(DateTime date) => Timestamp.fromDate(date);

FarmTask task(
  String id, {
  required DateTime due,
  String? title,
  bool completed = false,
  DateTime? completedAt,
}) => FarmTask(
  id: id,
  ownerId: 'alice',
  title: title ?? 'Zadatak $id',
  description: '',
  type: 'general',
  dueAt: ts(DateTime.utc(due.year, due.month, due.day)),
  priority: 'normal',
  status: completed ? FarmTask.completedStatus : FarmTask.pendingStatus,
  completedAt: completedAt == null ? null : ts(completedAt),
  createdAt: ts(due),
  updatedAt: ts(due),
);
