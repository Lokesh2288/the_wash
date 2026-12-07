class BookingCategoryModel {
  final String id;

  final String name;

  final int quantity;

  final double price;

  const BookingCategoryModel({
    required this.id,
    required this.name,
    required this.quantity,
    required this.price,
  });

  factory BookingCategoryModel.fromMap(Map<String, dynamic> map) {
    return BookingCategoryModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      quantity: map['quantity'] ?? 1,
      price: (map['price'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() =>
      {
        'id': id,
        'name': name,
        'quantity': quantity,
        'price': price,
      };

  BookingCategoryModel copyWith({
    String? id,
    String? name,
    int? quantity,
    double? price,
  }) {
    return BookingCategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      price: price ?? this.price,
    );
  }
}