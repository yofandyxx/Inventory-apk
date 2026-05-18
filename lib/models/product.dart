class Product {
  int? id;
  String name;
  int price;
  int stock;
  String category;
  String? imagePath;

  Product({
    this.id,
    required this.name,
    required this.price,
    required this.stock,
    required this.category,
    this.imagePath,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'stock': stock,
      'category': category,
      'imagePath': imagePath,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'],
      name: map['name'],
      price: map['price'],
      stock: map['stock'],
      category: map['category'],
      imagePath: map['imagePath'],
    );
  }
}