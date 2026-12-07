import 'package:flutter/material.dart';

import '../models/category_item.dart';
import '../models/todo_item.dart';
import '../services/app_settings.dart';
import '../services/database_helper.dart';
import '../utils/todo_filter_helper.dart';

class TodoProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  String? _userId;
  List<TodoItem> _todos = [];
  List<CategoryItem> _categories = [];

  String _searchQuery = '';
  TaskStatusFilter _statusFilter = TaskStatusFilter.all;
  String _categoryFilter = 'Все';
  TaskSortOption _sortOption = TaskSortOption.newest;

  bool _isLoading = false;
  String? _errorMessage;

  String? get userId => _userId;
  List<TodoItem> get todos => List.unmodifiable(_todos);
  List<CategoryItem> get categories => List.unmodifiable(_categories);

  String get searchQuery => _searchQuery;
  TaskStatusFilter get statusFilter => _statusFilter;
  String get categoryFilter => _categoryFilter;
  TaskSortOption get sortOption => _sortOption;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<TodoItem> get filteredTodos {
    return TodoFilterHelper.apply(
      items: _todos,
      searchQuery: _searchQuery,
      statusFilter: _statusFilter,
      selectedCategory: _categoryFilter,
      sortOption: _sortOption,
    );
  }

  bool get hasActiveFilters {
    return _searchQuery.trim().isNotEmpty ||
        _statusFilter != TaskStatusFilter.all ||
        _categoryFilter != 'Все';
  }

  void initForUser(String newUserId) {
    _userId = newUserId;
    _sortOption = AppSettings.defaultSort.value;
    _statusFilter = AppSettings.showCompletedByDefault.value
        ? TaskStatusFilter.all
        : TaskStatusFilter.active;
    _categoryFilter = 'Все';
    _searchQuery = '';
    notifyListeners();
  }

  Future<void> loadData({String? userId}) async {
    final targetUserId = userId ?? _userId;
    if (targetUserId == null || targetUserId.isEmpty) return;

    _userId = targetUserId;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final loadedCategories = await _db.getCategoriesByUser(targetUserId);
      final loadedTodos = await _db.getTodosByUser(targetUserId);

      _categories = loadedCategories;
      _todos = loadedTodos;

      if (_categoryFilter != 'Все' &&
          !_categories.any((c) => c.name == _categoryFilter)) {
        _categoryFilter = 'Все';
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void updateStatusFilter(TaskStatusFilter filter) {
    _statusFilter = filter;
    notifyListeners();
  }

  void updateCategoryFilter(String category) {
    _categoryFilter = category;
    notifyListeners();
  }

  void updateSortOption(TaskSortOption option) {
    _sortOption = option;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _statusFilter = TaskStatusFilter.all;
    _categoryFilter = 'Все';
    notifyListeners();
  }

  Future<void> addTodo(TodoItem item) async {
    await _db.addTodo(item);
    await loadData();
  }

  Future<void> updateTodo(TodoItem item) async {
    await _db.updateTodo(item);
    await loadData();
  }

  Future<void> toggleTodoCompleted(TodoItem item) async {
    final updated = TodoItem(
      id: item.id,
      userId: item.userId,
      title: item.title,
      description: item.description,
      priority: item.priority,
      category: item.category,
      isCompleted: !item.isCompleted,
      createdAt: item.createdAt,
    );
    await _db.updateTodo(updated);
    await loadData();
  }

  Future<void> deleteTodo(String id) async {
    await _db.deleteTodo(id);
    await loadData();
  }

  Future<int> clearCompletedTodos() async {
    final completed = _todos.where((t) => t.isCompleted).toList();
    for (final item in completed) {
      await _db.deleteTodo(item.id);
    }
    if (completed.isNotEmpty) {
      await loadData();
    }
    return completed.length;
  }

  Future<void> addCategory({
    required String name,
    int colorValue = 0xFF3F51B5,
  }) async {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;

    await _db.addCategory(userId: uid, name: name, colorValue: colorValue);
    await loadData();
  }

  Future<void> deleteCategory(CategoryItem category) async {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;

    await _db.deleteCategory(
      userId: uid,
      categoryId: category.id,
      categoryName: category.name,
    );
    await loadData();
  }

  Future<void> renameCategory({
    required CategoryItem category,
    required String newName,
  }) async {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;

    final updated = category.copyWith(name: newName);
    await _db.updateCategory(updatedCategory: updated, oldName: category.name);
    await loadData();
  }
}
