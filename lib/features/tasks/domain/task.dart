class Task {
  const Task({
    required this.id,
    required this.userId,
    required this.title,
    required this.completed,
    this.isLocal = false,
  });

  final int id;
  final int userId;
  final String title;
  final bool completed;
  final bool isLocal;

  factory Task.fromJson(Map<String, dynamic> json) => Task(
        id: (json['id'] as num).toInt(),
        userId: (json['userId'] as num?)?.toInt() ?? 1,
        title: json['title']?.toString() ?? '',
        completed: json['completed'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'title': title,
        'completed': completed,
      };

  Task copyWith({String? title, bool? completed}) => Task(
        id: id,
        userId: userId,
        title: title ?? this.title,
        completed: completed ?? this.completed,
        isLocal: isLocal,
      );
}
