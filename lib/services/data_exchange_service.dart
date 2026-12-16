import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../models/category_item.dart';
import '../models/todo_item.dart';

class DataExchangeService {
  static Uint8List createJson({
    required List<TodoItem> todos,
    required List<CategoryItem> categories,
  }) {
    final data = <String, dynamic>{
      'app': 'Shurin TodoList',
      'formatVersion': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'categories': categories
          .map((category) => {
                'name': category.name,
                'colorValue': category.colorValue,
              })
          .toList(),
      'todos': todos
          .map((todo) => {
                'title': todo.title,
                'description': todo.description,
                'priority': todo.priority,
                'category': todo.category,
                'isCompleted': todo.isCompleted,
                'createdAt': todo.createdAt,
              })
          .toList(),
    };
    return Uint8List.fromList(utf8.encode(
      const JsonEncoder.withIndent('  ').convert(data),
    ));
  }

  static Future<String?> saveJson(Uint8List bytes) {
    return FilePicker.platform.saveFile(
      dialogTitle: 'Сохранить резервную копию',
      fileName: 'shurin_todolist_${DateTime.now().millisecondsSinceEpoch}.json',
      type: FileType.custom,
      allowedExtensions: ['json'],
      bytes: bytes,
    );
  }

  static Future<Map<String, dynamic>?> pickJson() async {
    final result = await FilePicker.platform.pickFiles(
      dialogTitle: 'Выберите JSON-файл',
      type: FileType.custom,
      allowedExtensions: ['json'],
      allowMultiple: false,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;

    final file = result.files.single;
    final bytes = file.bytes;
    if (bytes == null) {
      throw Exception('Не удалось прочитать выбранный файл.');
    }

    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Неверная структура JSON-файла.');
    }
    if (decoded['formatVersion'] != 1 ||
        decoded['todos'] is! List ||
        decoded['categories'] is! List) {
      throw const FormatException('Формат файла не поддерживается.');
    }

    // Validate the full file before touching the database.
    for (final item in decoded['categories'] as List) {
      if (item is! Map || item['name'] is! String) {
        throw const FormatException('Некорректная категория в JSON.');
      }
    }
    for (final item in decoded['todos'] as List) {
      if (item is! Map || item['title'] is! String ||
          (item['title'] as String).trim().isEmpty) {
        throw const FormatException('Некорректная задача в JSON.');
      }
    }
    return decoded;
  }
}
