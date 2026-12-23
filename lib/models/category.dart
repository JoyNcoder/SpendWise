class Category {
  final int? id;
  final String name;
  final String emoji;
  final int slotIndex;

  const Category({
    this.id,
    required this.name,
    required this.emoji,
    required this.slotIndex,
  });

  /// Built-ins sit in slots 0-10 and can swap places. The user's own sit in
  /// 11-13: they stay put, but can be deleted.
  bool get isCustom => slotIndex >= 11;

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'emoji': emoji,
    'slot_index': slotIndex,
  };

  factory Category.fromMap(Map<String, Object?> m) => Category(
    id: m['id'] as int?,
    name: m['name'] as String,
    emoji: m['emoji'] as String,
    slotIndex: m['slot_index'] as int,
  );
}

/// How expenses of a deleted category are shown. The saved name is never
/// changed, so these are for display only and can't be picked for new ones.
const customName = 'Custom';
const customEmoji = '❓';

/// [name] if that category still exists, otherwise "Custom".
String shownName(String name, Iterable<Category> categories) =>
    categories.any((c) => c.name == name) ? name : customName;

/// Slots 0-2 top row, 3-6 left column, 7-10 right column (10 = bottom-right).
/// Slots 11-13 (bottom row) are reserved for user-made categories later.
const defaultCategories = [
  Category(name: 'Food', emoji: '🍛', slotIndex: 0),
  Category(name: 'Snacks', emoji: '🍪', slotIndex: 1),
  Category(name: 'Travel', emoji: '🚌', slotIndex: 2),
  Category(name: 'Shopping', emoji: '👕', slotIndex: 3),
  Category(name: 'Bills', emoji: '🧾', slotIndex: 4),
  Category(name: 'Health', emoji: '💊', slotIndex: 5),
  Category(name: 'Fun', emoji: '🎮', slotIndex: 6),
  Category(name: 'Study', emoji: '📚', slotIndex: 7),
  Category(name: 'Gifts', emoji: '🎁', slotIndex: 8),
  Category(name: 'Groceries', emoji: '🍞', slotIndex: 9),
  Category(name: 'Others', emoji: '📦', slotIndex: 10),
];