import 'package:flutter/foundation.dart';
import '../../../core/error/app_exception.dart';
import '../domain/task.dart';
import '../domain/task_repository.dart';

enum TaskFilter { all, active, completed }

class TaskProvider extends ChangeNotifier {
  TaskProvider(this._repository);
  final TaskRepository _repository;
  List<Task> tasks = [];
  TaskFilter filter = TaskFilter.all;
  bool isLoading = false;
  bool isOffline = false;
  String? error;
  String searchQuery = '';
  int currentUserId = 1;

  List<Task> get visibleTasks => tasks.where((task) {
        final matchesFilter = switch (filter) {
          TaskFilter.all => true,
          TaskFilter.active => !task.completed,
          TaskFilter.completed => task.completed,
        };
        return matchesFilter && task.title.toLowerCase().contains(searchQuery.toLowerCase());
      }).toList();

  int get completedCount => tasks.where((task) => task.completed).length;
  int get activeCount => tasks.where((task) => !task.completed).length;

  Future<void> loadTasks() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      tasks = await _repository.getTasks(currentUserId);
      isOffline = tasks.any((task) => task.isLocal);
    } on AppException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Не вдалося завантажити задачі.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void setFilter(TaskFilter value) {
    filter = value;
    notifyListeners();
  }

  void setSearch(String value) {
    searchQuery = value;
    notifyListeners();
  }

  Future<void> addTask(String title) async {
    try {
      final task = await _repository.createTask(userId: currentUserId, title: title);
      tasks = [...tasks, task];
      error = null;
    } on AppException catch (e) {
      error = e.message;
    }
    notifyListeners();
  }

  Future<void> updateTask(Task task) async {
    try {
      final updated = await _repository.updateTask(task);
      tasks = tasks.map((item) => item.id == updated.id ? updated : item).toList();
      error = null;
    } on AppException catch (e) {
      error = e.message;
    }
    notifyListeners();
  }

  Future<void> removeTask(Task task) async {
    try {
      await _repository.deleteTask(task);
      tasks = tasks.where((item) => item.id != task.id).toList();
      error = null;
    } on AppException catch (e) {
      error = e.message;
    }
    notifyListeners();
  }
}
