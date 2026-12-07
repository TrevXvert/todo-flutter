import '../models/todo_item.dart';

enum TaskStatusFilter {
  all('Все'),
  active('Активные'),
  completed('Выполненные');

  final String label;
  const TaskStatusFilter(this.label);
}

enum TaskSortOption {
  newest('Сначала новые'),
  oldest('Сначала старые'),
  priorityHigh('Сначала высокий приоритет'),
  titleAsc('По названию (А–Я)');

  final String label;
  const TaskSortOption(this.label);
}

class TodoFilterHelper {
  static int _priorityWeight(String priority) {
    switch (priority.toLowerCase()) {
      case 'высокий':
        return 3;
      case 'средний':
        return 2;
      case 'низкий':
        return 1;
      default:
        return 0;
    }
  }

  static List<TodoItem> apply({
    required List<TodoItem> items,
    required String searchQuery,
    required TaskStatusFilter statusFilter,
    required String selectedCategory,
    required TaskSortOption sortOption,
  }) {
    final query = searchQuery.trim().toLowerCase();

    // 1. Поиск и фильтрация
    final filtered = items.where((item) {
      final matchesQuery =
          query.isEmpty ||
          item.title.toLowerCase().contains(query) ||
          item.description.toLowerCase().contains(query);

      final matchesStatus = switch (statusFilter) {
        TaskStatusFilter.all => true,
        TaskStatusFilter.active => !item.isCompleted,
        TaskStatusFilter.completed => item.isCompleted,
      };

      final matchesCategory =
          selectedCategory == 'Все' || item.category == selectedCategory;

      return matchesQuery && matchesStatus && matchesCategory;
    }).toList();

    // 2. Сортировка
    filtered.sort((a, b) {
      switch (sortOption) {
        case TaskSortOption.newest:
          final idA = int.tryParse(a.id) ?? 0;
          final idB = int.tryParse(b.id) ?? 0;
          return idB.compareTo(idA);
        case TaskSortOption.oldest:
          final idA = int.tryParse(a.id) ?? 0;
          final idB = int.tryParse(b.id) ?? 0;
          return idA.compareTo(idB);
        case TaskSortOption.priorityHigh:
          final diff = _priorityWeight(b.priority)
              .compareTo(_priorityWeight(a.priority));
          if (diff != 0) return diff;
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        case TaskSortOption.titleAsc:
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      }
    });

    return filtered;
  }
}
