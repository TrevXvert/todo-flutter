import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/todo_item.dart';
import '../providers/todo_provider.dart';

/// Local QR sharing: the QR contains task data itself. No server or internet needed.
class QrTaskScreen extends StatelessWidget {
  final TodoItem todo;

  const QrTaskScreen({super.key, required this.todo});

  /// Безопасный лимит данных: QR версии 40 с коррекцией M вмещает ~2331 байт.
  static const int _maxQrBytes = 1800;

  String _encode(String description) => jsonEncode({
    'app': 'shurin_todolist',
    'type': 'todo',
    'version': 1,
    'todo': {
      'title': todo.title,
      'description': description,
      'priority': todo.priority,
      'category': todo.category,
      'isCompleted': todo.isCompleted,
      'createdAt': todo.createdAt,
    },
  });

  /// Возвращает (payload, описаниеОбрезано). payload == null, если не помещается даже без описания.
  (String?, bool) _buildPayload() {
    var runes = todo.description.runes.toList();
    var payload = _encode(todo.description);
    var truncated = false;
    while (utf8.encode(payload).length > _maxQrBytes) {
      if (runes.isEmpty) return (null, truncated);
      truncated = true;
      runes = runes.sublist(0, runes.length - (runes.length ~/ 10 + 1));
      payload = _encode(String.fromCharCodes(runes));
    }
    return (payload, truncated);
  }

  @override
  Widget build(BuildContext context) {
    final (payload, truncated) = _buildPayload();
    return Scaffold(
      appBar: AppBar(title: const Text('QR-код задачи')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                todo.title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 20),
              if (payload == null)
                const Text(
                  'Задача слишком большая для QR-кода. Сократите название.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.red),
                )
              else
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.white,
                  child: QrImageView(
                    data: payload,
                    version: QrVersions.auto,
                    size: 260,
                    backgroundColor: Colors.white,
                    errorCorrectionLevel: QrErrorCorrectLevel.M,
                  ),
                ),
              if (truncated) ...[
                const SizedBox(height: 12),
                const Text(
                  'Описание слишком длинное и было сокращено, чтобы поместиться в QR.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.orange),
                ),
              ],
              const SizedBox(height: 16),
              const Text(
                'Покажите этот QR-код другому пользователю Shurin TodoList. '
                'Данные задачи находятся внутри кода — интернет не нужен.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class QrTaskScannerScreen extends StatefulWidget {
  const QrTaskScannerScreen({super.key});

  @override
  State<QrTaskScannerScreen> createState() => _QrTaskScannerScreenState();
}

class _QrTaskScannerScreenState extends State<QrTaskScannerScreen> {
  bool _processing = false;
  String? _lastRejected;

  static bool get _scannerSupported =>
      Platform.isAndroid || Platform.isIOS || Platform.isMacOS;

  /// Камера продолжает видеть тот же код — не переспрашиваем сразу после отмены/ошибки.
  void _rejected(String raw) {
    _lastRejected = raw;
    Future.delayed(const Duration(seconds: 3), () {
      if (_lastRejected == raw) _lastRejected = null;
    });
  }

  Future<void> _handleCode(String raw) async {
    if (_processing || raw == _lastRejected) return;
    setState(() => _processing = true);

    try {
      final Object? decoded;
      try {
        decoded = jsonDecode(raw);
      } on FormatException {
        throw const FormatException('Это не QR-код задачи Shurin TodoList.');
      }
      if (decoded is! Map ||
          decoded['app'] != 'shurin_todolist' ||
          decoded['type'] != 'todo' ||
          decoded['version'] != 1 ||
          decoded['todo'] is! Map) {
        throw const FormatException('Это не QR-код задачи Shurin TodoList.');
      }

      final data = Map<String, dynamic>.from(decoded['todo'] as Map);
      final title = (data['title'] ?? '').toString().trim();
      if (title.isEmpty)
        throw const FormatException('В QR нет названия задачи.');

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Импортировать задачу?'),
          content: Text(
            '«$title»\nКатегория: ${data['category'] ?? 'Без категории'}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Импортировать'),
            ),
          ],
        ),
      );

      if (confirmed == true && mounted) {
        final provider = context.read<TodoProvider>();
        final userId = provider.userId;
        if (userId == null || userId.isEmpty) {
          throw Exception('Не удалось определить текущего пользователя.');
        }

        // Категория из QR может отсутствовать у получателя — подбираем или создаём.
        var category = (data['category'] ?? '').toString().trim();
        if (category.isEmpty) {
          category = provider.categories.isNotEmpty
              ? provider.categories.first.name
              : 'Личное';
        }
        final existing = provider.categories.where(
          (c) => c.name.toLowerCase() == category.toLowerCase(),
        );
        if (existing.isNotEmpty) {
          category = existing.first.name;
        } else {
          await provider.addCategory(name: category);
        }

        await provider.addTodo(
          TodoItem(
            id: '',
            userId: userId,
            title: title,
            description: (data['description'] ?? '').toString(),
            priority: TodoItem.normalizePriority(data['priority']),
            category: category,
            isCompleted: data['isCompleted'] == true,
            createdAt: (data['createdAt'] ?? DateTime.now().toIso8601String())
                .toString(),
          ),
        );

        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Задача добавлена')));
          Navigator.pop(context);
        }
      } else if (mounted) {
        _rejected(raw);
        setState(() => _processing = false);
      }
    } catch (e) {
      _rejected(raw);
      if (mounted) {
        setState(() => _processing = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Ошибка QR: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_scannerSupported) {
      return Scaffold(
        appBar: AppBar(title: const Text('Сканировать задачу')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Сканирование QR-кодов камерой доступно на Android, iOS и macOS. '
              'На этой платформе используйте импорт JSON.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Сканировать задачу')),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (capture) {
              String? value;
              for (final barcode in capture.barcodes) {
                if (barcode.rawValue != null && barcode.rawValue!.isNotEmpty) {
                  value = barcode.rawValue;
                  break;
                }
              }
              if (value != null) _handleCode(value);
            },
          ),
          if (_processing) const Center(child: CircularProgressIndicator()),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              color: Colors.black54,
              padding: const EdgeInsets.all(16),
              child: const Text(
                'Наведите камеру на QR-код задачи',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
