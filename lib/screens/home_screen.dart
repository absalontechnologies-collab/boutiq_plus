import 'package:flutter/material.dart';
import 'stock_screen.dart';
import 'debt_screen.dart';
import 'sales_screen.dart';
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('BoutiQ+'),
        centerTitle: true,
      ),
      body: _screens[_currentIndex],
      extendBody: false,
      bottomNavigationBar: SafeArea(
        child: BottomNavigationBar(
          backgroundColor: Colors.white,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: Colors.deepPurple,
          unselectedItemColor: Colors.grey,
          showUnselectedLabels: true,
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory),
            label: 'Stock',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Dettes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.point_of_sale),
            label: 'Ventes',
          ),
        ],
        ),
      ),
    );
  }
}

class _DashboardScreen extends StatefulWidget {
  const _DashboardScreen({Key? key}) : super(key: key);

  @override
  State<_DashboardScreen> createState() => __DashboardScreenState();
}

class __DashboardScreenState extends State<_DashboardScreen> {
  double _dailyRevenue = 0.0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDailyRevenue();
  }

  Future<void> _loadDailyRevenue() async {
    try {
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));
      
      final sales = await DatabaseService.getSalesByDateRange(
        startOfDay.toIso8601String(),
        endOfDay.toIso8601String(),
      );
      
      double total = 0.0;
      for (final sale in sales) {
        final saleTotal = sale['total'];
        if (saleTotal != null) {
          total += (saleTotal is int ? saleTotal.toDouble() : saleTotal as double);
        }
      }
      
      setState(() {
        _dailyRevenue = total;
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
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 6,
            offset: const Offset(0, 3),
          )
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withOpacity(0.14),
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

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 8),
            const Icon(Icons.storefront, size: 100, color: Colors.blue),
            const SizedBox(height: 12),
            const Text(
              'Bienvenue dans BoutiQ+',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Gestion facile pour boutiques à Dakar',
              style: TextStyle(fontSize: 14, color: Colors.black54),
            ),
            const SizedBox(height: 20),

            // KPI : Recettes du jour
            _isLoading
                ? const CircularProgressIndicator()
                : _buildCard(
                    context,
                    color: Colors.amber,
                    icon: Icons.trending_up,
                    title: 'Recettes du jour',
                    subtitle: '${_dailyRevenue.toStringAsFixed(0)} FCFA',
                  ),
            
            const SizedBox(height: 20),

            Column(
              children: [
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
