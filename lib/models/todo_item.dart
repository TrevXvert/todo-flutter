class TodoItem {
  static const priorities = ['Низкий', 'Средний', 'Высокий'];

  /// Приводит произвольную строку к одному из допустимых приоритетов.
  static String normalizePriority(Object? raw) {
    final value = (raw ?? '').toString().trim();
    for (final p in priorities) {
      if (p.toLowerCase() == value.toLowerCase()) return p;
    }
    return priorities.first;
  }

  String id;
  String userId;
  String title;
  String description;
  String priority;
  String category;
  bool isCompleted;
  String createdAt;

  TodoItem({
    required this.id,
    required this.userId,
    required this.title,
    this.description = '',
    required this.priority,
    required this.category,
    this.isCompleted = false,
    this.createdAt = '',
  });

  Map<String, dynamic> toMap() {
    return {
      if (int.tryParse(id) != null && int.parse(id) > 0) 'id': int.parse(id),
      'user_id': int.tryParse(userId) ?? 0,
      'title': title,
      'description': description,
      'priority': priority,
      'category': category,
      'is_completed': isCompleted ? 1 : 0,
      'created_at': createdAt.isNotEmpty
          ? createdAt
          : DateTime.now().toIso8601String(),
    };
  }

  factory TodoItem.fromMap(Map<String, dynamic> map) {
    final rawCompleted = map['is_completed'];
    final completed =
        rawCompleted == true || rawCompleted == 1 || rawCompleted == '1';

    return TodoItem(
      id: map['id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      priority: map['priority']?.toString() ?? 'Низкий',
      category: map['category']?.toString() ?? '',
      isCompleted: completed,
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}
