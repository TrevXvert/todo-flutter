import 'package:flutter/material.dart';

import '../utils/todo_filter_helper.dart';

class AppSettings {
  AppSettings._();

  static final ValueNotifier<ThemeMode> themeMode = ValueNotifier<ThemeMode>(
    ThemeMode.system,
  );

  static final ValueNotifier<TaskSortOption> defaultSort =
      ValueNotifier<TaskSortOption>(TaskSortOption.newest);

  static final ValueNotifier<bool> showCompletedByDefault = ValueNotifier<bool>(
    true,
  );
}
