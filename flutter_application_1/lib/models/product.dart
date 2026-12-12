class Product {
  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.rating,
    required this.imageAsset,
    required this.label,
  });

  final String id;
  final String name;
  final String description;
  final int price;
  final double rating;
  final String imageAsset;
  final String label;
}
