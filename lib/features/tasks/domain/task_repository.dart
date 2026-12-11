import 'task.dart';

abstract class TaskRepository {
  Future<List<Task>> getTasks(int userId);
  Future<Task> createTask({required int userId, required String title});
  Future<Task> updateTask(Task task);
  Future<void> deleteTask(Task task);
}
