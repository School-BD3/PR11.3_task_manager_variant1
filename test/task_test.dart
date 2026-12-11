import 'package:flutter_test/flutter_test.dart';
import 'package:task_manager_variant1/features/tasks/domain/task.dart';

void main() {
  test('Task parses JSONPlaceholder todo payload', () {
    final task = Task.fromJson({
      'userId': 3,
      'id': 12,
      'title': 'Test task',
      'completed': true,
    });

    expect(task.userId, 3);
    expect(task.id, 12);
    expect(task.title, 'Test task');
    expect(task.completed, isTrue);
  });

  test('Task copyWith changes only requested fields', () {
    const task = Task(id: 1, userId: 1, title: 'Old', completed: false);
    final updated = task.copyWith(title: 'New', completed: true);
    expect(updated.title, 'New');
    expect(updated.completed, isTrue);
    expect(updated.userId, 1);
  });
}
