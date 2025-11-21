import 'package:flutter/material.dart';
import '../services/database_service.dart';
import '../services/idatabase_service.dart';

import 'package:intl/intl.dart';
import 'dart:async';

import '../models/product.dart';
import '../services/business_flow_service.dart';
import '../widgets/glass.dart';

class StockScreen extends StatefulWidget {
  final IDatabaseService? dbService;
  const StockScreen({super.key, this.dbService});

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
    final BusinessFlowService _flowService = const BusinessFlowService();
    // Affiche la carte d'un produit (mode lecture)
    Widget _buildProductCard(Product product, int index) {
      final priceDisplay = product.sellingPrice > 0
          ? '${_currencyFormatter.format(product.sellingPrice)} FCFA'
          : '-';
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: GlassContainer(
          borderRadius: BorderRadius.circular(20),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: ListTile(
            title: Text(
              product.name,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.category.isNotEmpty ? product.category : 'Non classé',
                  style: const TextStyle(color: Colors.black54),
                ),
                Text(
                  'Qté: ${product.availableQuantity}  |  Prix: $priceDisplay',
                  style: const TextStyle(color: Colors.black54),
                ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: Color(0xFF4F8FFF)),
                  tooltip: 'Modifier',
                  onPressed: () {
                    setState(() {
                      editingIndex = index;
                      inlineNameController.text = product.name;
                      inlineQtyController.text = product.availableQuantity.toString();
                      inlinePriceController.text = product.sellingPrice > 0 ? product.sellingPrice.toString() : '';
                      inlineCategoryController.text = product.category;
                    });
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Color(0xFFE57373)),
                  tooltip: 'Supprimer',
                  onPressed: () async {
                    final productId = int.tryParse(product.id);
                    if (productId == null) {
                      _showError('la suppression du produit', Exception('Identifiant invalide'));
                      return;
                    }
                    await dbService.deleteProduct(productId);
                    await loadProducts();
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Affiche la carte d'édition inline d'un produit
  Widget _buildEditingCard(Product product, int index) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: GlassContainer(
        borderRadius: BorderRadius.circular(20),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: inlineNameController,
              decoration: const InputDecoration(labelText: 'Nom du produit'),
            ),
            TextField(
              controller: inlineQtyController,
              decoration: const InputDecoration(labelText: 'Quantité'),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: inlinePriceController,
              decoration: const InputDecoration(labelText: 'Prix'),
              keyboardType: TextInputType.numberWithOptions(decimal: true),
            ),
            TextField(
              controller: inlineCategoryController,
              decoration: const InputDecoration(labelText: 'Catégorie (optionnel)'),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.black87,
                    backgroundColor: Colors.white.withOpacity(0.18),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    setState(() {
                      editingIndex = null;
                    });
                    inlineCategoryController.clear();
                  },
                  child: const Text('Annuler'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4F8FFF),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  onPressed: () async {
                    final newName = inlineNameController.text.trim();
                    final newQty = int.tryParse(inlineQtyController.text.trim());
                    final newPrice = double.tryParse(inlinePriceController.text.trim());
                    final newCategory = _sanitizeCategory(inlineCategoryController.text);
                    if (newName.isEmpty || newQty == null || newQty <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Champs invalides'), backgroundColor: Colors.red),
                      );
                      return;
                    }
                    final productId = int.tryParse(product.id);
                    if (productId == null) {
                      _showError('la mise à jour du produit', Exception('Identifiant invalide'));
                      return;
                    }
                    await dbService.updateProduct(productId, newName, newQty, newPrice, newCategory);
                    setState(() {
                      editingIndex = null;
                    });
                    inlineCategoryController.clear();
                    await loadProducts();
                  },
                  child: const Text('Enregistrer'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  late IDatabaseService dbService;

  int? editingIndex;
  TextEditingController inlineNameController = TextEditingController();
  TextEditingController inlineQtyController = TextEditingController();
  TextEditingController inlinePriceController = TextEditingController();
  TextEditingController inlineCategoryController = TextEditingController();
  List<Product> products = [];
  List<Product> filteredProducts = [];

  final TextEditingController nameController = TextEditingController();
  final TextEditingController qtyController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final TextEditingController categoryController = TextEditingController();
  final TextEditingController searchController = TextEditingController();

  bool _isSaving = false;
  bool _isLoading = true;

  String? _nameError;
  String? _qtyError;
  List<String> categories = [];
  String? selectedCategory;
  final NumberFormat _currencyFormatter = NumberFormat('#,##0', 'fr_FR');
  static const List<String> _categorySuggestions = [
    'Alimentation',
    'Fruits & légumes',
    'Pharmacie',
    'Couture',
    'Téléphonie',
    'Digital services',
  ];
  final int _lowStockThreshold = 5;


  @override
  void initState() {
    super.initState();
    dbService = widget.dbService != null
        ? widget.dbService as IDatabaseService
        : DatabaseService();
    loadProducts();
    searchController.addListener(_applyFilters);
  }

  @override
  void dispose() {
    nameController.dispose();
    qtyController.dispose();
    priceController.dispose();
    categoryController.dispose();
    searchController.dispose();
    inlineNameController.dispose();
    inlineQtyController.dispose();
    inlinePriceController.dispose();
    inlineCategoryController.dispose();
    super.dispose();
  }

  void _showError(String action, Object error) {
    debugPrint('Erreur $action: $error');
    String message = 'Erreur lors de $action.';
    if (error is FormatException) {
      message += '\nFormat invalide.';
    } else if (error is TimeoutException) {
      message += '\nLa connexion a expiré.';
    } else if (error is Exception) {
      message += '\n${error.toString()}';
    }
    message += '\nVérifiez votre saisie ou réessayez.';
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String? _sanitizeCategory(String value) {
    final cleaned = value.trim();
    if (cleaned.isEmpty) return null;
    return cleaned;
  }

  Widget _buildCategorySuggestionWrap(TextEditingController controller) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _categorySuggestions
            .map(
              (suggestion) => ActionChip(
                label: Text(suggestion),
                onPressed: () {
                  controller.text = suggestion;
                  controller.selection = TextSelection.fromPosition(TextPosition(offset: controller.text.length));
                },
              ),
            )
            .toList(),
      ),
    );
  }

  void _onCategorySelected(String? category) {
    setState(() {
      selectedCategory = category;
    });
    _applyFilters();
  }

  Map<String, dynamic> _stockSnapshot() {
    double inventoryValue = 0;
    int lowStockCount = 0;
    for (final product in products) {
      final qty = product.availableQuantity;
      final price = product.sellingPrice;
      inventoryValue += qty * price;
      if (qty <= _lowStockThreshold) {
        lowStockCount += 1;
      }
    }
    return {
      'inventoryValue': inventoryValue,
      'lowStockCount': lowStockCount,
    };
  }

  List<Product> _restockSuggestions() {
    final suggestions = products
        .where((p) => p.availableQuantity <= _lowStockThreshold)
        .toList()
      ..sort((a, b) => a.availableQuantity.compareTo(b.availableQuantity));
    return suggestions.take(3).toList();
  }

  Widget _buildCategoryFilterBar() {
    if (categories.isEmpty && selectedCategory == null) {
      return const SizedBox.shrink();
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          ChoiceChip(
            label: const Text('Toutes'),
            selected: selectedCategory == null,
            onSelected: (_) => _onCategorySelected(null),
          ),
          ...categories.map(
            (category) => Padding(
              padding: const EdgeInsets.only(left: 8),
              child: ChoiceChip(
                label: Text(category),
                selected: selectedCategory == category,
                onSelected: (_) => _onCategorySelected(category),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStockInsights() {
    if (products.isEmpty) return const SizedBox.shrink();
    final snapshot = _stockSnapshot();
    final suggestions = _restockSuggestions();
    return GlassContainer(
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(18),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.auto_graph, color: Colors.deepPurple),
              SizedBox(width: 8),
              Text('Statistiques express', style: TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _insightTile('Produits', '${products.length}', Icons.inventory_2),
              _insightTile('Catégories', '${categories.length}', Icons.category_outlined),
              _insightTile('Alertes', '${snapshot['lowStockCount']}', Icons.warning_amber_outlined),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Valeur estimée du stock : ${_currencyFormatter.format(snapshot['inventoryValue'].round())} FCFA',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          if (suggestions.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Suggestions de réapprovisionnement', style: TextStyle(color: Colors.grey[700])),
            const SizedBox(height: 8),
            ...suggestions.map(
              (product) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.local_shipping_outlined),
                title: Text(product.name),
                subtitle: Text('Qté ${product.availableQuantity} • ${(product.category.isNotEmpty ? product.category : 'Non classé')}'),
                trailing: TextButton(
                  onPressed: () {
                    final index = products.indexWhere((p) => p.id == product.id);
                    if (index != -1) {
                      showEditDialog(index);
                    }
                  },
                  child: const Text('Réappro'),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _insightTile(String label, String value, IconData icon) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.deepPurple),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  void _applyFilters() {
    final query = searchController.text.toLowerCase();
    setState(() {
      filteredProducts = products.where((p) {
        final matchesQuery = p.name.toLowerCase().contains(query);
        final matchesCategory = selectedCategory == null
            ? true
            : p.category.toLowerCase() == selectedCategory!.toLowerCase();
        return matchesQuery && matchesCategory;
      }).toList();
    });
  }

  Future<void> loadProducts() async {
    try {
      final data = await _flowService.fetchProducts();
      final cats = data
          .map((product) => product.category.trim())
          .where((category) => category.isNotEmpty)
          .toSet()
          .toList()
        ..sort();
      if (!mounted) return;
      setState(() {
        products = data;
        categories = cats;
        _isLoading = false;
      });
      _applyFilters();
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('chargement des produits', e);
    }
  }

  void addProduct() async {
    FocusScope.of(context).unfocus();

    String name = nameController.text.trim();
    String qtyStr = qtyController.text.trim();
    String priceStr = priceController.text.trim();
    int? qty = int.tryParse(qtyStr);
    double? price = priceStr.isEmpty ? null : double.tryParse(priceStr);
    final category = _sanitizeCategory(categoryController.text);

    // Validation
    bool isValid = true;
    void updateErrors() {
      _nameError = name.isEmpty ? 'Le nom du produit est obligatoire' : null;
      _qtyError = qtyStr.isEmpty
          ? 'La quantité est obligatoire'
          : qty == null
              ? 'La quantité doit être un nombre entier (obligatoire)'
              : qty <= 0
                  ? 'La quantité doit être supérieure à 0 (obligatoire)'
                  : null;
      isValid = _nameError == null && _qtyError == null;
    }
    if (ModalRoute.of(context)?.isCurrent != true) {
      // Si dans une boîte de dialogue, utilise le setState local
      final dialogContext = Navigator.of(context).overlay?.context;
      if (dialogContext != null) {
        updateErrors();
        (dialogContext as Element).markNeedsBuild();
      } else {
        setState(updateErrors);
      }
    } else {
      setState(updateErrors);
    }

    if (!isValid) return;

    try {
      setState(() {
        _isSaving = true;
      });

      await dbService.addProduct(name, qty!, price, category);
      if (!mounted) return;
      nameController.clear();
      qtyController.clear();
      priceController.clear();
      categoryController.clear();
      setState(() {
        _nameError = null;
        _qtyError = null;
      });

      if (mounted) {
        Navigator.pop(context);
        await loadProducts();
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle, color: Colors.green, size: 48),
                    const SizedBox(height: 12),
                    const Text('Produit ajouté avec succès', style: TextStyle(fontSize: 16)),
                  ],
                ),
              ),
            ),
          ),
        );
      }
    } catch (e) {
      _showError('l\'ajout du produit', e);
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void showAddProductDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("Ajouter un produit"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      label: 'Nom du produit',
                      hint: 'Champ obligatoire',
                      textField: true,
                      child: TextField(
                        controller: nameController,
                        decoration: InputDecoration(
                          labelText: "Nom du produit",
                          errorText: _nameError,
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.shopping_bag),
                        ),
                        textInputAction: TextInputAction.next,
                        autofocus: true,
                        onChanged: (_) {
                          setDialogState(() {});
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Semantics(
                      label: 'Quantité',
                      hint: 'Champ obligatoire, nombre entier',
                      textField: true,
                      child: TextField(
                        controller: qtyController,
                        decoration: InputDecoration(
                          labelText: "Quantité",
                          errorText: _qtyError,
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.inventory),
                        ),
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) {
                          setDialogState(() {});
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Semantics(
                      label: 'Prix',
                      hint: 'Optionnel, nombre décimal',
                      textField: true,
                      child: TextField(
                        controller: priceController,
                        decoration: InputDecoration(
                          labelText: "Prix (FCFA) - optionnel",
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.attach_money),
                        ),
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        onChanged: (_) {
                          setDialogState(() {});
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Semantics(
                      label: 'Catégorie',
                      hint: 'Optionnel, aide à segmenter vos commerces',
                      textField: true,
                      child: TextField(
                        controller: categoryController,
                        decoration: const InputDecoration(
                          labelText: "Catégorie (optionnel)",
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.category_outlined),
                        ),
                        textInputAction: TextInputAction.done,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildCategorySuggestionWrap(categoryController),
                  ],
                ),
              ),
              actions: [
                Semantics(
                  button: true,
                  label: 'Annuler',
                  child: TextButton(
                    onPressed: () {
                      categoryController.clear();
                      Navigator.pop(context);
                    },
                    child: const Text("Annuler"),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Ajouter le produit',
                  child: ElevatedButton(
                    onPressed: _isSaving
                        ? null
                        : () => addProductWithDialogState(setDialogState),
                    child: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text("Ajouter"),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void addProductWithDialogState(void Function(void Function()) setDialogState) async {
    FocusScope.of(context).unfocus();

    String name = nameController.text.trim();
    String qtyStr = qtyController.text.trim();
    String priceStr = priceController.text.trim();
    int? qty = int.tryParse(qtyStr);
    double? price = priceStr.isEmpty ? null : double.tryParse(priceStr);
    final category = _sanitizeCategory(categoryController.text);

    // Validation
    bool isValid = true;
    setDialogState(() {
      _nameError = name.isEmpty ? 'Le nom du produit est obligatoire' : null;
      _qtyError = qtyStr.isEmpty
          ? 'La quantité est obligatoire'
          : qty == null
              ? 'La quantité doit être un nombre entier (obligatoire)'
              : qty <= 0
                  ? 'La quantité doit être supérieure à 0 (obligatoire)'
                  : null;
      isValid = _nameError == null && _qtyError == null;
    });

    if (!isValid) return;

    try {
      setDialogState(() {
        _isSaving = true;
      });

      await dbService.addProduct(name, qty!, price, category);
      if (!mounted) return;
      nameController.clear();
      qtyController.clear();
      priceController.clear();
      categoryController.clear();
      setDialogState(() {
        _nameError = null;
        _qtyError = null;
      });

      if (mounted) {
        Navigator.pop(context); // Close the add dialog
        await loadProducts();   // Refresh the product list
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Produit ajouté avec succès'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      _showError('l\'ajout du produit', e);
    } finally {
      if (mounted) {
        setDialogState(() {
          _isSaving = false;
        });
      }
    }
  }

  void showEditDialog(int index) {
    final product = products[index];
    nameController.text = product.name;
    qtyController.text = product.availableQuantity.toString();
    priceController.text = product.sellingPrice > 0 ? product.sellingPrice.toString() : "";
    categoryController.text = product.category;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("Modifier le produit"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: "Nom du produit",
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.shopping_bag),
                      ),
                      onChanged: (_) {
                        setDialogState(() {});
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: qtyController,
                      decoration: InputDecoration(
                        labelText: "Quantité",
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.inventory),
                      ),
                      keyboardType: TextInputType.number,
                      onChanged: (_) {
                        setDialogState(() {});
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: priceController,
                      decoration: InputDecoration(
                        labelText: "Prix (FCFA) - optionnel",
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.attach_money),
                      ),
                      keyboardType: TextInputType.number,
                      onChanged: (_) {
                        setDialogState(() {});
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: categoryController,
                      decoration: InputDecoration(
                        labelText: "Catégorie (optionnel)",
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.category_outlined),
                      ),
                      onChanged: (_) {
                        setDialogState(() {});
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildCategorySuggestionWrap(categoryController),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    nameController.clear();
                    qtyController.clear();
                    priceController.clear();
                    categoryController.clear();
                    Navigator.pop(context);
                  },
                  child: const Text("Annuler"),
                ),
                ElevatedButton(
                  onPressed: () async {
                    String name = nameController.text.trim();
                    int? qty = int.tryParse(qtyController.text.trim());
                    String priceStr = priceController.text.trim();
                    double? price = priceStr.isEmpty ? null : double.tryParse(priceStr);
                    final category = _sanitizeCategory(categoryController.text);

                    if (name.isEmpty || qty == null || qty <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Veuillez remplir les champs correctement'),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    try {
                      final productId = int.tryParse(product.id);
                      if (productId == null) {
                        _showError('la modification du produit', Exception('Identifiant invalide'));
                        return;
                      }
                      await dbService.updateProduct(
                        productId,
                        name,
                        qty,
                        price,
                        category,
                      );
                      nameController.clear();
                      qtyController.clear();
                      priceController.clear();
                      categoryController.clear();

                      if (mounted) {
                        Navigator.pop(context);
                        await loadProducts();
                        await showDialog(
                          context: context,
                          barrierDismissible: false,
                          builder: (context) => Dialog(
                            backgroundColor: Colors.transparent,
                            elevation: 0,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.check_circle, color: Colors.green, size: 48),
                                    const SizedBox(height: 12),
                                    const Text('Produit modifié avec succès', style: TextStyle(fontSize: 16)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }
                    } catch (e) {
                      _showError('la modification du produit', e);
                    }
                  },
                  child: const Text("Sauvegarder"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text("Gestion du stock", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: const GlassChromeBar(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Semantics(
                label: 'Champ de recherche de produit',
                hint: 'Tapez pour filtrer la liste des produits',
                textField: true,
                child: GlassContainer(
                  borderRadius: BorderRadius.circular(18),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: TextField(
                    controller: searchController,
                    decoration: const InputDecoration(
                      hintText: 'Rechercher un produit...',
                      prefixIcon: Icon(Icons.search),
                      border: InputBorder.none,
                    ),
                    textInputAction: TextInputAction.search,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            _buildCategoryFilterBar(),
            const SizedBox(height: 4),
            if (!_isLoading) _buildStockInsights(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filteredProducts.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.inventory_2_outlined,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Aucun produit trouvé',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.grey[600],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                searchController.text.isNotEmpty
                                    ? 'Essayez une autre recherche'
                                    : 'Commencez par ajouter un produit',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[500],
                                ),
                              ),
                                const SizedBox(height: 12),
                                ElevatedButton.icon(
                                  onPressed: showAddProductDialog,
                                  icon: const Icon(Icons.add),
                                  label: const Text('Ajouter un produit'),
                                ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 80),
                          itemCount: filteredProducts.length,
                          itemBuilder: (context, index) {
                            final p = filteredProducts[index];
                            final isEditing = editingIndex == index;
                            return TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0.0, end: 1.0),
                              duration: Duration(milliseconds: 300 + (index * 50)),
                              curve: Curves.easeOut,
                              builder: (context, value, child) {
                                return Opacity(
                                  opacity: value,
                                  child: Transform.translate(
                                    offset: Offset(0, 20 * (1 - value)),
                                    child: child,
                                  ),
                                );
                              },
                              child: isEditing ? _buildEditingCard(p, index) : _buildProductCard(p, index),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: Semantics(
        button: true,
        label: 'Ajouter un produit',
        hint: 'Ouvre le formulaire d’ajout',
        child: Padding(
          padding: const EdgeInsets.only(bottom: 70),
          child: FloatingActionButton(
            onPressed: showAddProductDialog,
            tooltip: 'Ajouter un produit',
            child: const Icon(Icons.add),
          ),
        ),
      ),
    );
  }

  }
