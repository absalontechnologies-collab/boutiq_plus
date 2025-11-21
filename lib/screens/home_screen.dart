import 'package:flutter/material.dart';
import 'stock_screen.dart';
import 'debt_screen.dart';
import 'sales_screen.dart';
import 'package:intl/intl.dart';
import '../widgets/app_background.dart';
import '../widgets/glass.dart';
import '../models/product.dart';
import '../models/analytics.dart';
import '../services/business_flow_service.dart';
import '../services/database_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  late final List<Widget> _screens = [
    const _DashboardScreen(),
    const StockScreen(),
    const DebtScreen(),
    const SalesScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const AppBackground(),
        Scaffold(
          backgroundColor: Colors.transparent,
          extendBody: true,
          appBar: _currentIndex == 0
              ? AppBar(
                  title: const Text('SamaYeuf'),
                  centerTitle: true,
                  elevation: 0,
                  backgroundColor: Colors.transparent,
                  flexibleSpace: const GlassChromeBar(
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
                  ),
                )
              : null,
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: KeyedSubtree(
              key: ValueKey(_currentIndex),
              child: _screens[_currentIndex],
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: GlassContainer(
                borderRadius: BorderRadius.circular(26),
                padding: EdgeInsets.zero,
                blur: 24,
                child: NavigationBar(
                  height: 70,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  indicatorColor: Colors.deepPurple.withOpacity(0.15),
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                  selectedIndex: _currentIndex,
                  onDestinationSelected: (index) => setState(() => _currentIndex = index),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home, color: Colors.deepPurple),
                      label: 'Dashboard',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.inventory_2_outlined),
                      selectedIcon: Icon(Icons.inventory_2, color: Colors.deepPurple),
                      label: 'Stock',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.people_outline),
                      selectedIcon: Icon(Icons.people, color: Colors.deepPurple),
                      label: 'Dettes',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.receipt_long_outlined),
                      selectedIcon: Icon(Icons.receipt_long, color: Colors.deepPurple),
                      label: 'Ventes',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DashboardScreen extends StatefulWidget {
  const _DashboardScreen({Key? key}) : super(key: key);

  @override
  State<_DashboardScreen> createState() => __DashboardScreenState();
}

