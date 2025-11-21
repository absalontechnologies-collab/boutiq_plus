abstract class IDatabaseService {
  Future<List<Map<String, dynamic>>> getProducts();
  Future<void> addProduct(String name, int quantity, double? price, [String? category]);
  Future<void> updateProduct(int id, String name, int quantity, double? price, [String? category]);
  Future<void> deleteProduct(int id);
  // Récupère toutes les catégories uniques
  Future<List<String>> getCategories();
  // Ajoute ici d'autres méthodes nécessaires pour les autres écrans
}
