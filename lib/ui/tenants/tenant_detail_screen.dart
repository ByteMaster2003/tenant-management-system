import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:tenant_management_system/providers/tenant_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models/tenant_model.dart';
import '../../providers/payment_provider.dart';
import '../payments/add_payment_screen.dart';
import 'edit_tenant_screen.dart';
import 'document_viewer_screen.dart';

class TenantDetailScreen extends StatefulWidget {
  final Tenant tenant;

  const TenantDetailScreen({super.key, required this.tenant});

  @override
  State createState() => _TenantDetailScreenState();
}

class _TenantDetailScreenState extends State<TenantDetailScreen> {
  late Tenant _currentTenant;

  @override
  void initState() {
    super.initState();
    _currentTenant = widget.tenant;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<PaymentProvider>(context, listen: false)
          .fetchPaymentsForTenant(_currentTenant.id);
    });
  }

  Future _launchWhatsApp(String phone) async {
    final Uri whatsappUri = Uri.parse('https://wa.me/$phone');

    if (await canLaunchUrl(whatsappUri)) {
      await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open WhatsApp.')),
        );
      }
    }
  }

  Future _confirmDelete() async {
    final confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Tenant?'),
        content: const Text('This will permanently delete the tenant and their payment history.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await Provider.of<TenantProvider>(context, listen: false).deleteTenant(_currentTenant.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tenant Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              final updatedTenant = await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => EditTenantScreen(tenant: _currentTenant)),
              );
              if (updatedTenant != null) {
                setState(() => _currentTenant = updatedTenant);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.redAccent),
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            // Header Profile Section
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: Colors.indigo.shade100,
                    backgroundImage: _currentTenant.profilePhotoPath != null
                        ? FileImage(File(_currentTenant.profilePhotoPath!))
                        : null,
                    child: _currentTenant.profilePhotoPath == null
                        ? Text(
                      _currentTenant.name.isNotEmpty
                          ? _currentTenant.name[0].toUpperCase()
                          : '?',
                      style: const TextStyle(fontSize: 48, color: Colors.indigo),
                    )
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _currentTenant.name,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Room: ${_currentTenant.roomNumber}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey[700]),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.chat, color: Colors.green),
                    label: Text('Message ${_currentTenant.phoneNumber}'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.green.shade700,
                      side: BorderSide(color: Colors.green.shade300),
                    ),
                    onPressed: () => _launchWhatsApp(_currentTenant.phoneNumber),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Details Card
            const Text('Occupancy Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    _buildDetailRow(Icons.attach_money, 'Agreed Rent', '\$${_currentTenant.agreedRent.toStringAsFixed(2)}'),
                    const Divider(),
                    _buildDetailRow(Icons.calendar_today, 'Join Date (Billing)', DateFormat('MMM dd, yyyy').format(DateTime.parse(_currentTenant.joinDate))),
                    const Divider(),
                    _buildDetailRow(Icons.group, 'Details', _currentTenant.occupancyDetails.isEmpty ? 'Not specified' : _currentTenant.occupancyDetails),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Attached Documents Section
            const Text('Attached Documents', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (_currentTenant.documentPaths.isEmpty)
              const Text('No documents attached.', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic))
            else
              Card(
                elevation: 2,
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _currentTenant.documentPaths.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final path = _currentTenant.documentPaths[index];
                    final fileName = p.basename(path);
                    return ListTile(
                      leading: const Icon(Icons.insert_drive_file, color: Colors.indigo),
                      title: Text(fileName),
                      trailing: const Icon(Icons.open_in_new, size: 20),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => DocumentViewerScreen(filePath: path),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            const SizedBox(height: 24),

            // Payment History Section
            const Text('Payment History', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Consumer(
              builder: (context, PaymentProvider provider, child) {
                final payments = provider.tenantPayments;

                if (payments.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('No payments logged yet.', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)),
                  );
                }

                return Card(
                  elevation: 2,
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: payments.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final payment = payments[index];
                      final dateParsed = DateTime.parse(payment.paymentDate);

                      Color statusColor = Colors.green;
                      if (payment.status == 'Partial') statusColor = Colors.orange;
                      if (payment.status == 'Pending') statusColor = Colors.red;

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: statusColor.withOpacity(0.2),
                          child: Icon(Icons.attach_money, color: statusColor),
                        ),
                        title: Text(payment.monthYear, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('Paid on: ${DateFormat('MMM dd, yyyy').format(dateParsed)}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (payment.proofPath != null)
                              IconButton(
                                icon: const Icon(Icons.receipt, color: Colors.indigo),
                                tooltip: 'View Receipt',
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => DocumentViewerScreen(filePath: payment.proofPath!),
                                    ),
                                  );
                                },
                              ),
                            const SizedBox(width: 8),
                            Text(
                                '\$${payment.amountPaid.toStringAsFixed(2)}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddPaymentScreen(
                tenantId: _currentTenant.id,
                defaultRentAmount: _currentTenant.agreedRent,
              ),
            ),
          );
        },
        icon: const Icon(Icons.add_card),
        label: const Text('Log Rent'),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: Colors.grey[600]),
          const SizedBox(width: 16),
          Text(label, style: const TextStyle(fontSize: 16, color: Colors.grey)),
          const Spacer(),
          Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
