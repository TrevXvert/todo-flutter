import 'package:flutter/material.dart';

import '../models/todo_item.dart';

class StatsScreen extends StatelessWidget {
  final List<TodoItem> items;

  const StatsScreen({super.key, required this.items});

  Map<String, int> _countByCategory() {
    final map = <String, int>{};
    for (final item in items) {
      final key = item.category.trim().isEmpty
          ? 'Без категории'
          : item.category.trim();
      map[key] = (map[key] ?? 0) + 1;
    }
    return map;
  }

  Map<String, int> _countByPriority() {
    final map = <String, int>{'Высокий': 0, 'Средний': 0, 'Низкий': 0};
    for (final item in items) {
      final key = item.priority.trim().isEmpty
          ? 'Низкий'
          : item.priority.trim();
      map[key] = (map[key] ?? 0) + 1;
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final total = items.length;
    final completed = items.where((item) => item.isCompleted).length;
    final active = total - completed;
    final completionRate = total == 0 ? 0.0 : completed / total;

    final byCategory = _countByCategory();
    final byPriority = _countByPriority();

    return Scaffold(
      appBar: AppBar(title: const Text('Статистика задач')),
      body: total == 0
          ? const Center(
              child: Text(
                'Пока нет задач для расчёта статистики.\nДобавьте первую задачу на главном экране.',
                textAlign: TextAlign.center,
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Общий прогресс
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Общий прогресс',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${(completionRate * 100).round()}%',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.indigo,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        LinearProgressIndicator(
                          value: completionRate,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        const SizedBox(height: 8),
                        Text('Выполнено $completed из $total задач'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Счётчики
                Row(
                  children: [
                    Expanded(
                      child: _StatCounterCard(
                        label: 'Всего',
                        value: total.toString(),
                        color: Colors.indigo,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatCounterCard(
                        label: 'Активно',
                        value: active.toString(),
                        color: Colors.orange,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatCounterCard(
                        label: 'Готово',
                        value: completed.toString(),
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // По категориям
                const Text(
                  'Распределение по категориям',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...byCategory.entries.map(
                  (entry) => _BreakdownRow(
                    label: entry.key,
                    count: entry.value,
                    total: total,
                    barColor: Colors.indigo,
                  ),
                ),
                const SizedBox(height: 20),

                // По приоритетам
                const Text(
                  'Распределение по приоритетам',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...byPriority.entries.map(
                  (entry) => _BreakdownRow(
                    label: entry.key,
                    count: entry.value,
                    total: total,
                    barColor: entry.key == 'Высокий'
                        ? Colors.red
                        : entry.key == 'Средний'
                        ? Colors.amber.shade700
                        : Colors.teal,
                  ),
                ),
              ],
            ),
    );
  }
}

class _StatCounterCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatCounterCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final String label;
  final int count;
  final int total;
  final Color barColor;

  const _BreakdownRow({
    required this.label,
    required this.count,
    required this.total,
    required this.barColor,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : count / total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Text(label), Text('$count (${(ratio * 100).round()}%)')],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: ratio,
            color: barColor,
            backgroundColor: barColor.withValues(alpha: 0.15),
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
          ),
        ],
      ),
    );
  }
}
