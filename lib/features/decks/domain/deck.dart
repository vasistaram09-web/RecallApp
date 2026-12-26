/// Immutable domain entity representing a flashcard deck.
class Deck {
  const Deck({
    required this.id,
    required this.name,
    required this.description,
    required this.color,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final String description;

  /// ARGB color integer (e.g., `0xFF17B8A6`).
  final int color;
  final DateTime createdAt;
  final DateTime updatedAt;

  Deck copyWith({
    int? id,
    String? name,
    String? description,
    int? color,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Deck(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      color: color ?? this.color,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Deck &&
        other.id == id &&
        other.name == name &&
        other.description == description &&
        other.color == color &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode =>
      Object.hash(id, name, description, color, createdAt, updatedAt);
}
