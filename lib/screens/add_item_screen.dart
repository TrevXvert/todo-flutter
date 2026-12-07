import 'package:flutter/material.dart';

import '../models/category_item.dart';
import '../models/todo_item.dart';
import '../services/database_helper.dart';

class AddItemScreen extends StatefulWidget {
  final String userId;
  const AddItemScreen({super.key, required this.userId});

  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  final List<String> _priorities = ['Низкий', 'Средний', 'Высокий'];
  late String _selectedPriority;

  List<String> _categories = ['Учёба', 'Работа', 'Дом', 'Личное', 'Здоровье'];
  late String _selectedCategory;
  bool _isLoadingCategories = true;

  @override
  void initState() {
    super.initState();
    _selectedPriority = _priorities.first;
    _selectedCategory = _categories.first;
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final List<CategoryItem> loaded = await DatabaseHelper.instance
          .getCategoriesByUser(widget.userId);
      if (!mounted) return;
      if (loaded.isNotEmpty) {
        final names = loaded.map((c) => c.name).toList();
        setState(() {
          _categories = names;
          if (!_categories.contains(_selectedCategory)) {
            _selectedCategory = _categories.first;
          }
          _isLoadingCategories = false;
        });
      } else {
        setState(() => _isLoadingCategories = false);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingCategories = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      final newItem = TodoItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: widget.userId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        priority: _selectedPriority,
        category: _selectedCategory,
        isCompleted: false,
        createdAt: DateTime.now().toIso8601String(),
      );
      Navigator.pop(context, newItem);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Добавить задачу')),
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
                initialValue: _selectedPriority,
                decoration: const InputDecoration(
                  labelText: 'Приоритет',
                  border: OutlineInputBorder(),
                ),
                items: _priorities.map((p) {
                  return DropdownMenuItem(value: p, child: Text(p));
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedPriority = val);
                  }
                },
              ),
              const SizedBox(height: 16),
              _isLoadingCategories
                  ? const LinearProgressIndicator()
                  : DropdownButtonFormField<String>(
                      initialValue: _categories.contains(_selectedCategory)
                          ? _selectedCategory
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
                          setState(() => _selectedCategory = val);
                        }
                      },
                    ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Отмена'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _submit,
                      child: const Text('Сохранить'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
