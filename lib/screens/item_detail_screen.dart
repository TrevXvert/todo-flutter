import 'package:flutter/material.dart';

import '../models/category_item.dart';
import '../models/todo_item.dart';
import '../services/database_helper.dart';
import '../widgets/confirm_delete_dialog.dart';

class ItemDetailScreen extends StatefulWidget {
  final TodoItem item;
  final Future<void> Function(TodoItem) onUpdate;
  final Future<void> Function(String) onDelete;

  const ItemDetailScreen({
    super.key,
    required this.item,
    required this.onUpdate,
    required this.onDelete,
  });

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late String _priority;
  late String _category;
  late bool _isCompleted;
  bool _isSaving = false;

  final List<String> _priorities = ['Низкий', 'Средний', 'Высокий'];
  List<String> _categories = ['Учёба', 'Работа', 'Дом', 'Личное', 'Здоровье'];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.item.title);
    _descriptionController = TextEditingController(
      text: widget.item.description,
    );

    _priority = _priorities.contains(widget.item.priority)
        ? widget.item.priority
        : _priorities.first;

    _category = widget.item.category.trim().isNotEmpty
        ? widget.item.category.trim()
        : _categories.first;

    if (!_categories.contains(_category)) {
      _categories = [_category, ..._categories];
    }

    _isCompleted = widget.item.isCompleted;
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final List<CategoryItem> loaded = await DatabaseHelper.instance
          .getCategoriesByUser(widget.item.userId);
      if (!mounted || loaded.isEmpty) return;

      final set = <String>{
        for (final c in loaded) c.name,
        if (_category.isNotEmpty) _category,
      };

      setState(() {
        _categories = set.toList();
      });
    } catch (_) {
      // Оставляем базовый список при ошибке
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _handleDelete() async {
    final confirmed = await showConfirmDeleteDialog(
      context: context,
      itemTitle: widget.item.title,
      entityName: 'задачу',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isSaving = true);
    await widget.onDelete(widget.item.id);
    if (!mounted) return;
    Navigator.pop(context, 'deleted');
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final updated = TodoItem(
      id: widget.item.id,
      userId: widget.item.userId,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      priority: _priority,
      category: _category,
      isCompleted: _isCompleted,
      createdAt: widget.item.createdAt,
    );

    await widget.onUpdate(updated);
    if (!mounted) return;
    Navigator.pop(context, 'updated');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Детали задачи'),
        actions: [
          IconButton(
            tooltip: 'Удалить задачу',
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: _isSaving ? null : _handleDelete,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Название задачи *',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) {
                    return 'Введите название задачи';
                  }
                  if (text.length < 3) {
                    return 'Название должно содержать минимум 3 символа';
                  }
                  if (text.length > 100) {
                    return 'Название не должно превышать 100 символов';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Описание',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value != null && value.trim().length > 500) {
                    return 'Описание не должно превышать 500 символов';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _priority,
                decoration: const InputDecoration(
                  labelText: 'Приоритет',
                  border: OutlineInputBorder(),
                ),
                items: _priorities.map((p) {
                  return DropdownMenuItem(value: p, child: Text(p));
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _priority = val);
                  }
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _categories.contains(_category)
                    ? _category
                    : _categories.first,
                decoration: const InputDecoration(
                  labelText: 'Категория',
                  border: OutlineInputBorder(),
                ),
                items: _categories.map((cat) {
                  return DropdownMenuItem(value: cat, child: Text(cat));
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _category = val);
                  }
                },
              ),
              const SizedBox(height: 16),
              CheckboxListTile(
                title: const Text('Завершено'),
                value: _isCompleted,
                onChanged: (val) {
                  setState(() => _isCompleted = val ?? false);
                },
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isSaving ? null : _handleSave,
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Сохранить изменения'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
