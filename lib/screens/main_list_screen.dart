import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/todo_item.dart';
import '../providers/todo_provider.dart';
import '../utils/todo_filter_helper.dart';
import '../widgets/confirm_delete_dialog.dart';
import 'add_item_screen.dart';
import 'categories_screen.dart';
import 'item_detail_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';

class MainListScreen extends StatefulWidget {
  final String userId;
  final String? userName;

  const MainListScreen({super.key, required this.userId, this.userName});

  @override
  State<MainListScreen> createState() => _MainListScreenState();
}

class _MainListScreenState extends State<MainListScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<TodoProvider>();
      provider.initForUser(widget.userId);
      provider.loadData(userId: widget.userId);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openAddScreen() async {
    final result = await Navigator.push<TodoItem>(
      context,
      MaterialPageRoute(
        builder: (context) => AddItemScreen(userId: widget.userId),
      ),
    );

    if (result != null && mounted) {
      await context.read<TodoProvider>().addTodo(result);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Задача «${result.title}» добавлена')),
      );
    }
  }

  Future<void> _openDetailScreen(TodoItem item) async {
    final provider = context.read<TodoProvider>();
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => ItemDetailScreen(
          item: item,
          onUpdate: (updated) async {
            await provider.updateTodo(updated);
          },
          onDelete: (id) async {
            await provider.deleteTodo(id);
          },
        ),
      ),
    );

    if (!mounted) return;
    if (result == 'deleted') {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Задача «${item.title}» удалена')));
    } else if (result == 'updated') {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Изменения сохранены')));
    }
  }

  Future<void> _confirmAndDelete(TodoItem item) async {
    final confirmed = await showConfirmDeleteDialog(
      context: context,
      itemTitle: item.title,
      entityName: 'задачу',
    );
    if (!confirmed || !mounted) return;

    try {
      await context.read<TodoProvider>().deleteTodo(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Задача «${item.title}» удалена')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _toggleCompleted(TodoItem item) async {
    try {
      final nextState = !item.isCompleted;
      await context.read<TodoProvider>().toggleTodoCompleted(item);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextState
                ? 'Задача «${item.title}» отмечена выполненной'
                : 'Задача «${item.title}» возвращена в активные',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    }
  }

  // Возвращает цвет категории, к которой относится задача.
  // Если категория не найдена или не выбрана, используется серый цвет.
  Color _categoryColor(String category, TodoProvider provider) {
    if (category.trim().isEmpty) return Colors.grey;

    for (final cat in provider.categories) {
      if (cat.name == category) {
        return Color(cat.colorValue);
      }
    }

    return Colors.grey;
  }

  Color _priorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'высокий':
      case 'high':
        return Colors.red;
      case 'средний':
      case 'medium':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TodoProvider>();
    final visibleTodos = provider.filteredTodos;
    final categoryNames = <String>[
      'Все',
      ...provider.categories.map((c) => c.name),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.userName != null && widget.userName!.isNotEmpty
              ? 'Ежедневник — ${widget.userName}'
              : 'Ежедневник дел',
        ),
        actions: [
          IconButton(
            tooltip: 'Категории',
            icon: const Icon(Icons.category_outlined),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CategoriesScreen(userId: widget.userId),
                ),
              );
              if (mounted) {
                await context.read<TodoProvider>().loadData(
                  userId: widget.userId,
                );
              }
            },
          ),
          IconButton(
            tooltip: 'Статистика',
            icon: const Icon(Icons.bar_chart),
            onPressed: () {
              final todos = context.read<TodoProvider>().todos;
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => StatsScreen(items: todos),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Настройки',
            icon: const Icon(Icons.settings),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SettingsScreen(userId: widget.userId),
                ),
              );
              if (mounted) {
                await context.read<TodoProvider>().loadData(
                  userId: widget.userId,
                );
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Поиск по названию и описанию...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: provider.searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          provider.updateSearchQuery('');
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: provider.updateSearchQuery,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<TaskStatusFilter>(
                    initialValue: provider.statusFilter,
                    decoration: const InputDecoration(
                      labelText: 'Статус',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: TaskStatusFilter.values
                        .map(
                          (f) =>
                              DropdownMenuItem(value: f, child: Text(f.label)),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) provider.updateStatusFilter(val);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue:
                        categoryNames.contains(provider.categoryFilter)
                        ? provider.categoryFilter
                        : 'Все',
                    decoration: const InputDecoration(
                      labelText: 'Категория',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: categoryNames
                        .map(
                          (cat) =>
                              DropdownMenuItem(value: cat, child: Text(cat)),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) provider.updateCategoryFilter(val);
                    },
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Найдено: ${visibleTodos.length} из ${provider.todos.length}',
                ),
                PopupMenuButton<TaskSortOption>(
                  initialValue: provider.sortOption,
                  onSelected: provider.updateSortOption,
                  itemBuilder: (context) => TaskSortOption.values
                      .map(
                        (opt) =>
                            PopupMenuItem(value: opt, child: Text(opt.label)),
                      )
                      .toList(),
                  child: Chip(
                    avatar: const Icon(Icons.sort, size: 18),
                    label: Text('Сортировка: ${provider.sortOption.label}'),
                  ),
                ),
                if (provider.hasActiveFilters)
                  ActionChip(
                    avatar: const Icon(Icons.filter_alt_off, size: 18),
                    label: const Text('Сбросить фильтры'),
                    onPressed: () {
                      _searchController.clear();
                      provider.resetFilters();
                    },
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : provider.errorMessage != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            provider.errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.red),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () =>
                                provider.loadData(userId: widget.userId),
                            child: const Text('Повторить'),
                          ),
                        ],
                      ),
                    ),
                  )
                : visibleTodos.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.inbox_outlined,
                          size: 48,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          provider.hasActiveFilters
                              ? 'По заданным условиям задач не найдено'
                              : 'Задач пока нет. Нажмите «+», чтобы добавить.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () => provider.loadData(userId: widget.userId),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: visibleTodos.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final item = visibleTodos[index];
                        final categoryColor = _categoryColor(
                          item.category,
                          provider,
                        );

                        return Card(
                          // Небольшая тень, чтобы карточки не выглядели
                          // слишком тяжёлыми на главном экране.
                          elevation: 1.5,
                          shadowColor: categoryColor.withValues(alpha: 0.14),
                          margin: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: categoryColor.withValues(alpha: 0.12),
                              width: 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Цветная полоска категории слева.
                                Container(width: 4, color: categoryColor),
                                Expanded(
                                  child: ListTile(
                                    leading: Checkbox(
                                      value: item.isCompleted,
                                      onChanged: (_) => _toggleCompleted(item),
                                    ),
                                    title: Text(
                                      item.title,
                                      style: TextStyle(
                                        decoration: item.isCompleted
                                            ? TextDecoration.lineThrough
                                            : TextDecoration.none,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (item.description.isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            item.description,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 4,
                                          children: [
                                            if (item.category.isNotEmpty)
                                              Chip(
                                                label: Text(
                                                  item.category,
                                                  style: TextStyle(
                                                    color: categoryColor,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                backgroundColor: categoryColor
                                                    .withValues(alpha: 0.12),
                                                side: BorderSide(
                                                  color: categoryColor
                                                      .withValues(alpha: 0.30),
                                                ),
                                                visualDensity:
                                                    VisualDensity.compact,
                                              ),
                                            if (item.priority.isNotEmpty)
                                              Builder(
                                                builder: (context) {
                                                  final priorityColor =
                                                      _priorityColor(
                                                        item.priority,
                                                      );

                                                  return Chip(
                                                    label: Text(
                                                      item.priority,
                                                      style: TextStyle(
                                                        color: priorityColor,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                    backgroundColor:
                                                        priorityColor
                                                            .withValues(
                                                              alpha: 0.10,
                                                            ),
                                                    side: BorderSide(
                                                      color: priorityColor
                                                          .withValues(
                                                            alpha: 0.28,
                                                          ),
                                                    ),
                                                    visualDensity:
                                                        VisualDensity.compact,
                                                  );
                                                },
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    trailing: IconButton(
                                      tooltip: 'Удалить',
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: Colors.red,
                                      ),
                                      onPressed: () => _confirmAndDelete(item),
                                    ),
                                    onTap: () => _openDetailScreen(item),
                                  ),
                                ),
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
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddScreen,
        child: const Icon(Icons.add),
      ),
    );
  }
}
