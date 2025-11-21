import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/database_service.dart';
import '../widgets/glass.dart';

class DebtScreen extends StatefulWidget {
  const DebtScreen({super.key});

  @override
  State<DebtScreen> createState() => _DebtScreenState();
}

class _DebtScreenState extends State<DebtScreen> with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> clients = [];
  List<Map<String, dynamic>> filteredClients = [];
  Map<int, double> clientTotalDebts = {};

  int? editingClientIndex;
  int? editingDebtIndex;

  late TabController _tabController;

  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController searchController = TextEditingController();
  final TextEditingController debtAmountController = TextEditingController();
  final TextEditingController debtReasonController = TextEditingController();

  final TextEditingController inlineNameController = TextEditingController();
  final TextEditingController inlinePhoneController = TextEditingController();
  final TextEditingController inlineAddressController = TextEditingController();
  final TextEditingController inlineDebtAmountController = TextEditingController();
  final TextEditingController inlineDebtReasonController = TextEditingController();

  bool _isLoading = true;
  final NumberFormat _currencyFormatter = NumberFormat('#,##0', 'fr_FR');

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    loadClients();
    searchController.addListener(_filterClients);
  }

  @override
  void dispose() {
    searchController.removeListener(_filterClients);
    _tabController.dispose();
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    searchController.dispose();
    debtAmountController.dispose();
    debtReasonController.dispose();
    inlineNameController.dispose();
    inlinePhoneController.dispose();
    inlineAddressController.dispose();
    inlineDebtAmountController.dispose();
    inlineDebtReasonController.dispose();
    super.dispose();
  }

  void _filterClients() {
    final query = searchController.text.toLowerCase();
    setState(() {
      filteredClients = clients
          .where(
            (c) => (c['name'] ?? '')
                .toString()
                .toLowerCase()
                .contains(query),
          )
          .toList();
      editingClientIndex = null;
      inlineNameController.clear();
      inlinePhoneController.clear();
      inlineAddressController.clear();
    });
  }

  Future<void> loadClients() async {
    try {
      final data = await DatabaseService.getClients();
      final totals = <int, double>{};
      for (final client in data) {
        final clientId = client['id'];
        if (clientId is int) {
          totals[clientId] = await DatabaseService.getTotalDebtByClient(clientId);
        }
      }
      setState(() {
        clients = data;
        filteredClients = data;
        clientTotalDebts = totals;
        editingClientIndex = null;
        editingDebtIndex = null;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Erreur chargement clients: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> addClient() async {
    FocusScope.of(context).unfocus();

    final name = nameController.text.trim();
    final phone = phoneController.text.trim();
    final address = addressController.text.trim();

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
      if (!mounted) return;
      Navigator.pop(context);
      await loadClients();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Client ajouté'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
      );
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
                  labelText: 'Téléphone',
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

  void _startInlineClientEdit(int index) {
    final client = filteredClients[index];
    setState(() {
      editingClientIndex = index;
      inlineNameController.text = (client['name'] ?? '').toString();
      inlinePhoneController.text = (client['phone'] ?? '').toString();
      inlineAddressController.text = (client['address'] ?? '').toString();
    });
  }

  void _cancelInlineClientEdit() {
    setState(() {
      editingClientIndex = null;
    });
    inlineNameController.clear();
    inlinePhoneController.clear();
    inlineAddressController.clear();
  }

  Future<void> _saveInlineClientEdit(Map<String, dynamic> client) async {
    final name = inlineNameController.text.trim();
    final phone = inlinePhoneController.text.trim();
    final address = inlineAddressController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le nom du client est obligatoire'), backgroundColor: Colors.red),
      );
      return;
    }

    try {
      await DatabaseService.updateClient(
        client['id'] as int,
        name,
        phone.isEmpty ? null : phone,
        address.isEmpty ? null : address,
      );
      _cancelInlineClientEdit();
      await loadClients();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Client modifié'), backgroundColor: Colors.green, duration: Duration(seconds: 2)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Widget _buildEditingClientCard(Map<String, dynamic> client, int index) {
    return GlassContainer(
      borderRadius: BorderRadius.circular(18),
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: inlineNameController,
            decoration: const InputDecoration(labelText: 'Nom du client'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: inlinePhoneController,
            decoration: const InputDecoration(labelText: 'Téléphone'),
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: inlineAddressController,
            decoration: const InputDecoration(labelText: 'Adresse'),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _cancelInlineClientEdit,
                child: const Text('Annuler'),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: () => _saveInlineClientEdit(client),
                child: const Text('Enregistrer'),
              ),
            ],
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
              final amountStr = debtAmountController.text.trim();
              final reason = debtReasonController.text.trim();
              final amount = double.tryParse(amountStr);

              if (amount == null || amount <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Montant invalide'), backgroundColor: Colors.red),
                );
                return;
              }

              try {
                await DatabaseService.addDebt(clientId, amount, reason.isEmpty ? null : reason);
                debtAmountController.clear();
                debtReasonController.clear();
                if (!mounted) return;
                Navigator.pop(context);
                await loadClients();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Dette enregistrée'), backgroundColor: Colors.green, duration: Duration(seconds: 2)),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
                );
              }
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  void _startInlineDebtEdit(int index, Map<String, dynamic> debt) {
    setState(() {
      editingDebtIndex = index;
      inlineDebtAmountController.text = (debt['amount'] ?? '').toString();
      inlineDebtReasonController.text = (debt['reason'] ?? '').toString();
    });
  }

  void _cancelInlineDebtEdit() {
    setState(() {
      editingDebtIndex = null;
    });
    inlineDebtAmountController.clear();
    inlineDebtReasonController.clear();
  }

  Future<void> _saveInlineDebtEdit(Map<String, dynamic> debt) async {
    final amount = double.tryParse(inlineDebtAmountController.text.trim());
    final reason = inlineDebtReasonController.text.trim();

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Montant invalide'), backgroundColor: Colors.red),
      );
      return;
    }

    try {
      await DatabaseService.updateDebt(
        debt['id'] as int,
        amount,
        reason.isEmpty ? null : reason,
      );
      _cancelInlineDebtEdit();
      await loadClients();
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dette modifiée'), backgroundColor: Colors.green, duration: Duration(seconds: 2)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _deleteDebt(int debtId) async {
    try {
      await DatabaseService.deleteDebt(debtId);
      _cancelInlineDebtEdit();
      await loadClients();
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dette supprimée'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _confirmDeleteClient(Map<String, dynamic> client) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer ce client ?'),
        content: Text('${client['name']} sera supprimé ainsi que ses dettes.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await DatabaseService.deleteClient(client['id'] as int);
        await loadClients();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Client supprimé'), backgroundColor: Colors.green),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  double get _overallDebtTotal =>
      clientTotalDebts.values.fold<double>(0, (sum, value) => sum + value);

  int get _clientsWithDebtCount =>
      clientTotalDebts.values.where((value) => value > 0).length;

  Widget _buildClientSummaryCard() {
    final totalClients = clients.length;
    final formattedTotal = _currencyFormatter.format(_overallDebtTotal);
    return GlassContainer(
      borderRadius: BorderRadius.circular(22),
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      gradient: LinearGradient(
        colors: [Colors.indigo.shade500, Colors.blue.shade300],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      shadow: [
        BoxShadow(
          color: Colors.indigo.withOpacity(0.25),
          blurRadius: 14,
          offset: const Offset(0, 6),
        ),
      ],
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _SummaryTile(
            label: 'Clients',
            value: '$totalClients',
            icon: Icons.people_alt_outlined,
          ),
          _SummaryTile(
            label: 'Avec dettes',
            value: '$_clientsWithDebtCount',
            icon: Icons.warning_amber_rounded,
          ),
          _SummaryTile(
            label: 'Total dû',
            value: '$formattedTotal FCFA',
            icon: Icons.account_balance_wallet_outlined,
          ),
        ],
      ),
    );
  }

  String _resolveClientName(Map<String, dynamic> debt) {
    final directName = debt['client_name'];
    if (directName is String && directName.isNotEmpty) {
      return directName;
    }
    final clientId = debt['client_id'];
    if (clientId is int) {
      final match = clients.firstWhere(
        (c) => c['id'] == clientId,
        orElse: () => <String, dynamic>{},
      );
      if (match.isNotEmpty && match['name'] != null) {
        return match['name'] as String;
      }
    }
    return 'Client';
  }

  String? _formatDebtDate(Map<String, dynamic> debt) {
    final rawDate = debt['date'];
    if (rawDate is String && rawDate.isNotEmpty) {
      try {
        final parsed = DateTime.parse(rawDate);
        return DateFormat('dd/MM/yyyy HH:mm').format(parsed);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Gestion des dettes'),
        elevation: 0,
        backgroundColor: Colors.transparent,
        flexibleSpace: const GlassChromeBar(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
        ),
        bottom: GlassChromeBar(
          height: 64,
          child: TabBar(
            controller: _tabController,
            indicatorColor: Colors.deepPurple,
            labelColor: Colors.deepPurple[800],
            unselectedLabelColor: Colors.grey[700],
            tabs: const [
              Tab(icon: Icon(Icons.people), text: 'Clients'),
              Tab(icon: Icon(Icons.receipt), text: 'Dettes'),
            ],
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
              controller: _tabController,
              children: [
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: GlassContainer(
                        borderRadius: BorderRadius.circular(18),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: TextField(
                          controller: searchController,
                          decoration: const InputDecoration(
                            hintText: 'Rechercher un client...',
                            prefixIcon: Icon(Icons.search),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    _buildClientSummaryCard(),
                    const SizedBox(height: 12),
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
                                  const SizedBox(height: 12),
                                  ElevatedButton.icon(
                                    onPressed: showAddClientDialog,
                                    icon: const Icon(Icons.person_add),
                                    label: Text(clients.isEmpty ? 'Ajouter un client' : 'Créer un nouveau client'),
                                  ),
                                ],
                              ),
                            )
                              : ListView.builder(
                                  padding: const EdgeInsets.only(bottom: 80),
                                  itemCount: filteredClients.length,
                              itemBuilder: (context, index) {
                                final client = filteredClients[index];
                                if (editingClientIndex == index) {
                                  return _buildEditingClientCard(client, index);
                                }
                                final totalDebt = clientTotalDebts[client['id']] ?? 0.0;
                                final hasDebt = totalDebt > 0;
                                final formattedTotal = _currencyFormatter.format(totalDebt);
                                final gradientColors = hasDebt
                                    ? [Colors.red.shade400, Colors.red.shade600]
                                    : [Colors.green.shade400, Colors.green.shade600];
                                return GlassContainer(
                                  borderRadius: BorderRadius.circular(18),
                                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  padding: const EdgeInsets.symmetric(horizontal: 6),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    leading: Container(
                                      width: 52,
                                      height: 52,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        gradient: LinearGradient(
                                          colors: gradientColors,
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                      ),
                                      child: const Icon(Icons.person, color: Colors.white),
                                    ),
                                    title: Text(
                                      (client['name'] ?? '').toString(),
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        if ((client['phone'] ?? '').toString().isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 4),
                                            child: Text(
                                              'Tel: ${client['phone']}',
                                              style: TextStyle(color: Colors.grey[800], fontSize: 13),
                                            ),
                                          ),
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: hasDebt ? Colors.red.shade50 : Colors.green.shade50,
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            hasDebt ? 'Dette: $formattedTotal FCFA' : 'À jour',
                                            style: TextStyle(
                                              color: hasDebt ? Colors.red.shade700 : Colors.green.shade700,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          tooltip: 'Ajouter dette',
                                          icon: const Icon(Icons.playlist_add_outlined),
                                          onPressed: () => showAddDebtDialog(client['id'] as int, client['name'] as String),
                                        ),
                                        IconButton(
                                          tooltip: 'Modifier',
                                          icon: const Icon(Icons.edit_outlined),
                                          onPressed: () => _startInlineClientEdit(index),
                                        ),
                                        IconButton(
                                          tooltip: 'Supprimer',
                                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                          onPressed: () => _confirmDeleteClient(client),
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
                FutureBuilder<List<Map<String, dynamic>>>(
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
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              onPressed: () => _tabController.animateTo(0),
                              icon: const Icon(Icons.person_add_alt),
                              label: const Text('Ajouter une dette'),
                            ),
                          ],
                        ),
                      );
                    }
                    final debts = snapshot.data!;
                    final totalDebt = debts.fold<double>(
                      0,
                      (sum, debt) => sum + ((debt['amount'] as num?)?.toDouble() ?? 0),
                    );
                    return Column(
                      children: [
                        GlassContainer(
                          borderRadius: BorderRadius.circular(22),
                          margin: const EdgeInsets.all(12),
                          padding: const EdgeInsets.all(16),
                          gradient: LinearGradient(
                            colors: [Colors.red.shade100, Colors.orange.shade100],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          child: Column(
                            children: [
                              const Text('Total à recouvrer', style: TextStyle(fontSize: 14, color: Colors.grey)),
                              const SizedBox(height: 8),
                              Text(
                                '${totalDebt.toStringAsFixed(0)} FCFA',
                                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.red),
                              ),
                            ],
                          ),
                        ),
                            Expanded(
                              child: ListView.builder(
                                padding: const EdgeInsets.only(bottom: 80),
                                itemCount: debts.length,
                            itemBuilder: (context, index) {
                              final debt = debts[index];
                              if (editingDebtIndex == index) {
                                return GlassContainer(
                                  borderRadius: BorderRadius.circular(18),
                                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      TextField(
                                        controller: inlineDebtAmountController,
                                        decoration: const InputDecoration(labelText: 'Montant'),
                                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      ),
                                      const SizedBox(height: 8),
                                      TextField(
                                        controller: inlineDebtReasonController,
                                        decoration: const InputDecoration(labelText: 'Raison'),
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          TextButton(
                                            onPressed: _cancelInlineDebtEdit,
                                            child: const Text('Annuler'),
                                          ),
                                          const SizedBox(width: 12),
                                          ElevatedButton(
                                            onPressed: () => _saveInlineDebtEdit(debt),
                                            child: const Text('Enregistrer'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              }
                              final amountValue = (debt['amount'] as num?)?.toDouble() ?? 0;
                              final formattedAmount = _currencyFormatter.format(amountValue);
                              return GlassContainer(
                                borderRadius: BorderRadius.circular(18),
                                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  leading: Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.orange.shade400,
                                          Colors.red.shade400,
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                    ),
                                    child: Center(
                                      child: Text(
                                        formattedAmount,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                  title: Text.rich(
                                    TextSpan(
                                      children: [
                                        TextSpan(
                                          text: '${_resolveClientName(debt)}\n',
                                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                                        ),
                                        TextSpan(
                                          text: '$formattedAmount FCFA',
                                          style: TextStyle(
                                            color: Colors.red.shade600,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  subtitle: Builder(
                                    builder: (context) {
                                      final reason = (debt['reason'] ?? 'Sans raison').toString();
                                      final formattedDate = _formatDebtDate(debt);
                                      return Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const SizedBox(height: 4),
                                          Text(
                                            reason,
                                            style: TextStyle(color: Colors.grey[800], fontSize: 13),
                                          ),
                                          if (formattedDate != null)
                                            Row(
                                              children: [
                                                Icon(Icons.access_time, size: 14, color: Colors.grey[600]),
                                                const SizedBox(width: 4),
                                                Text(
                                                  formattedDate,
                                                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                                ),
                                              ],
                                            ),
                                        ],
                                      );
                                    },
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Modifier',
                                        icon: const Icon(Icons.edit_outlined),
                                        onPressed: () => _startInlineDebtEdit(index, debt),
                                      ),
                                      IconButton(
                                        tooltip: 'Supprimer',
                                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                        onPressed: () => _deleteDebt(debt['id'] as int),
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
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 70),
        child: FloatingActionButton(
          onPressed: showAddClientDialog,
          tooltip: 'Ajouter un client',
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white.withOpacity(0.9)),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
