class Product {
  final String id;
  final String title;
  final String description;
  final String imageUrl;
  final double prixDeBase;
  final String createdAt;

  Product({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.prixDeBase,
    required this.createdAt,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    dynamic prixValue = json['prixDeBase'];
    double prix = 0.0;

    if (prixValue is num) {
      prix = prixValue.toDouble();
    } else if (prixValue is String) {
      prix = double.tryParse(prixValue) ?? 0.0;
    }

    return Product(
      id: json['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      prixDeBase: prix,
      createdAt: json['createdAt'] ?? DateTime.now().toIso8601String(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'imageUrl': imageUrl,
      'prixDeBase': prixDeBase,
      'createdAt': createdAt,
      'action': 'addProduct',
    };
  }
}