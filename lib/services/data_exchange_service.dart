import 'dart:convert';
import 'dart:io';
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
          .map(
            (category) => {
              'name': category.name,
              'colorValue': category.colorValue,
            },
          )
          .toList(),
      'todos': todos
          .map(
            (todo) => {
              'title': todo.title,
              'description': todo.description,
              'priority': todo.priority,
              'category': todo.category,
              'isCompleted': todo.isCompleted,
              'createdAt': todo.createdAt,
            },
          )
          .toList(),
    };
    return Uint8List.fromList(
      utf8.encode(const JsonEncoder.withIndent('  ').convert(data)),
    );
  }

  /// Сохраняет файл через системный диалог.
  /// На Android/iOS file_picker сам записывает bytes, а на Windows/Linux/macOS
  /// только возвращает выбранный путь — поэтому файл пишем вручную.
  static Future<String?> saveBytes({
    required Uint8List bytes,
    required String dialogTitle,
    required String fileName,
    required String extension,
  }) async {
    final path = await FilePicker.platform.saveFile(
      dialogTitle: dialogTitle,
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: [extension],
      bytes: bytes,
    );
    if (path == null) return null;

    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      var target = path;
      if (!target.toLowerCase().endsWith('.$extension')) {
        target = '$target.$extension';
      }
      await File(target).writeAsBytes(bytes, flush: true);
      return target;
    }
    return path;
  }

  static Future<String?> saveJson(Uint8List bytes) {
    return saveBytes(
      bytes: bytes,
      dialogTitle: 'Сохранить резервную копию',
      fileName: 'shurin_todolist_${DateTime.now().millisecondsSinceEpoch}.json',
      extension: 'json',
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

    // Редакторы под Windows часто добавляют BOM — jsonDecode на нём падает.
    var text = utf8.decode(bytes, allowMalformed: true);
    if (text.startsWith('\uFEFF')) text = text.substring(1);

    final dynamic decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      throw const FormatException('Файл не является корректным JSON.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Неверная структура JSON-файла.');
    }
    if (decoded['formatVersion'] != 1 ||
        decoded['todos'] is! List ||
        decoded['categories'] is! List) {
      throw const FormatException('Формат файла не поддерживается.');
    }

    for (final item in decoded['categories'] as List) {
      if (item is! Map ||
          item['name'] is! String ||
          (item['name'] as String).trim().isEmpty) {
        throw const FormatException('Некорректная категория в JSON.');
      }
    }
    for (final item in decoded['todos'] as List) {
      if (item is! Map ||
          item['title'] is! String ||
          (item['title'] as String).trim().isEmpty) {
        throw const FormatException('Некорректная задача в JSON.');
      }
    }
    return decoded;
  }
}
