import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/category_item.dart';
import '../models/todo_item.dart';

class DatabaseExceptionApp implements Exception {
  final String message;
  DatabaseExceptionApp(this.message);

  @override
  String toString() => message;
}

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  DatabaseHelper._init();

  static Database? _database;

  static const _defaultCategories = [
    {'name': 'Учёба', 'color_value': 0xFF3F51B5},
    {'name': 'Работа', 'color_value': 0xFF00796B},
    {'name': 'Дом', 'color_value': 0xFFE65100},
    {'name': 'Личное', 'color_value': 0xFF7B1FA2},
    {'name': 'Здоровье', 'color_value': 0xFF2E7D32},
  ];

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('todo_app.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    try {
      final dbPath = await getDatabasesPath();
      final path = join(dbPath, fileName);

      return await openDatabase(
        path,
        version: 2,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _createDB,
        onUpgrade: _onUpgrade,
      );
    } catch (e) {
      throw DatabaseExceptionApp('Не удалось открыть базу данных: $e');
    }
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        color_value INTEGER NOT NULL DEFAULT 4282339765,
        UNIQUE(user_id, name),
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE todos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        category TEXT,
        priority TEXT,
        is_completed INTEGER NOT NULL DEFAULT 0,
        user_id INTEGER NOT NULL,
        description TEXT,
        created_at TEXT,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS categories (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id INTEGER NOT NULL,
          name TEXT NOT NULL,
          color_value INTEGER NOT NULL DEFAULT 4282339765,
          UNIQUE(user_id, name),
          FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
        )
      ''');
    }
  }

  Future<void> _seedDefaultCategoriesIfEmpty(Database db, int userId) async {
    final existing = await db.query(
      'categories',
      columns: ['id'],
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    if (existing.isNotEmpty) return;

    for (final cat in _defaultCategories) {
      await db.insert('categories', {
        'user_id': userId,
        'name': cat['name'],
        'color_value': cat['color_value'],
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  // --- ПОЛЬЗОВАТЕЛИ ---

  Future<bool> registerUser(String name, String password) async {
    try {
      final db = await database;
      final existing = await db.query(
        'users',
        columns: ['id'],
        where: 'name = ?',
        whereArgs: [name],
      );
      if (existing.isNotEmpty) {
        return false;
      }

      final userId = await db.insert('users', {
        'name': name,
        'password': password,
      }, conflictAlgorithm: ConflictAlgorithm.abort);
      if (userId > 0) {
        await _seedDefaultCategoriesIfEmpty(db, userId);
        return true;
      }
      return false;
    } catch (e) {
      throw DatabaseExceptionApp('Ошибка регистрации пользователя: $e');
    }
  }

  Future loginUser(String name, String password) async {
    try {
      final db = await database;
      final rows = await db.query(
        'users',
        columns: ['id', 'name'],
        where: 'name = ? AND password = ?',
        whereArgs: [name, password],
      );
      if (rows.isNotEmpty) {
        final userId = rows.first['id'] as int;
        await _seedDefaultCategoriesIfEmpty(db, userId);
        return {'id': userId, 'name': rows.first['name']};
      }
      return null;
    } catch (e) {
      throw DatabaseExceptionApp('Ошибка при входе в систему: $e');
    }
  }

  // --- КАТЕГОРИИ (Create, Read, Update) ---

  Future<List<CategoryItem>> getCategoriesByUser(String userId) async {
    try {
      final db = await database;
      final uid = int.tryParse(userId) ?? 0;
      await _seedDefaultCategoriesIfEmpty(db, uid);

      final rows = await db.query(
        'categories',
        where: 'user_id = ?',
        whereArgs: [uid],
        orderBy: 'name COLLATE NOCASE ASC',
      );

      return rows.map((row) => CategoryItem.fromMap(row)).toList();
    } catch (e) {
      throw DatabaseExceptionApp('Не удалось загрузить категории: $e');
    }
  }

  Future<CategoryItem> addCategory({
    required String userId,
    required String name,
    int colorValue = 0xFF3F51B5,
  }) async {
    try {
      final db = await database;
      final uid = int.tryParse(userId) ?? 0;
      final cleanName = name.trim();

      final duplicate = await db.query(
        'categories',
        columns: ['id'],
        where: 'user_id = ? AND LOWER(name) = LOWER(?)',
        whereArgs: [uid, cleanName],
      );
      if (duplicate.isNotEmpty) {
        throw DatabaseExceptionApp('Категория «$cleanName» уже существует');
      }

      final id = await db.insert('categories', {
        'user_id': uid,
        'name': cleanName,
        'color_value': colorValue,
      }, conflictAlgorithm: ConflictAlgorithm.abort);

      return CategoryItem(
        id: id.toString(),
        userId: userId,
        name: cleanName,
        colorValue: colorValue,
      );
    } on DatabaseExceptionApp {
      rethrow;
    } catch (e) {
      throw DatabaseExceptionApp('Не удалось создать категорию: $e');
    }
  }

  Future<void> updateCategory({
    required CategoryItem updatedCategory,
    required String oldName,
  }) async {
    try {
      final db = await database;
      final uid = int.tryParse(updatedCategory.userId) ?? 0;
      final cid = int.tryParse(updatedCategory.id) ?? 0;
      final newName = updatedCategory.name.trim();

      final duplicate = await db.query(
        'categories',
        columns: ['id'],
        where: 'user_id = ? AND LOWER(name) = LOWER(?) AND id != ?',
        whereArgs: [uid, newName, cid],
      );
      if (duplicate.isNotEmpty) {
        throw DatabaseExceptionApp('Категория «$newName» уже существует');
      }

      await db.transaction((txn) async {
        await txn.update(
          'categories',
          {'name': newName, 'color_value': updatedCategory.colorValue},
          where: 'id = ? AND user_id = ?',
          whereArgs: [cid, uid],
        );

        if (oldName != newName) {
          await txn.update(
            'todos',
            {'category': newName},
            where: 'user_id = ? AND category = ?',
            whereArgs: [uid, oldName],
          );
        }
      });
    } on DatabaseExceptionApp {
      rethrow;
    } catch (e) {
      throw DatabaseExceptionApp('Не удалось обновить категорию: $e');
    }
  }

  Future<void> deleteCategory({
    required String userId,
    required String categoryId,
    required String categoryName,
  }) async {
    try {
      final db = await database;
      final uid = int.tryParse(userId) ?? 0;
      final cid = int.tryParse(categoryId) ?? 0;

      await db.transaction((txn) async {
        final remaining = await txn.query(
          'categories',
          where: 'user_id = ? AND id != ?',
          whereArgs: [uid, cid],
          orderBy: 'name COLLATE NOCASE ASC',
        );

        if (remaining.isEmpty) {
          throw DatabaseExceptionApp('Нельзя удалить единственную категорию');
        }

        final fallbackName = remaining.first['name']?.toString() ?? 'Личное';

        await txn.update(
          'todos',
          {'category': fallbackName},
          where: 'user_id = ? AND category = ?',
          whereArgs: [uid, categoryName],
        );

        await txn.delete(
          'categories',
          where: 'id = ? AND user_id = ?',
          whereArgs: [cid, uid],
        );
      });
    } on DatabaseExceptionApp {
      rethrow;
    } catch (e) {
      throw DatabaseExceptionApp('Не удалось удалить категорию: $e');
    }
  }

  // --- ЗАДАЧИ (TODOS) ---

  Future<List<TodoItem>> getTodosByUser(String userId) async {
    try {
      final db = await database;
      final rows = await db.query(
        'todos',
        where: 'user_id = ?',
        whereArgs: [int.tryParse(userId) ?? 0],
        orderBy: 'id DESC',
      );

      return rows
          .map(
            (row) => TodoItem(
              id: row['id'].toString(),
              title: row['title']?.toString() ?? '',
              category: row['category']?.toString() ?? '',
              priority: row['priority']?.toString() ?? '',
              isCompleted: (row['is_completed'] as int?) == 1,
              userId: row['user_id'].toString(),
              description: row['description']?.toString() ?? '',
              createdAt: row['created_at']?.toString() ?? '',
            ),
          )
          .toList();
    } catch (e) {
      throw DatabaseExceptionApp('Не удалось загрузить задачи: $e');
    }
  }

  Future<void> addTodo(TodoItem item) async {
    try {
      final db = await database;
      await db.insert('todos', {
        'title': item.title,
        'category': item.category,
        'priority': item.priority,
        'is_completed': item.isCompleted ? 1 : 0,
        'user_id': int.tryParse(item.userId) ?? 0,
        'description': item.description,
        'created_at': item.createdAt.isNotEmpty
            ? item.createdAt
            : DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw DatabaseExceptionApp('Не удалось добавить задачу: $e');
    }
  }

  Future<void> updateTodo(TodoItem item) async {
    try {
      final db = await database;
      await db.update(
        'todos',
        {
          'title': item.title,
          'category': item.category,
          'priority': item.priority,
          'is_completed': item.isCompleted ? 1 : 0,
          'description': item.description,
        },
        where: 'id = ?',
        whereArgs: [int.tryParse(item.id) ?? 0],
      );
    } catch (e) {
      throw DatabaseExceptionApp('Не удалось обновить задачу: $e');
    }
  }

  Future<void> deleteTodo(String id) async {
    try {
      final db = await database;
      await db.delete(
        'todos',
        where: 'id = ?',
        whereArgs: [int.tryParse(id) ?? 0],
      );
    } catch (e) {
      throw DatabaseExceptionApp('Не удалось удалить задачу: $e');
    }
  }

  /// Imports a backup into the currently signed-in user's local database.
  /// Existing categories are kept; missing categories are created. Tasks are
  /// appended with fresh database IDs and the current user's ID.
  Future<int> importBackup({
    required String userId,
    required List<dynamic> categories,
    required List<dynamic> todos,
  }) async {
    final uid = int.tryParse(userId);
    if (uid == null || uid <= 0) {
      throw DatabaseExceptionApp('Не удалось определить пользователя.');
    }

    try {
      final db = await database;
      var importedCount = 0;
      await db.transaction((txn) async {
        final known = <String>{};
        final existingRows = await txn.query(
          'categories',
          columns: ['name'],
          where: 'user_id = ?',
          whereArgs: [uid],
        );
        for (final row in existingRows) {
          known.add(row['name'].toString().toLowerCase());
        }

        for (final raw in categories) {
          final item = Map<String, dynamic>.from(raw as Map);
          final name = (item['name'] as String).trim();
          if (name.isEmpty || known.contains(name.toLowerCase())) continue;
          final rawColor = item['colorValue'];
          final color =
              rawColor is int && rawColor >= 0 && rawColor <= 0xFFFFFFFF
              ? rawColor
              : 0xFF3F51B5;
          await txn.insert('categories', {
            'user_id': uid,
            'name': name,
            'color_value': color,
          });
          known.add(name.toLowerCase());
        }

        for (final raw in todos) {
          final item = Map<String, dynamic>.from(raw as Map);
          final title = (item['title'] as String).trim();
          if (title.isEmpty) continue;
          var category = (item['category'] ?? 'Личное').toString().trim();
          if (category.isEmpty) category = 'Личное';
          if (!known.contains(category.toLowerCase())) {
            await txn.insert('categories', {
              'user_id': uid,
              'name': category,
              'color_value': 0xFF3F51B5,
            });
            known.add(category.toLowerCase());
          }

          await txn.insert('todos', {
            'title': title,
            'description': (item['description'] ?? '').toString(),
            'priority': TodoItem.normalizePriority(item['priority']),
            'category': category,
            'is_completed': item['isCompleted'] == true ? 1 : 0,
            'user_id': uid,
            'created_at': (item['createdAt'] ?? '').toString().isNotEmpty
                ? item['createdAt'].toString()
                : DateTime.now().toIso8601String(),
          });
          importedCount++;
        }
      });
      return importedCount;
    } catch (e) {
      if (e is DatabaseExceptionApp) rethrow;
      throw DatabaseExceptionApp(
        'Не удалось импортировать резервную копию: $e',
      );
    }
  }
}
