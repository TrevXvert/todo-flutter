import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/todo_provider.dart';
import '../services/data_exchange_service.dart';
import '../services/pdf_export_service.dart';
import 'qr_task_screen.dart';

class DataExchangeScreen extends StatefulWidget {
  const DataExchangeScreen({super.key});

  @override
  State<DataExchangeScreen> createState() => _DataExchangeScreenState();
}

class _DataExchangeScreenState extends State<DataExchangeScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) _message('Ошибка: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String text, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? Colors.red : null,
      ),
    );
  }

  Future<void> _exportJson() => _run(() async {
    final provider = context.read<TodoProvider>();
    final bytes = DataExchangeService.createJson(
      todos: provider.todos,
      categories: provider.categories,
    );
    final path = await DataExchangeService.saveJson(bytes);
    if (path != null && mounted) _message('JSON-файл сохранён');
  });

  Future<void> _importJson() => _run(() async {
    final backup = await DataExchangeService.pickJson();
    if (backup == null || !mounted) return;
    final count = await context.read<TodoProvider>().importBackup(backup);
    if (mounted) _message('Импортировано задач: $count.');
  });

  Future<void> _exportPdf() => _run(() async {
    final provider = context.read<TodoProvider>();
    final bytes = await PdfExportService.buildTodosPdf(
      todos: provider.todos,
      categories: provider.categories,
    );
    final path = await DataExchangeService.saveBytes(
      bytes: bytes,
      dialogTitle: 'Сохранить PDF со списком задач',
      fileName: 'shurin_todos_${DateTime.now().millisecondsSinceEpoch}.pdf',
      extension: 'pdf',
    );
    if (path != null && mounted) _message('PDF сохранён');
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TodoProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Импорт и экспорт')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.file_download_outlined,
                    color: Colors.green,
                  ),
                  title: const Text('Экспорт JSON'),
                  subtitle: const Text('Сохранить задачи и категории в файл'),
                  enabled: !_busy,
                  onTap: _exportJson,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.file_upload_outlined,
                    color: Colors.blue,
                  ),
                  title: const Text('Импорт JSON'),
                  subtitle: const Text('Добавить задачи из резервной копии'),
                  enabled: !_busy,
                  onTap: _importJson,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
                  title: const Text('Экспорт PDF'),
                  subtitle: const Text('Сохранить список задач в PDF'),
                  enabled: !_busy,
                  onTap: _exportPdf,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.qr_code_scanner),
                  title: const Text('Сканировать QR задачи'),
                  subtitle: const Text(
                    'Импортировать задачу с другого устройства',
                  ),
                  enabled: !_busy,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const QrTaskScannerScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            ),
          const SizedBox(height: 16),
          Text(
            'Поделиться задачей через QR',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (provider.todos.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Пока нет задач для передачи.'),
              ),
            )
          else
            ...provider.todos.map(
              (todo) => Card(
                child: ListTile(
                  leading: const Icon(Icons.qr_code_2),
                  title: Text(todo.title),
                  subtitle: Text('${todo.category} • ${todo.priority}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => QrTaskScreen(todo: todo)),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          const Text(
            'QR-код содержит данные одной задачи. Передача работает без интернета и облачного хранилища.',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
