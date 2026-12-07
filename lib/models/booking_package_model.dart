class BookingPackageModel {
  final String id;

  final String name;

  final double price;

  final String description;

  const BookingPackageModel({
    required this.id,
    required this.name,
    required this.price,
    required this.description,
  });

  factory BookingPackageModel.fromMap(Map<String, dynamic> map) {
    return BookingPackageModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      description: map['description'] ?? '',
    );
  }

  Map<String, dynamic> toMap() =>
      {
        'id': id,
        'name': name,
        'price': price,
        'description': description,
      };

  BookingPackageModel copyWith({
    String? id,
    String? name,
    double? price,
    String? description,
  }) {
    return BookingPackageModel(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      description: description ?? this.description,
    );
  }
}