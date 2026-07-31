class BookingAddonModel {
  final String id;

  final String name;

  final double price;

  final int quantity;

  const BookingAddonModel({
    required this.id,
    required this.name,
    required this.price,
    required this.quantity,
  });

  factory BookingAddonModel.fromMap(Map<String, dynamic> map) {
    return BookingAddonModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      quantity: map['quantity'] ?? 1,
    );
  }

  Map<String, dynamic> toMap() =>
      {
        'id': id,
        'name': name,
        'price': price,
        'quantity': quantity,
      };

  BookingAddonModel copyWith({
    String? id,
    String? name,
    double? price,
    int? quantity,
  }) {
    return BookingAddonModel(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
    );
  }
}