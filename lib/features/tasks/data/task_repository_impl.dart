import 'package:dio/dio.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/cache_service.dart';
import '../domain/task.dart';
import '../domain/task_repository.dart';

class TaskRepositoryImpl implements TaskRepository {
  TaskRepositoryImpl(this._client, this._cache);
  final DioClient _client;
  final CacheService _cache;
  final Map<int, Task> _pendingCreates = {};
  final Set<int> _pendingDeletes = {};
  final Map<int, Task> _pendingUpdates = {};

  String _cacheKey(int userId) => 'tasks_user_$userId';

  @override
  Future<List<Task>> getTasks(int userId) async {
    if (await _cache.isOnline()) {
      try {
        final response = await _client.tasks.get<List<dynamic>>(
          ApiEndpoints.todos,
          queryParameters: {'userId': userId},
        );
        final tasks = (response.data ?? [])
            .map((item) => Task.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
        await _cache.cache(_cacheKey(userId), tasks.map((task) => task.toJson()).toList());
        final merged = _mergePending(tasks);
        await _saveCurrentCache(userId, merged);
        return merged;
      } on DioException {
        final cached = _cache.getCached(_cacheKey(userId));
        if (cached == null) throw const AppException('Не вдалося завантажити задачі та кеш порожній.');
        return _mergePending((cached as List)
            .map((item) => Task.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList());
      }
    }

    final cached = _cache.getCached(_cacheKey(userId));
    if (cached == null) throw const AppException('Немає з’єднання та кешованих даних.');
    return _mergePending((cached as List)
        .map((item) => Task.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList());
  }

  List<Task> _mergePending(List<Task> serverTasks) {
    final result = serverTasks.where((task) => !_pendingDeletes.contains(task.id)).toList();
    for (final entry in _pendingUpdates.entries) {
      final index = result.indexWhere((task) => task.id == entry.key);
      if (index >= 0) result[index] = entry.value;
    }
    result.addAll(_pendingCreates.values);
    result.sort((a, b) => a.id.compareTo(b.id));
    return result;
  }

  Future<void> _saveCurrentCache(int userId, List<Task> tasks) =>
      _cache.cache(_cacheKey(userId), tasks.map((task) => task.toJson()).toList());

  @override
  Future<Task> createTask({required int userId, required String title}) async {
    try {
      await _client.tasks.post<Map<String, dynamic>>(
        ApiEndpoints.todos,
        data: {'userId': userId, 'title': title, 'completed': false},
      );
      final localTask = Task(
        id: -DateTime.now().microsecondsSinceEpoch,
        userId: userId,
        title: title,
        completed: false,
        isLocal: true,
      );
      // JSONPlaceholder simulates POST and does not persist it; keep it in local cache.
      _pendingCreates[localTask.id] = localTask;
      final cached = _cache.getCached(_cacheKey(userId));
      final items = cached is List
          ? cached.map((item) => Task.fromJson(Map<String, dynamic>.from(item as Map))).toList()
          : <Task>[];
      items.add(localTask);
      await _saveCurrentCache(userId, items);
      return localTask;
    } on DioException catch (e) {
      if (e.response != null) throw const AppException('Сервер не прийняв нову задачу.');
      final localTask = Task(
        id: -DateTime.now().microsecondsSinceEpoch,
        userId: userId,
        title: title,
        completed: false,
        isLocal: true,
      );
      _pendingCreates[localTask.id] = localTask;
      final cached = _cache.getCached(_cacheKey(userId));
      final items = cached is List
          ? cached.map((item) => Task.fromJson(Map<String, dynamic>.from(item as Map))).toList()
          : <Task>[];
      items.add(localTask);
      await _saveCurrentCache(userId, items);
      return localTask;
    }
  }

  @override
  Future<Task> updateTask(Task task) async {
    final updated = task;
    if (task.id > 0) {
      try {
        await _client.tasks.put<Map<String, dynamic>>(
          '${ApiEndpoints.todos}/${task.id}',
          data: task.toJson(),
        );
      } on DioException catch (e) {
        if (e.response != null) throw const AppException('Не вдалося оновити задачу на сервері.');
      }
    }
    _pendingUpdates[task.id] = updated;
    if (task.isLocal) _pendingCreates[task.id] = updated;
    final cached = _cache.getCached(_cacheKey(task.userId));
    if (cached is List) {
      final items = cached.map((item) => Task.fromJson(Map<String, dynamic>.from(item as Map))).toList();
      final index = items.indexWhere((item) => item.id == task.id);
      if (index >= 0) {
        items[index] = updated;
      } else if (task.isLocal) {
        items.add(updated);
      }
      await _saveCurrentCache(task.userId, items);
    }
    return updated;
  }

  @override
  Future<void> deleteTask(Task task) async {
    final id = task.id;
    if (id > 0) {
      try {
        await _client.tasks.delete<void>('${ApiEndpoints.todos}/$id');
      } on DioException catch (e) {
        if (e.response != null) throw const AppException('Не вдалося видалити задачу на сервері.');
      }
    }
    _pendingDeletes.add(id);
    _pendingCreates.remove(id);
    _pendingUpdates.remove(id);
    final cached = _cache.getCached(_cacheKey(task.userId));
    if (cached is List) {
      final items = cached
          .map((item) => Task.fromJson(Map<String, dynamic>.from(item as Map)))
          .where((item) => item.id != id)
          .toList();
      await _saveCurrentCache(task.userId, items);
    }
  }
}
