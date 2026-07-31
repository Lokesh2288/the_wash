import 'package:cloud_firestore/cloud_firestore.dart';

/// ---------------------------------------------------------------------------
/// FAQ Category Model
/// ---------------------------------------------------------------------------

class FaqCategory {
  final String id;
  final String name;
  final String icon;

  const FaqCategory({
    required this.id,
    required this.name,
    required this.icon,
  });

  factory FaqCategory.general() {
    return const FaqCategory(
      id: 'general',
      name: 'General',
      icon: 'help_outline',
    );
  }

  factory FaqCategory.fromMap(Map<String, dynamic>? map) {
    if (map == null) {
      return FaqCategory.general();
    }

    return FaqCategory(
      id: map['id'] ?? 'general',
      name: map['name'] ?? 'General',
      icon: map['icon'] ?? 'help_outline',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'icon': icon,
    };
  }

  FaqCategory copyWith({
    String? id,
    String? name,
    String? icon,
  }) {
    return FaqCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
    );
  }
}

/// ---------------------------------------------------------------------------
/// FAQ Model
/// ---------------------------------------------------------------------------

class FaqModel {
  final String id;

  final String question;

  final String answer;

  final FaqCategory category;

  /// Search keywords
  final List<String> keywords;

  /// Applicable services
  ///
  /// Example:
  /// all
  /// car_wash
  /// ac_cleaning
  /// solar_cleaning
  /// laundry
  final List<String> services;

  final bool featured;

  final int views;

  final int sortOrder;

  final bool active;

  final Timestamp? createdAt;

  final Timestamp? updatedAt;

  const FaqModel({
    required this.id,
    required this.question,
    required this.answer,
    required this.category,
    required this.keywords,
    required this.services,
    required this.featured,
    required this.views,
    required this.sortOrder,
    required this.active,
    this.createdAt,
    this.updatedAt,
  });

  factory FaqModel.empty() {
    return FaqModel(
      id: '',
      question: '',
      answer: '',
      category: FaqCategory.general(),
      keywords: const [],
      services: const ['all'],
      featured: false,
      views: 0,
      sortOrder: 0,
      active: true,
    );
  }

  /// -------------------------------------------------------------------------
  /// Firestore -> Model
  /// -------------------------------------------------------------------------

  factory FaqModel.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc,) {
    final data = doc.data();

    if (data == null) {
      return FaqModel.empty();
    }

    dynamic categoryData = data['category'];

    FaqCategory category;

    // Supports old String format
    if (categoryData is String) {
      category = FaqCategory(
        id: categoryData.toLowerCase().replaceAll(' ', '_'),
        name: categoryData,
        icon: 'help_outline',
      );
    }
    // Supports new Object format
    else if (categoryData is Map<String, dynamic>) {
      category = FaqCategory.fromMap(categoryData);
    } else {
      category = FaqCategory.general();
    }

    return FaqModel(
      id: doc.id,
      question: data['question'] ?? '',
      answer: data['answer'] ?? '',
      category: category,
      keywords: List<String>.from(data['keywords'] ?? []),
      services: List<String>.from(data['services'] ?? ['all']),
      featured: data['featured'] ?? false,
      views: data['views'] ?? 0,
      sortOrder: data['sortOrder'] ?? 0,
      active: data['active'] ?? true,
      createdAt: data['createdAt'],
      updatedAt: data['updatedAt'],
    );
  }

  /// -------------------------------------------------------------------------
  /// Map -> Model
  /// -------------------------------------------------------------------------

  factory FaqModel.fromMap(Map<String, dynamic>? map, {
    String id = '',
  }) {
    if (map == null) {
      return FaqModel.empty();
    }

    dynamic categoryData = map['category'];

    FaqCategory category;

    if (categoryData is String) {
      category = FaqCategory(
        id: categoryData.toLowerCase().replaceAll(' ', '_'),
        name: categoryData,
        icon: 'help_outline',
      );
    } else if (categoryData is Map<String, dynamic>) {
      category = FaqCategory.fromMap(categoryData);
    } else {
      category = FaqCategory.general();
    }

    return FaqModel(
      id: id,
      question: map['question'] ?? '',
      answer: map['answer'] ?? '',
      category: category,
      keywords: List<String>.from(map['keywords'] ?? []),
      services: List<String>.from(map['services'] ?? ['all']),
      featured: map['featured'] ?? false,
      views: map['views'] ?? 0,
      sortOrder: map['sortOrder'] ?? 0,
      active: map['active'] ?? true,
      createdAt: map['createdAt'],
      updatedAt: map['updatedAt'],
    );
  }

  /// -------------------------------------------------------------------------
  /// Model -> Firestore
  /// -------------------------------------------------------------------------

  Map<String, dynamic> toMap() {
    return {
      'question': question,
      'answer': answer,
      'category': category.toMap(),
      'keywords': keywords,
      'services': services,
      'featured': featured,
      'views': views,
      'sortOrder': sortOrder,
      'active': active,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  FaqModel copyWith({
    String? id,
    String? question,
    String? answer,
    FaqCategory? category,
    List<String>? keywords,
    List<String>? services,
    bool? featured,
    int? views,
    int? sortOrder,
    bool? active,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return FaqModel(
      id: id ?? this.id,
      question: question ?? this.question,
      answer: answer ?? this.answer,
      category: category ?? this.category,
      keywords: keywords ?? this.keywords,
      services: services ?? this.services,
      featured: featured ?? this.featured,
      views: views ?? this.views,
      sortOrder: sortOrder ?? this.sortOrder,
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return '''
      FaqModel(
      id: $id,
      question: $question,
      category: ${category.name},
      featured: $featured,
      services: $services,
      views: $views
    )''';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is FaqModel &&
              runtimeType == other.runtimeType &&
              id == other.id;

  @override
  int get hashCode => id.hashCode;
}