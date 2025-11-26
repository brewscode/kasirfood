import 'package:flutter/material.dart';
import '../../repositories/order_repository.dart';
import 'sales_report_detail_page.dart';

class SalesReportPage extends StatefulWidget {
  const SalesReportPage({super.key});

  @override
  State<SalesReportPage> createState() => _SalesReportPageState();
}

class _SalesReportPageState extends State<SalesReportPage>
    with SingleTickerProviderStateMixin {
  final repo = OrderRepository();

  List<Map<String, dynamic>> daily = [];
  List<Map<String, dynamic>> monthly = [];

  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final d = await repo.getDailySales();
    final m = await repo.getMonthlySales();

    setState(() {
      daily = d;
      monthly = m;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Sales Report"),
          bottom: TabBar(
            // indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
            unselectedLabelStyle: const TextStyle(fontSize: 16),
            // labelColor: Colors.white,
            // unselectedLabelColor: Colors.white70,
            tabs: const [
              Tab(text: "Harian"),
              Tab(text: "Bulanan"),
            ],
          ),
        ),

        // TAB CONTENT
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(children: [_buildDailySales(), _buildMonthlySales()]),
      ),
    );
  }

  // -------------------------------
  // TAB HARIAN
  // -------------------------------
  Widget _buildDailySales() {
    if (daily.isEmpty) {
      return const Center(child: Text("Belum ada penjualan"));
    }

    return ListView(
      children: daily.map((d) {
        final date = d["date"];
        final orders = d["total_orders"];
        final total = (d["total_sales"] ?? 0).toInt();

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ListTile(
            title: Text(
              date,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text("Order: $orders"),
            trailing: Text(
              "Rp $total",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SalesReportDetailPage(date: date),
                ),
              );
            },
          ),
        );
      }).toList(),
    );
  }

  // -------------------------------
  // TAB BULANAN
  // -------------------------------
  Widget _buildMonthlySales() {
    if (monthly.isEmpty) {
      return const Center(child: Text("Belum ada penjualan"));
    }

    return ListView(
      children: monthly.map((m) {
        final month = m["month"];
        final orders = m["total_orders"];
        final total = (m["total_sales"] ?? 0).toInt();

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ListTile(
            title: Text(
              month,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text("Order: $orders"),
            trailing: Text(
              "Rp $total",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        );
      }).toList(),
    );
  }
}
