class BookmarkList {
  final int id;
  final String name;

  const BookmarkList({required this.id, required this.name});

  factory BookmarkList.fromMap(Map<String, Object?> map) {
    return BookmarkList(
      id: map['id'] as int,
      name: map['name'] as String,
    );
  }
}
