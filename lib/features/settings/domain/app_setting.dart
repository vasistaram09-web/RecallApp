/// Immutable domain entity representing a persisted key-value app setting.
class AppSetting {
  const AppSetting({
    required this.id,
    required this.key,
    required this.value,
  });

  final int id;
  final String key;
  final String value;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppSetting &&
        other.id == id &&
        other.key == key &&
        other.value == value;
  }

  @override
  int get hashCode => Object.hash(id, key, value);
}
