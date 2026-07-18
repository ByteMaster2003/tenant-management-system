import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/analytics_provider.dart';
import '../../providers/pg_provider.dart';
import '../../data/models/pg_location_model.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  String _selectedFilter = 'All Time';
  String? _selectedPgId; // Null means "All Locations"

  final List<String> _filters = [
    'All Time',
    'This Month',
    'Past Year',
    'Financial Year'
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyFilter('All Time');
    });
  }

  void _applyFilter(String filter) {
    setState(() => _selectedFilter = filter);

    DateTime now = DateTime.now();
    DateTime? start;
    DateTime? end = now;

    if (filter == 'This Month') {
      start = DateTime(now.year, now.month, 1);
    } else if (filter == 'Past Year') {
      start = now.subtract(const Duration(days: 365));
    } else if (filter == 'Financial Year') {
      // Assuming Financial Year starts April 1st
      int startYear = now.month >= 4 ? now.year : now.year - 1;
      start = DateTime(startYear, 4, 1);
    } else {
      start = null;
      end = null;
    }

    Provider.of<AnalyticsProvider>(context, listen: false)
        .fetchAnalytics(startDate: start, endDate: end);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Financial Analytics')),
      body: Column(
        children: [
          const SizedBox(height: 16),
          // Location Filter Dropdown
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Consumer(
              builder: (context, PGProvider pgProvider, child) {
                return DropdownButtonFormField(
                  value: _selectedPgId,
                  decoration: const InputDecoration(
                    labelText: 'Filter by Property',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.business),
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All Properties')),
                    ...pgProvider.pgLocations.map((pg) => DropdownMenuItem(
                      value: pg.id,
                      child: Text(pg.name),
                    ))
                  ],
                  onChanged: (val) {
                    setState(() => _selectedPgId = val as String?);
                    _applyFilter(_selectedFilter); // Refresh data with new location
                  },
                );
              },
            ),
          ),

          // Filter Chips Row
          SizedBox(
            height: 60,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              itemCount: _filters.length,
              itemBuilder: (context, index) {
                final filter = _filters[index];
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: FilterChip(
                    label: Text(filter),
                    selected: _selectedFilter == filter,
                    onSelected: (bool selected) {
                      if (selected) _applyFilter(filter);
                    },
                    selectedColor: Colors.indigo.shade100,
                    checkmarkColor: Colors.indigo,
                  ),
                );
              },
            ),
          ),

          // Dashboard Content
          Expanded(
            child: Consumer<AnalyticsProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Summary Cards
                      Row(
                        children: [
                          Expanded(
                            child: _buildSummaryCard(
                              context,
                              title: 'Total Earnings',
                              amount: '\$${provider.totalEarnings.toStringAsFixed(2)}',
                              icon: Icons.account_balance_wallet,
                              color: Colors.green,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildSummaryCard(
                              context,
                              title: 'Pending Rent',
                              amount: '\$${provider.pendingRent.toStringAsFixed(2)}',
                              icon: Icons.warning_amber_rounded,
                              color: Colors.orange,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),

                      const Text('Tenant-wise Statistics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),

                      if (provider.tenantStats.isEmpty)
                        const Text('No payment data available for this period.', style: TextStyle(color: Colors.grey))
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: provider.tenantStats.length,
                          itemBuilder: (context, index) {
                            final stat = provider.tenantStats[index];
                            final name = stat['name'] as String;
                            final room = stat['room_number'] as String;
                            final totalPaid = (stat['total_paid'] as num?)?.toDouble() ?? 0.0;
                            final paymentCount = stat['payment_count'] as int;

                            return Card(
                              elevation: 1,
                              margin: const EdgeInsets.only(bottom: 8.0),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.indigo.shade50,
                                  child: const Icon(Icons.person, color: Colors.indigo),
                                ),
                                title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text('Room: $room • Payments: $paymentCount'),
                                trailing: Text(
                                  '\$${totalPaid.toStringAsFixed(2)}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green),
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, {required String title, required String amount, required IconData icon, required MaterialColor color}) {
    return Card(
      elevation: 4,
      shadowColor: color.shade200,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 12),
            Text(title, style: TextStyle(fontSize: 14, color: Colors.grey.shade700)),
            const SizedBox(height: 4),
            Text(amount, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color.shade800)),
          ],
        ),
      ),
    );
  }
}
