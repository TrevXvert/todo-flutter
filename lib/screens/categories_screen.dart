import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/category_item.dart';
import '../providers/todo_provider.dart';
import '../widgets/confirm_delete_dialog.dart';

class CategoriesScreen extends StatefulWidget {
  final String userId;

  const CategoriesScreen({super.key, required this.userId});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  static const List<int> _paletteColors = [
    0xFF3F51B5, // Индиго
    0xFF00796B, // Бирюзовый
    0xFFE65100, // Оранжевый
    0xFF7B1FA2, // Фиолетовый
    0xFF2E7D32, // Зелёный
    0xFFC62828, // Красный
    0xFF0288D1, // Голубой
    0xFFF9A825, // Жёлтый
    0xFF5D4037, // Коричневый
    0xFF455A64, // Серо-синий
  ];

  final TextEditingController _nameController = TextEditingController();
  int _selectedColorValue = _paletteColors.first;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String? _validateCategoryName(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Введите название категории';
    if (text.length < 2) return 'Минимум 2 символа';
    if (text.length > 30) return 'Максимум 30 символов';
    if (text.toLowerCase() == 'все') return 'Название «Все» зарезервировано';
    return null;
  }

  Future<void> _createCategory() async {
    final error = _validateCategoryName(_nameController.text);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await context.read<TodoProvider>().addCategory(
        name: _nameController.text.trim(),
        colorValue: _selectedColorValue,
      );
      if (!mounted) return;
      _nameController.clear();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Категория добавлена')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _editCategoryDialog(CategoryItem category) async {
    final editController = TextEditingController(text: category.name);
    int pickedColor = category.colorValue;
    String? localError;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Редактировать категорию'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: editController,
                      decoration: InputDecoration(
                        labelText: 'Название категории',
                        errorText: localError,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Цвет категории',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    _ColorPaletteRow(
                      colors: _paletteColors,
                      selectedColor: pickedColor,
                      onSelect: (c) => setDialogState(() => pickedColor = c),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Отмена'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final err = _validateCategoryName(editController.text);
                    if (err != null) {
                      setDialogState(() => localError = err);
                      return;
                    }

                    final newName = editController.text.trim();
                    Navigator.pop(dialogContext);

                    try {
                      final updated = category.copyWith(
                        name: newName,
                        colorValue: pickedColor,
                      );
                      await context.read<TodoProvider>().renameCategory(
                        category: category,
                        newName: newName,
                      );
                      // Если цвет тоже поменялся, обновим через БД отдельно при необходимости
                      if (updated.colorValue != category.colorValue &&
                          mounted) {
                        await context.read<TodoProvider>().loadData(
                          userId: widget.userId,
                        );
                      }
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Категория обновлена')),
                      );
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(e.toString()),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  child: const Text('Сохранить'),
                ),
              ],
            );
          },
        );
      },
    );

    editController.dispose();
  }

  Future<void> _deleteCategory(CategoryItem category) async {
    final confirmed = await showConfirmDeleteDialog(
      context: context,
      itemTitle: category.name,
      entityName: 'категорию',
    );
    if (!confirmed || !mounted) return;

    try {
      await context.read<TodoProvider>().deleteCategory(category);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Категория «${category.name}» удалена')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TodoProvider>();
    final categories = provider.categories;

    return Scaffold(
      appBar: AppBar(title: const Text('Категории')),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Новая категория',
                            hintText: 'Например: Спорт',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: _isSubmitting ? null : _createCategory,
                        icon: const Icon(Icons.add),
                        label: const Text('Добавить'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Выберите цвет:',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  _ColorPaletteRow(
                    colors: _paletteColors,
                    selectedColor: _selectedColorValue,
                    onSelect: (c) => setState(() => _selectedColorValue = c),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: categories.isEmpty
                ? const Center(child: Text('Категорий пока нет'))
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: categories.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final cat = categories[index];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Color(cat.colorValue),
                            radius: 14,
                          ),
                          title: Text(
                            cat.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Изменить',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => _editCategoryDialog(cat),
                              ),
                              IconButton(
                                tooltip: 'Удалить',
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                                onPressed: categories.length <= 1
                                    ? null
                                    : () => _deleteCategory(cat),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _ColorPaletteRow extends StatelessWidget {
  final List<int> colors;
  final int selectedColor;
  final ValueChanged<int> onSelect;

  const _ColorPaletteRow({
    required this.colors,
    required this.selectedColor,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: colors.map((colorValue) {
        final isSelected = colorValue == selectedColor;
        return GestureDetector(
          onTap: () => onSelect(colorValue),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Color(colorValue),
              shape: BoxShape.circle,
              border: isSelected
                  ? Border.all(
                      color: Theme.of(context).colorScheme.onSurface,
                      width: 2.5,
                    )
                  : null,
            ),
            child: isSelected
                ? const Icon(Icons.check, color: Colors.white, size: 18)
                : null,
          ),
        );
      }).toList(),
    );
  }
}
