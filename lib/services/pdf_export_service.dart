import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/category_item.dart';
import '../models/todo_item.dart';

class PdfExportService {
  static Future<Uint8List> buildTodosPdf({
    required List<TodoItem> todos,
    required List<CategoryItem> categories,
  }) async {
    final regular = pw.Font.ttf(
      await rootBundle.load('assets/fonts/DejaVuSans.ttf'),
    );
    final bold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf'),
    );

    final document = pw.Document(
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );

    final completed = todos.where((todo) => todo.isCompleted).length;
    final categoryColors = {
      for (final category in categories)
        category.name: PdfColor.fromInt(category.colorValue),
    };

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Text(
            'Ежедневник дел',
            style: pw.TextStyle(font: bold, fontSize: 22),
          ),
          pw.SizedBox(height: 5),
          pw.Text('Экспортировано: ${DateTime.now().toLocal()}'),
          pw.SizedBox(height: 16),
          pw.Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              _stat('Всего задач', todos.length.toString(), bold),
              _stat('Выполнено', completed.toString(), bold),
              _stat('Активно', (todos.length - completed).toString(), bold),
              _stat('Категорий', categories.length.toString(), bold),
            ],
          ),
          pw.SizedBox(height: 20),
          if (todos.isEmpty)
            pw.Text('Задач пока нет.')
          else
            pw.TableHelper.fromTextArray(
              headers: ['Задача', 'Категория', 'Приоритет', 'Статус'],
              data: todos.map((todo) {
                return [
                  '${todo.title}${todo.description.isEmpty ? '' : '\n${todo.description}'}',
                  todo.category,
                  todo.priority,
                  todo.isCompleted ? 'Выполнена' : 'Активна',
                ];
              }).toList(),
              headerStyle: pw.TextStyle(font: bold, fontSize: 9),
              cellStyle: const pw.TextStyle(fontSize: 8),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.grey300,
              ),
              cellPadding: const pw.EdgeInsets.all(6),
              border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.center,
                3: pw.Alignment.center,
              },
            ),
          pw.SizedBox(height: 18),
          pw.Text('Категории', style: pw.TextStyle(font: bold, fontSize: 13)),
          pw.SizedBox(height: 6),
          pw.Wrap(
            spacing: 12,
            runSpacing: 8,
            children: categories.map((category) {
              final color = categoryColors[category.name] ?? PdfColors.grey;
              return pw.Row(
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  pw.Container(width: 9, height: 9, color: color),
                  pw.SizedBox(width: 5),
                  pw.Text(
                    category.name,
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
    return document.save();
  }

  static pw.Widget _stat(String label, String value, pw.Font bold) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(value, style: pw.TextStyle(font: bold, fontSize: 14)),
          pw.Text(label, style: const pw.TextStyle(fontSize: 8)),
        ],
      ),
    );
  }
}
