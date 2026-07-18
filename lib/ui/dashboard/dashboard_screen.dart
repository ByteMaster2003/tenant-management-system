import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers/tenant_provider.dart';
import '../tenants/add_tenant_screen.dart';
import '../tenants/tenant_detail_screen.dart';
import '../analytics/analytics_screen.dart';
import 'manage_locations_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  Future _launchWhatsApp(BuildContext context, String phone) async {
    // WhatsApp deep link schema. Note: Best practice is to include country code in the saved phone number.
    final Uri whatsappUri = Uri.parse('whatsapp://send?phone=$phone');

    if (await canLaunchUrl(whatsappUri)) {
      await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open WhatsApp. Is it installed?')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tenant Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.location_city),
            tooltip: 'Manage Locations',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageLocationsScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: 'Analytics',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AnalyticsScreen())),
          ),
        ],
      ),
      body: Consumer(
        builder: (context, TenantProvider provider, child) {
          final tenants = provider.allTenants;

          if (tenants.isEmpty) {
            return const Center(child: Text('No tenants found. Tap + to add one.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(8.0),
            itemCount: tenants.length,
            itemBuilder: (context, index) {
              final tenant = tenants[index];

              // Read the pre-calculated due status
              final isDue = provider.tenantDueStatus[tenant.id] ?? false;

              // Dynamic styling based on status
              final statusColor = isDue ? Colors.red : Colors.green;
              final statusText = isDue ? 'Rent Due' : 'Up to date';
              final cardBorder = isDue
                  ? BorderSide(color: Colors.red.shade300, width: 2)
                  : BorderSide(color: Colors.transparent, width: 0);

              return Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: cardBorder,
                ),
                margin: const EdgeInsets.symmetric(vertical: 6.0),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12.0),
                  leading: CircleAvatar(
                    radius: 28,
                    backgroundColor: statusColor.withOpacity(0.1),
                    backgroundImage: tenant.profilePhotoPath != null ? FileImage(File(tenant.profilePhotoPath!)) : null,
                    child: tenant.profilePhotoPath == null ? Icon(Icons.person, color: statusColor) : null,
                  ),
                  title: Text(tenant.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Room: ${tenant.roomNumber}'),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(isDue ? Icons.warning_amber_rounded : Icons.check_circle, size: 16, color: statusColor),
                            const SizedBox(width: 4),
                            Text(statusText, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  isThreeLine: true,
                  trailing: IconButton(
                    icon: const Icon(Icons.chat, color: Colors.green, size: 32),
                    tooltip: 'Message on WhatsApp',
                    onPressed: () => _launchWhatsApp(context, tenant.phoneNumber),
                  ),
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => TenantDetailScreen(tenant: tenant)));
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => AddTenantScreen()));
        },
        icon: const Icon(Icons.person_add),
        label: const Text('Add Tenant'),
      ),
    );
  }
}
