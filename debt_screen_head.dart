import 'package:flutter/material.dart';
import '../services/database_service.dart';

class DebtScreen extends StatefulWidget {
  const DebtScreen({super.key});

  @override
  State<DebtScreen> createState() => _DebtScreenState();
}

class _DebtScreenState extends State<DebtScreen> with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> clients = [];
  List<Map<String, dynamic>> filteredClients = [];
  Map<int, double> clientTotalDebts = {};

  late TabController _tabController;

  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController searchController = TextEditingController();
  final TextEditingController debtAmountController = TextEditingController();
  final TextEditingController debtReasonController = TextEditingController();

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    loadClients();
    searchController.addListener(_filterClients);
  }

  @override
  void dispose() {
    _tabController.dispose();
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    searchController.dispose();
    debtAmountController.dispose();
    debtReasonController.dispose();
    super.dispose();
  }

  void _filterClients() {
    final query = searchController.text.toLowerCase();
    setState(() {
      filteredClients = clients
          .where((c) => c['name'].toString().toLowerCase().contains(query))
          .toList();
    });
  }

  Future<void> loadClients() async {
    try {
      final data = await DatabaseService.getClients();
      
      // Charger les dettes totales par client
      Map<int, double> debts = {};
      for (var client in data) {
        debts[client['id']] = await DatabaseService.getTotalDebtByClient(client['id']);
      }

      setState(() {
        clients = data;
        filteredClients = data;
        clientTotalDebts = debts;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Erreur chargement clients: $e');
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void addClient() async {
    FocusScope.of(context).unfocus();

    String name = nameController.text.trim();
    String phone = phoneController.text.trim();
    String address = addressController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le nom du client est obligatoire'), backgroundColor: Colors.red),
      );
      return;
    }

    try {
      await DatabaseService.addClient(name, phone.isEmpty ? null : phone, address.isEmpty ? null : address);
      nameController.clear();
      phoneController.clear();
      addressController.clear();

      if (mounted) {
        Navigator.pop(context);
        await loadClients();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ô£ô Client ajout├®'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ô£ù Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void showAddClientDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajouter un client'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nom du client',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                decoration: const InputDecoration(
                  labelText: 'T├®l├®phone',
                  prefixIcon: Icon(Icons.phone),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: addressController,
                decoration: const InputDecoration(
                  labelText: 'Adresse',
                  prefixIcon: Icon(Icons.location_on),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: addClient,
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }

  void showEditClientDialog(Map<String, dynamic> client) {
    nameController.text = client['name'];
    phoneController.text = client['phone'] ?? '';
    addressController.text = client['address'] ?? '';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modifier le client'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nom du client',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                decoration: const InputDecoration(
                  labelText: 'Telephone',
                  prefixIcon: Icon(Icons.phone),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: addressController,
                decoration: const InputDecoration(
                  labelText: 'Adresse',
                  prefixIcon: Icon(Icons.location_on),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              nameController.clear();
              phoneController.clear();
              addressController.clear();
              Navigator.pop(context);
            },
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              String name = nameController.text.trim();
              String phone = phoneController.text.trim();
              String address = addressController.text.trim();

              if (name.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Le nom du client est obligatoire'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              try {
                await DatabaseService.updateClient(
                  client['id'],
                  name,
                  phone.isEmpty ? null : phone,
                  address.isEmpty ? null : address,
                );
                nameController.clear();
                phoneController.clear();
                addressController.clear();

                if (mounted) {
                  Navigator.pop(context);
                  await loadClients();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Client modifie avec succes'),
                      backgroundColor: Colors.green,
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('Sauvegarder'),
          ),
        ],
      ),
    );
  }

  void showAddDebtDialog(int clientId, String clientName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Ajouter une dette pour $clientName'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: debtAmountController,
                decoration: const InputDecoration(
                  labelText: 'Montant (FCFA)',
                  prefixIcon: Icon(Icons.money),
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: debtReasonController,
                decoration: const InputDecoration(
                  labelText: 'Raison (optionnel)',
                  prefixIcon: Icon(Icons.note),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              String amountStr = debtAmountController.text.trim();
              double? amount = double.tryParse(amountStr);
              String reason = debtReasonController.text.trim();

              if (amountStr.isEmpty || amount == null || amount <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Le montant doit ├¬tre un nombre positif'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              try {
                await DatabaseService.addDebt(clientId, amount, reason.isEmpty ? null : reason);
                debtAmountController.clear();
                debtReasonController.clear();

                if (mounted) {
                  Navigator.pop(context);
                  await loadClients();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Ô£ô Dette enregistr├®e'),
                      backgroundColor: Colors.green,
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Ô£ù Erreur: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des dettes'),
        elevation: 2,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.people), text: 'Clients'),
            Tab(icon: Icon(Icons.receipt), text: 'Dettes'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                // Onglet 1: Clients
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: TextField(
                        controller: searchController,
                        decoration: InputDecoration(
                          hintText: 'Rechercher un client...',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                      ),
                    ),
                    Expanded(
                      child: filteredClients.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.people_outline, size: 80, color: Colors.grey[300]),
                                  const SizedBox(height: 16),
                                  Text(
                                    clients.isEmpty ? 'Aucun client' : 'Aucun client correspondant',
                                    style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              itemCount: filteredClients.length,
                              itemBuilder: (context, index) {
                                final client = filteredClients[index];
                                final totalDebt = clientTotalDebts[client['id']] ?? 0.0;

                                return Card(
                                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  child: ListTile(
                                    leading: Container(
                                      width: 50,
                                      height: 50,
                                      decoration: BoxDecoration(
                                        color: totalDebt > 0 ? Colors.red[100] : Colors.green[100],
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Center(
                                        child: Icon(
                                          Icons.person,
                                          color: totalDebt > 0 ? Colors.red : Colors.green,
                                        ),
                                      ),
                                    ),
                                    title: Text(
                                      client['name'],
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        if (client['phone'] != null) Text('Tel: ${client['phone']}'),
                                        Text(
                                          'Dette: ${totalDebt.toStringAsFixed(0)} FCFA',
                                          style: TextStyle(
                                            color: totalDebt > 0 ? Colors.red : Colors.green,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    trailing: PopupMenuButton(
                                      itemBuilder: (context) => [
                                        PopupMenuItem(
                                          child: const Text('Ajouter dette'),
                                          onTap: () => showAddDebtDialog(client['id'], client['name']),
                                        ),
                                        PopupMenuItem(
                                          child: const Text('Modifier'),
                                          onTap: () => showEditClientDialog(client),
                                        ),
                                        PopupMenuItem(
                                          child: const Text('Supprimer'),
                                          onTap: () async {
                                            final confirm = await showDialog<bool>(
                                              context: context,
                                              builder: (context) => AlertDialog(
                                                title: const Text('Supprimer ce client ?'),
                                                content: Text('${client['name']} sera supprim├® ainsi que ses dettes.'),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () => Navigator.pop(context, false),
                                                    child: const Text('Annuler'),
                                                  ),
                                                  ElevatedButton(
                                                    onPressed: () => Navigator.pop(context, true),
                                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                                    child: const Text('Supprimer', style: TextStyle(color: Colors.white)),
                                                  ),
                                                ],
                                              ),
                                            );

                                            if (confirm == true) {
                                              try {
                                                await DatabaseService.deleteClient(client['id']);
                                                await loadClients();
                                                if (mounted) {
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    const SnackBar(
                                                      content: Text('Ô£ô Client supprim├®'),
                                                      backgroundColor: Colors.green,
                                                    ),
                                                  );
                                                }
                                              } catch (e) {
                                                if (mounted) {
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    SnackBar(content: Text('Ô£ù Erreur: $e'), backgroundColor: Colors.red),
                                                  );
                                                }
                                              }
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),

                // Onglet 2: Dettes en attente
                FutureBuilder(
                  future: DatabaseService.getDebts(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.receipt_long, size: 80, color: Colors.grey[300]),
                            const SizedBox(height: 16),
                            Text(
                              'Aucune dette en attente',
                              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      );
                    }

                    final debts = snapshot.data!;
                    double totalDebts = debts.fold(0, (sum, d) => sum + (d['amount'] as num));

                    return Column(
                      children: [
                        Card(
                          margin: const EdgeInsets.all(12),
                          color: Colors.red[50],
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                const Text('Total ├á recouvrer', style: TextStyle(fontSize: 14, color: Colors.grey)),
                                Text(
                                  '${totalDebts.toStringAsFixed(0)} FCFA',
                                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.red),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            itemCount: debts.length,
                            itemBuilder: (context, index) {
                              final debt = debts[index];
                              return Card(
                                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                child: ListTile(
                                  leading: Container(
                                    width: 50,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      color: Colors.orange[100],
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Center(
                                      child: Text(
                                        '${(debt['amount'] as num).toInt()}',
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                      ),
                                    ),
                                  ),
                                  title: Text(debt['client_name'] ?? 'Client'),
                                  subtitle: Text(debt['reason'] ?? 'Sans raison'),
                                  trailing: PopupMenuButton(
                                    itemBuilder: (context) => [
                                      PopupMenuItem(
                                        child: const Text('Marquer comme pay├®'),
                                        onTap: () async {
                                          try {
                                            await DatabaseService.payDebt(debt['id'], debt['amount']);
                                            setState(() {});
                                            if (mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(
                                                  content: Text('Ô£ô Dette marqu├®e comme pay├®e'),
                                                  backgroundColor: Colors.green,
                                                ),
                                              );
                                            }
                                          } catch (e) {
                                            if (mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(content: Text('Ô£ù Erreur: $e'), backgroundColor: Colors.red),
                                              );
                                            }
                                          }
                                        },
                                      ),
                                      PopupMenuItem(
                                        child: const Text('Supprimer'),
                                        onTap: () async {
                                          try {
                                            await DatabaseService.deleteDebt(debt['id']);
                                            setState(() {});
                                            if (mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(
                                                  content: Text('Ô£ô Dette supprim├®e'),
                                                  backgroundColor: Colors.green,
                                                ),
                                              );
                                            }
                                          } catch (e) {
                                            if (mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(content: Text('Ô£ù Erreur: $e'), backgroundColor: Colors.red),
                                              );
                                            }
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: showAddClientDialog,
        tooltip: 'Ajouter un client',
        child: const Icon(Icons.add),
      ),
    );
  }
}
