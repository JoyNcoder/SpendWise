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