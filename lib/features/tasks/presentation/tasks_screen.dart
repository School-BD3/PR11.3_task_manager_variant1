import 'package:connectivity_plus/connectivity_plus.dart';
// Flutter 3.50 marks the Material library as deprecated during its migration.
// Keep the stable Flutter Material API for compatibility with this project.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../auth/presentation/auth_provider.dart';
import '../domain/task.dart';
import 'task_form_dialog.dart';
import 'task_provider.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});
  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final _searchController = TextEditingController();
  bool _online = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<TaskProvider>().loadTasks());
    _checkConnection();
  }

  Future<void> _checkConnection() async {
    final results = await Connectivity().checkConnectivity();
    if (mounted) setState(() => _online = results.any((r) => r != ConnectivityResult.none));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openForm({Task? task}) async {
    final title = await showDialog<String>(context: context, builder: (_) => TaskFormDialog(task: task));
    if (title == null || !mounted) return;
    final provider = context.read<TaskProvider>();
    if (task == null) {
      await provider.addTask(title);
    } else {
      await provider.updateTask(task.copyWith(title: title));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasks = context.watch<TaskProvider>();
    final auth = context.read<AuthProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Мої задачі'),
        actions: [
          IconButton(
            tooltip: 'Статистика',
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('Статистика задач'),
                content: Text('Виконано: ${tasks.completedCount}\nАктивних: ${tasks.activeCount}\nУсього: ${tasks.tasks.length}'),
                actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Закрити'))],
              ),
            ),
            icon: const Icon(Icons.bar_chart),
          ),
          IconButton(tooltip: 'Вийти', onPressed: auth.logout, icon: const Icon(Icons.logout)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Додати'),
      ),
      body: Column(
        children: [
          if (!_online)
            const MaterialBanner(
              content: Text('Offline режим — показуються кешовані дані.'),
              leading: Icon(Icons.cloud_off),
              actions: [SizedBox.shrink()],
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchController,
              onChanged: tasks.setSearch,
              decoration: InputDecoration(
                hintText: 'Пошук за назвою',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: () { _searchController.clear(); tasks.setSearch(''); },
                  icon: const Icon(Icons.clear),
                ),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SegmentedButton<TaskFilter>(
              segments: const [
                ButtonSegment(value: TaskFilter.all, label: Text('Усі')),
                ButtonSegment(value: TaskFilter.active, label: Text('Активні')),
                ButtonSegment(value: TaskFilter.completed, label: Text('Виконані')),
              ],
              selected: {tasks.filter},
              onSelectionChanged: (value) => tasks.setFilter(value.first),
            ),
          ),
          if (tasks.error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(tasks.error!, style: const TextStyle(color: Colors.red)),
            ),
          Expanded(
            child: tasks.isLoading
                ? const Center(child: CircularProgressIndicator())
                : tasks.visibleTasks.isEmpty
                    ? const Center(child: Text('Задач не знайдено. Додайте першу!'))
                    : RefreshIndicator(
                        onRefresh: () async { await _checkConnection(); await tasks.loadTasks(); },
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 90),
                          itemCount: tasks.visibleTasks.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 4),
                          itemBuilder: (context, index) {
                            final task = tasks.visibleTasks[index];
                            return Card(
                              child: ListTile(
                                leading: Checkbox(
                                  value: task.completed,
                                  onChanged: (value) => tasks.updateTask(task.copyWith(completed: value ?? false)),
                                ),
                                title: Text(
                                  task.title,
                                  style: TextStyle(
                                    decoration: task.completed ? TextDecoration.lineThrough : null,
                                    color: task.completed ? Colors.grey : null,
                                  ),
                                ),
                                subtitle: Text(task.isLocal ? 'Локальна задача • User ID: ${task.userId}' : 'User ID: ${task.userId}'),
                                trailing: PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'edit') _openForm(task: task);
                                    if (value == 'delete') tasks.removeTask(task);
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(value: 'edit', child: Text('Редагувати')),
                                    PopupMenuItem(value: 'delete', child: Text('Видалити')),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
