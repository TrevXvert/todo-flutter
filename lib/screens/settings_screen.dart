import 'package:flutter/material.dart';

import '../services/app_settings.dart';
import '../services/database_helper.dart';
import '../utils/todo_filter_helper.dart';
import '../widgets/confirm_delete_dialog.dart';
import 'categories_screen.dart';
import 'data_exchange_screen.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  final String? userId;

  const SettingsScreen({super.key, this.userId});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isClearing = false;

  void _logout(BuildContext context) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _clearCompletedTodos() async {
    final uid = widget.userId;
    if (uid == null || uid.isEmpty) return;

    final confirmed = await showConfirmDeleteDialog(
      context: context,
      itemTitle: 'все выполненные задачи',
      entityName: '',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isClearing = true);
    try {
      final todos = await DatabaseHelper.instance.getTodosByUser(uid);
      final completed = todos.where((t) => t.isCompleted).toList();
      for (final item in completed) {
        await DatabaseHelper.instance.deleteTodo(item.id);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            completed.isEmpty
                ? 'Выполненных задач нет'
                : 'Удалено выполненных задач: ${completed.length}',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) {
        setState(() => _isClearing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Настройки и о проекте')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Внешний вид и поведение списка
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.tune, color: Colors.indigo),
                      SizedBox(width: 8),
                      Text(
                        'Параметры приложения',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ValueListenableBuilder<ThemeMode>(
                    valueListenable: AppSettings.themeMode,
                    builder: (context, mode, _) {
                      return DropdownButtonFormField<ThemeMode>(
                        initialValue: mode,
                        decoration: const InputDecoration(
                          labelText: 'Тема оформления',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: ThemeMode.system,
                            child: Text('Системная'),
                          ),
                          DropdownMenuItem(
                            value: ThemeMode.light,
                            child: Text('Светлая'),
                          ),
                          DropdownMenuItem(
                            value: ThemeMode.dark,
                            child: Text('Тёмная'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            AppSettings.themeMode.value = val;
                          }
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  ValueListenableBuilder<TaskSortOption>(
                    valueListenable: AppSettings.defaultSort,
                    builder: (context, sortOption, _) {
                      return DropdownButtonFormField<TaskSortOption>(
                        initialValue: sortOption,
                        decoration: const InputDecoration(
                          labelText: 'Сортировка по умолчанию',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: TaskSortOption.values
                            .map(
                              (opt) => DropdownMenuItem(
                                value: opt,
                                child: Text(opt.label),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            AppSettings.defaultSort.value = val;
                          }
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  ValueListenableBuilder<bool>(
                    valueListenable: AppSettings.showCompletedByDefault,
                    builder: (context, showCompleted, _) {
                      return SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Показывать выполненные при входе'),
                        subtitle: const Text(
                          'Если выключить — по умолчанию откроются активные задачи',
                        ),
                        value: showCompleted,
                        onChanged: (val) {
                          AppSettings.showCompletedByDefault.value = val;
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          if (widget.userId != null && widget.userId!.isNotEmpty) ...[
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.category_outlined,
                      color: Colors.indigo,
                    ),
                    title: const Text('Управление категориями'),
                    subtitle: const Text(
                      'Создание и изменение категорий задач',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              CategoriesScreen(userId: widget.userId!),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(
                      Icons.import_export_outlined,
                      color: Colors.teal,
                    ),
                    title: const Text('Импорт и экспорт'),
                    subtitle: const Text(
                      'JSON, PDF и QR-код для скачивания',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const DataExchangeScreen(),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(
                      Icons.cleaning_services_outlined,
                      color: Colors.orange,
                    ),
                    title: const Text('Очистить выполненные задачи'),
                    subtitle: const Text(
                      'Удалить завершённые задачи из локальной базы',
                    ),
                    enabled: !_isClearing,
                    onTap: _clearCompletedTodos,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Предметная область и проблема
          const _InfoSectionCard(
            icon: Icons.work_outline,
            title: 'Предметная область и проблема',
            children: [
              Text(
                'Предметная область: персональное планирование задач и управление '
                'повседневной занятостью.',
              ),
              SizedBox(height: 8),
              Text(
                'Проблема: при ведении дел в разрозненных заметках или без '
                'структурирования задачи теряются, сложнее выделить приоритеты, '
                'отфильтровать нужные дела по категории или статусу и оценить '
                'реальный прогресс выполнения.',
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Пользовательские сценарии
          const _InfoSectionCard(
            icon: Icons.route_outlined,
            title: 'Основные пользовательские сценарии',
            children: [
              _BulletText(
                '1. Регистрация и вход в аккаунт: пользователь создаёт учётную '
                'запись или входит в систему, чтобы работать со своими задачами '
                'и категориями.',
              ),
              SizedBox(height: 6),
              _BulletText(
                '2. Создание, редактирование, отметка выполнения и удаление задач: '
                'пользователь добавляет задачу с приоритетом, категорией и '
                'описанием, меняет её данные, отмечает завершение или удаляет '
                'после подтверждения.',
              ),
              SizedBox(height: 6),
              _BulletText(
                '3. Поиск, фильтрация и сортировка: пользователь находит '
                'задачи по тексту, фильтрует по статусу и категории, сортирует '
                'список и видит активные параметры фильтрации.',
              ),
              SizedBox(height: 6),
              _BulletText(
                '4. Ведение категорий и анализ статистики: пользователь создаёт '
                'и переименовывает категории, а также просматривает прогресс '
                'выполнения задач на экране статистики.',
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Ограничения проекта
          const _InfoSectionCard(
            icon: Icons.info_outline,
            title: 'Основные ограничения проекта',
            children: [
              _BulletText(
                'Данные хранятся локально в базе SQLite на текущем устройстве '
                '(без облачной синхронизации между устройствами).',
              ),
              SizedBox(height: 6),
              _BulletText(
                'Приложение рассчитано на офлайн-работу и базовое личное '
                'планирование без push-уведомлений и совместного доступа к задачам.',
              ),
              SizedBox(height: 6),
              _BulletText(
                'Для полей ввода действуют ограничения длины (название задачи '
                'от 3 до 100 символов, описание до 500 символов, категория '
                'от 2 до 30 символов).',
              ),
            ],
          ),
          const SizedBox(height: 20),

          if (widget.userId != null && widget.userId!.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () => _logout(context),
              icon: const Icon(Icons.logout, color: Colors.red),
              label: const Text(
                'Выйти из аккаунта',
                style: TextStyle(color: Colors.red),
              ),
            ),
        ],
      ),
    );
  }
}

class _InfoSectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<Widget> children;

  const _InfoSectionCard({
    required this.icon,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Colors.indigo),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _BulletText extends StatelessWidget {
  final String text;

  const _BulletText(this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('•  ', style: TextStyle(fontWeight: FontWeight.bold)),
        Expanded(child: Text(text)),
      ],
    );
  }
}
