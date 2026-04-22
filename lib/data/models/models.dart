// Models
class Deck {
  final int? id;
  final String name;
  final String icon;
  final String color;
  final bool isPublic;
  final int sortOrder;
  final DateTime createdAt;
  int cardCount;
  int dueCount;
  int masteredCount;

  Deck({
    this.id,
    required this.name,
    this.icon = '📚',
    this.color = '#6366F1',
    this.isPublic = false,
    this.sortOrder = 0,
    DateTime? createdAt,
    this.cardCount = 0,
    this.dueCount = 0,
    this.masteredCount = 0,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'icon': icon,
        'color': color,
        'is_public': isPublic ? 1 : 0,
        'sort_order': sortOrder,
        'created_at': createdAt.toIso8601String(),
      };

  factory Deck.fromMap(Map<String, dynamic> map) => Deck(
        id: map['id'] as int?,
        name: map['name'] as String,
        icon: map['icon'] as String? ?? '📚',
        color: map['color'] as String? ?? '#6366F1',
        isPublic: (map['is_public'] as int? ?? 0) == 1,
        sortOrder: map['sort_order'] as int? ?? 0,
        createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
        cardCount: map['card_count'] as int? ?? 0,
        dueCount: map['due_count'] as int? ?? 0,
        masteredCount: map['mastered_count'] as int? ?? 0,
      );

  Deck copyWith({
    int? id,
    String? name,
    String? icon,
    String? color,
    bool? isPublic,
    int? sortOrder,
    int? cardCount,
    int? dueCount,
    int? masteredCount,
  }) =>
      Deck(
        id: id ?? this.id,
        name: name ?? this.name,
        icon: icon ?? this.icon,
        color: color ?? this.color,
        isPublic: isPublic ?? this.isPublic,
        sortOrder: sortOrder ?? this.sortOrder,
        createdAt: createdAt,
        cardCount: cardCount ?? this.cardCount,
        dueCount: dueCount ?? this.dueCount,
        masteredCount: masteredCount ?? this.masteredCount,
      );
}

class FlashCard {
  final int? id;
  final int deckId;
  final String frontText;
  final String backText;
  final String? imagePath;
  final bool isFavorite;
  final DateTime createdAt;

  FlashCard({
    this.id,
    required this.deckId,
    required this.frontText,
    required this.backText,
    this.imagePath,
    this.isFavorite = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'deck_id': deckId,
        'front_text': frontText,
        'back_text': backText,
        'image_path': imagePath,
        'is_favorite': isFavorite ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  factory FlashCard.fromMap(Map<String, dynamic> map) => FlashCard(
        id: map['id'] as int?,
        deckId: map['deck_id'] as int,
        frontText: map['front_text'] as String,
        backText: map['back_text'] as String,
        imagePath: map['image_path'] as String?,
        isFavorite: (map['is_favorite'] as int? ?? 0) == 1,
        createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
      );

  FlashCard copyWith({
    int? id,
    int? deckId,
    String? frontText,
    String? backText,
    String? imagePath,
    bool? isFavorite,
  }) =>
      FlashCard(
        id: id ?? this.id,
        deckId: deckId ?? this.deckId,
        frontText: frontText ?? this.frontText,
        backText: backText ?? this.backText,
        imagePath: imagePath ?? this.imagePath,
        isFavorite: isFavorite ?? this.isFavorite,
        createdAt: createdAt,
      );
}

class SrsData {
  final int? id;
  final int cardId;
  final double easinessFactor;
  final int intervalDays;
  final int repetitions;
  final DateTime? nextReviewDate;

  SrsData({
    this.id,
    required this.cardId,
    this.easinessFactor = 2.5,
    this.intervalDays = 0,
    this.repetitions = 0,
    this.nextReviewDate,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'card_id': cardId,
        'easiness_factor': easinessFactor,
        'interval_days': intervalDays,
        'repetitions': repetitions,
        'next_review_date': nextReviewDate?.toIso8601String(),
      };

  factory SrsData.fromMap(Map<String, dynamic> map) => SrsData(
        id: map['id'] as int?,
        cardId: map['card_id'] as int,
        easinessFactor: (map['easiness_factor'] as num?)?.toDouble() ?? 2.5,
        intervalDays: map['interval_days'] as int? ?? 0,
        repetitions: map['repetitions'] as int? ?? 0,
        nextReviewDate: map['next_review_date'] != null
            ? DateTime.tryParse(map['next_review_date'] as String)
            : null,
      );

  SrsData copyWith({
    int? id,
    double? easinessFactor,
    int? intervalDays,
    int? repetitions,
    DateTime? nextReviewDate,
  }) =>
      SrsData(
        id: id ?? this.id,
        cardId: cardId,
        easinessFactor: easinessFactor ?? this.easinessFactor,
        intervalDays: intervalDays ?? this.intervalDays,
        repetitions: repetitions ?? this.repetitions,
        nextReviewDate: nextReviewDate ?? this.nextReviewDate,
      );
}

/// SM-2 rating: again, hard, good, easy
enum SrsRating { again, hard, good, easy }