class __DashboardScreenState extends State<_DashboardScreen> {
  final BusinessFlowService _flowService = const BusinessFlowService();
  DailyReport? _dailyReport;
  double _dailyRevenue = 0.0;
  bool _isLoading = true;
  int _productCount = 0;
  int _clientCount = 0;
  double _pendingDebtTotal = 0.0;
  int _dailySalesCount = 0;
  List<Product> _lowStockProducts = [];
  List<Map<String, dynamic>> _topProducts = [];
  Map<String, dynamic>? _stockOverview;
  List<String> _categories = [];
  static const List<String> _segments = [
    'Boutique',
    'Fruitier',
    'Pharmacie',
    'Couture',
    'Téléphonie',
    'Digital market',
  ];
  static const List<String> _residentNeeds = [
    'Pain & petit dej',
    'Fruits & légumes',
    'Pharmacie',
    'Orange Money',
    'Livraison express',
  ];
  final NumberFormat _currencyFormatter = NumberFormat("#,##0", "fr_FR");

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    try {
      final dailyReportFuture = _flowService.loadDailyReport();
      final lowStockFuture = _flowService.loadLowStockProducts();
      final productsFuture = _flowService.fetchProducts();
      final clientsFuture = DatabaseService.getClients();
      final debtsFuture = DatabaseService.getDebts();
      final topProductsFuture = DatabaseService.getTopSellingProducts(days: 21, limit: 4);
      final stockOverviewFuture = DatabaseService.getStockOverview();
      final salesFuture = () async {
        final today = DateTime.now();
        final startOfDay = DateTime(today.year, today.month, today.day);
        final endOfDay = startOfDay.add(const Duration(days: 1));
        return DatabaseService.getSalesByDateRange(
          startOfDay.toIso8601String(),
          endOfDay.toIso8601String(),
        );
      }();

      final dailyReport = await dailyReportFuture;
      final lowStock = await lowStockFuture;
      final products = await productsFuture;
      final clients = await clientsFuture;
      final debts = await debtsFuture;
      final topProducts = await topProductsFuture;
      final stockOverview = await stockOverviewFuture;
      final sales = await salesFuture;

      final revenue = dailyReport.totalRevenue;
      final pendingDebt = debts.fold<double>(
        0,
        (sum, debt) => sum + ((debt['amount'] as num?)?.toDouble() ?? 0),
      );
      final categorySet = <String>{
        for (final product in products)
          if (product.category.trim().isNotEmpty) product.category,
      };

      setState(() {
        _dailyReport = dailyReport;
        _dailyRevenue = revenue;
        _productCount = products.length;
        _clientCount = clients.length;
        _pendingDebtTotal = pendingDebt;
        _dailySalesCount = sales.length;
        _lowStockProducts = lowStock;
        _topProducts = topProducts;
        _stockOverview = stockOverview;
        _categories = categorySet.toList()..sort();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Widget _buildCard(BuildContext context,
      {required Color color,
      required IconData icon,
      required String title,
      required String subtitle}) {
    return GlassContainer(
      borderRadius: BorderRadius.circular(18),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withOpacity(0.18),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(subtitle, style: TextStyle(color: Colors.grey[600], fontSize: 13), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
        ],
      ),
    );
  }

  Widget _buildSummaryRow() {
    Widget metricTile(IconData icon, String label, String value, Color color) {
      return SizedBox(
        width: 120,
        child: GlassContainer(
          borderRadius: BorderRadius.circular(18),
          padding: const EdgeInsets.all(14),
          blur: 14,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 8),
              Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          metricTile(Icons.inventory_2, 'Produits', '$_productCount', Colors.blue),
          const SizedBox(width: 12),
          metricTile(Icons.people, 'Clients', '$_clientCount', Colors.teal),
          const SizedBox(width: 12),
          metricTile(Icons.receipt_long, 'Dettes en attente', '${_currencyFormatter.format(_pendingDebtTotal)} FCFA', Colors.red),
        ],
      ),
    );
  }

  Widget _buildSegmentChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: _segments
          .map(
            (segment) => Chip(
              label: Text(segment),
              avatar: const Icon(Icons.store_mall_directory, size: 16),
              backgroundColor: Colors.white.withOpacity(0.7),
            ),
          )
          .toList(),
    );
  }

  Widget _buildCategoryChips() {
    if (_categories.isEmpty) return const SizedBox();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _categories
            .map(
              (category) => Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.deepPurple.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  category,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return GlassContainer(
      borderRadius: BorderRadius.circular(22),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: Colors.deepPurple.withOpacity(0.12),
                child: Icon(icon, color: Colors.deepPurple),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildDailyReportCard() {
    final inventoryValue = _dailyReport != null
        ? _currencyFormatter.format(_dailyReport!.inventoryValue.round())
        : _stockOverview != null
            ? _currencyFormatter.format((_stockOverview!['inventoryValue'] as double?)?.round() ?? 0)
            : '0';
    return _buildSectionCard(
      icon: Icons.analytics_outlined,
      title: 'Rapport journalier',
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _reportMetric('Recettes', '${_currencyFormatter.format(_dailyRevenue)} FCFA', Colors.indigo),
            _reportMetric('Ventes', '$_dailySalesCount', Colors.teal),
            _reportMetric('Valeur stock', '$inventoryValue FCFA', Colors.orange),
          ],
        ),
      ],
    );
  }

  Widget _reportMetric(String label, String value, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildLowStockCard() {
    final alerts = _lowStockProducts;
    final threshold = (_stockOverview?['threshold'] as int?) ?? _flowService.lowStockThreshold;
    return _buildSectionCard(
      icon: Icons.warning_amber_outlined,
      title: 'Alertes de rupture (<= $threshold en stock)',
      children: alerts.isEmpty
          ? [
              Text(
                'Stock sécurisé pour la journée.',
                style: TextStyle(color: Colors.green[700], fontWeight: FontWeight.w600),
              ),
            ]
          : alerts
              .map(
                (product) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          product.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('Qté ${product.availableQuantity}'),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
    );
  }

  Widget _buildTopProductsCard() {
    final items = _topProducts;
    return _buildSectionCard(
      icon: Icons.rocket_launch_outlined,
      title: 'Produits phares (rotation rapide)',
      children: items.isEmpty
          ? [
              Text(
                'Pas encore assez de ventes pour dégager une tendance.',
                style: TextStyle(color: Colors.grey[700]),
              ),
            ]
          : items
              .map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (item['name'] ?? 'Produit').toString(),
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              'Catégorie : ${(item['category'] ?? 'non renseignée').toString()}',
                              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${item['soldQuantity'] ?? 0} vendus',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${_currencyFormatter.format(((item['totalSales'] as num?)?.toDouble() ?? 0).round())} FCFA',
                            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
    );
  }

  Widget _buildResidentNeedsCard() {
    return _buildSectionCard(
      icon: Icons.bolt_outlined,
      title: 'Plateforme locale pour les habitants',
      children: [
        Text(
          'Mettez en avant vos services quotidiens (livraison, Orange Money, pharmacie d’urgence…).',
          style: TextStyle(fontSize: 13, color: Colors.grey[700]),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _residentNeeds
              .map(
                (need) => Chip(
                  label: Text(need),
                  backgroundColor: Colors.deepPurple.withOpacity(0.12),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _buildBoutiqueTemoinCard() {
    return _buildSectionCard(
      icon: Icons.flag_outlined,
      title: 'Boutique témoin & modèle économique',
      children: [
        Text(
          'Choisissez un commerce pilote (boutique, pharmacie, couture…) pour tester les nouvelles fonctionnalités.',
          style: TextStyle(fontSize: 13, color: Colors.grey[700]),
        ),
        const SizedBox(height: 8),
        Text(
          'Proposez un modèle simple (adhésion mensuelle ou parts) pour financer l’outil et fédérer les commerçants.',
          style: TextStyle(fontSize: 13, color: Colors.grey[700]),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: () {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Astuce: identifiez un commerce pilote pour tester vos flux.'),
                duration: Duration(seconds: 2),
              ),
            );
          },
          icon: const Icon(Icons.check_circle_outline),
          label: const Text('Planifier un test terrain'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 8),
            Image.asset(
              'assets/images/logo-SamaYeuf.png',
              height: 100,
              width: 100,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(Icons.storefront, size: 100, color: Colors.blue);
              },
            ),
            const SizedBox(height: 12),
            const Text(
              'Bienvenue dans SamaYeuf',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Gestion rapide pour tous les commerces de proximité',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.black54),
            ),
            const SizedBox(height: 16),
            _buildSegmentChips(),
            const SizedBox(height: 12),
            _buildCategoryChips(),
            const SizedBox(height: 20),
                        _isLoading
                            ? const CircularProgressIndicator()
                            : _buildCard(
                                context,
                                color: Colors.amber,
                                icon: Icons.trending_up,
                                title: 'Recettes du jour',
                                subtitle: '${_currencyFormatter.format(_dailyRevenue)} FCFA',
                              ),
            const SizedBox(height: 20),
            Column(
              children: [
                _buildSummaryRow(),
                const SizedBox(height: 18),
                _buildDailyReportCard(),
                const SizedBox(height: 18),
                _buildLowStockCard(),
                const SizedBox(height: 18),
                _buildTopProductsCard(),
                const SizedBox(height: 18),
                _buildResidentNeedsCard(),
                const SizedBox(height: 18),
                _buildBoutiqueTemoinCard(),
                const SizedBox(height: 18),
                _buildCard(
                  context,
                  color: Colors.blue,
                  icon: Icons.inventory,
                  title: 'Gestion du stock',
                  subtitle: 'Consulter et mettre à jour les articles',
                ),
                const SizedBox(height: 12),
                _buildCard(
                  context,
                  color: Colors.green,
                  icon: Icons.people,
                  title: 'Suivi des dettes',
                  subtitle: 'Gérer les clients et les paiements',
                ),
                const SizedBox(height: 12),
                _buildCard(
                  context,
                  color: Colors.orange,
                  icon: Icons.receipt,
                  title: 'Ventes À venir',
                  subtitle: 'Préparer les ventes et les reçus',
                ),
              ].map((w) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: w,
                  )).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

