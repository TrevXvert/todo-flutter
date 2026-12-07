class CategoryItem {
  final String id;
  final String userId;
  final String name;
  final int colorValue;

  const CategoryItem({
    required this.id,
    required this.userId,
    required this.name,
    this.colorValue = 0xFF3F51B5,
  });

  CategoryItem copyWith({
    String? id,
    String? userId,
    String? name,
    int? colorValue,
  }) {
    return CategoryItem(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (int.tryParse(id) != null && int.parse(id) > 0) 'id': int.parse(id),
      'user_id': int.tryParse(userId) ?? 0,
      'name': name,
      'color_value': colorValue,
    };
  }

  factory CategoryItem.fromMap(Map<String, dynamic> map) {
    return CategoryItem(
      id: map['id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      colorValue: (map['color_value'] as int?) ?? 0xFF3F51B5,
    );
  }
}
