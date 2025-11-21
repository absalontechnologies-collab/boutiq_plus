import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import '../widgets/glass.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({Key? key}) : super(key: key);

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  List<Map<String, dynamic>> products = [];
  List<Map<String, dynamic>> clients = [];
  List<Map<String, dynamic>> sales = [];

  int? _selectedProductId;
  int? _selectedClientId;
  final TextEditingController qtyController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  bool _isSaving = false;
  bool _isLoading = true;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    qtyController.dispose();
    priceController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final dbService = DatabaseService();
    final p = await dbService.getProducts();
    final c = await DatabaseService.getClients();
    final s = await DatabaseService.getSales();
    setState(() {
      products = p;
      clients = c;
      sales = s;
      _isLoading = false;
    });
  }

  Future<void> _sell() async {
    FocusScope.of(context).unfocus();
    final productId = _selectedProductId;
    final qty = int.tryParse(qtyController.text.trim());
    final price = double.tryParse(priceController.text.trim());

    if (productId == null || qty == null || qty <= 0 || price == null || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez remplir correctement les champs'), backgroundColor: Colors.red),
      );
      return;
    }

    // find product stock
    final prod = products.firstWhere((p) => p['id'] == productId);
    final currentQty = (prod['quantity'] is int) ? prod['quantity'] as int : int.tryParse(prod['quantity'].toString()) ?? 0;
    if (currentQty < qty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Stock insuffisant'), backgroundColor: Colors.red),
      );
      return;
    }

    try {
      setState(() => _isSaving = true);
      await DatabaseService.addSale(productId, qty, price, _selectedClientId, null);
      await _loadData();
      qtyController.clear();
      priceController.clear();
      setState(() => _selectedProductId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✓ Vente enregistrée'), backgroundColor: Colors.green),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Ventes'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: const GlassChromeBar(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              bottom: false,
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GlassContainer(
                          borderRadius: BorderRadius.circular(26),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Nouvelle vente', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<int>(
                                value: _selectedProductId,
                                items: products.map((p) {
                                  return DropdownMenuItem<int>(
                                    value: p['id'] as int,
                                    child: Text('${p['name']} (stock: ${p['quantity']})'),
                                  );
                                }).toList(),
                                onChanged: (v) {
                                  setState(() => _selectedProductId = v);
                                  if (v != null) {
                                    try {
                                      final prod = products.firstWhere((p) => p['id'] == v);
                                      if (prod['price'] != null && prod['price'] != '') {
                                        priceController.text = prod['price'].toString();
                                      }
                                    } catch (_) {}
                                  }
                                },
                                decoration: const InputDecoration(labelText: 'Produit', border: OutlineInputBorder()),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: qtyController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: 'Quantité', border: OutlineInputBorder()),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: priceController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(labelText: 'Prix unitaire (FCFA)', border: OutlineInputBorder()),
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<int?>(
                                value: _selectedClientId,
                                items: [
                                  const DropdownMenuItem<int?>(value: null, child: Text('Aucun client')),
                                  ...clients.map((c) => DropdownMenuItem<int?>(value: c['id'] as int, child: Text(c['name']))),
                                ],
                                onChanged: (v) => setState(() => _selectedClientId = v),
                                decoration: const InputDecoration(labelText: 'Client (optionnel)', border: OutlineInputBorder()),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: _isSaving ? null : _sell,
                                  child: _isSaving ? const CircularProgressIndicator() : const Text('Vendre'),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        GlassContainer(
                          borderRadius: BorderRadius.circular(26),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Historique des ventes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              if (sales.isEmpty)
                                Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Text('Aucune vente enregistrée'),
                                      const SizedBox(height: 12),
                                      ElevatedButton.icon(
                                        onPressed: () => _scrollController.animateTo(
                                          0,
                                          duration: const Duration(milliseconds: 300),
                                          curve: Curves.easeOut,
                                        ),
                                        icon: const Icon(Icons.edit),
                                        label: const Text('Commencer une vente'),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                ListView.builder(
                                  padding: const EdgeInsets.only(bottom: 20),
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: sales.length,
                                  itemBuilder: (context, index) {
                                    final s = sales[index];
                                    final prod = products.firstWhere((p) => p['id'] == s['product_id'], orElse: () => {'name': 'Produit'});
                                    Map<String, dynamic>? client;
                                    try {
                                      client = clients.firstWhere((c) => c['id'] == s['client_id']);
                                    } catch (_) {
                                      client = null;
                                    }
                                    return GlassContainer(
                                      margin: const EdgeInsets.symmetric(vertical: 6),
                                      borderRadius: BorderRadius.circular(18),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                      child: ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text('${prod['name']}  - ${s['quantity']} x ${s['unit_price']}'),
                                        subtitle: Text('${client != null ? client['name'] + ' • ' : ''}${s['date'] ?? ''}'),
                                        trailing: Text(
                                          '${NumberFormat("#,##0", "fr_FR").format(s['total'])} FCFA',
                                          style: const TextStyle(fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
