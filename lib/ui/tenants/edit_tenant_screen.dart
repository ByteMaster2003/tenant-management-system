import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:tenant_management_system/providers/tenant_provider.dart';

import '../../providers/pg_provider.dart';
import '../../data/models/tenant_model.dart';

class EditTenantScreen extends StatefulWidget {
  final Tenant tenant;

  const EditTenantScreen({super.key, required this.tenant});

  @override
  State createState() => _EditTenantScreenState();
}

class _EditTenantScreenState extends State<EditTenantScreen> {
  final _formKey = GlobalKey<FormState>();
  late Tenant _currentTenant;

  String? _selectedPgId;
  late String _name;
  late String _phoneNumber;
  late String _roomNumber;
  late double _agreedRent;
  late String _occupancyDetails;
  late DateTime _joinDate;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _currentTenant = widget.tenant;

    _selectedPgId = _currentTenant.pgId;
    _name = _currentTenant.name;
    _phoneNumber = _currentTenant.phoneNumber;
    _roomNumber = _currentTenant.roomNumber;
    _agreedRent = _currentTenant.agreedRent;
    _occupancyDetails = _currentTenant.occupancyDetails;
    _joinDate = DateTime.parse(_currentTenant.joinDate);
  }

  Future _submitUpdate() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    setState(() => _isLoading = true);

    final updatedTenant = Tenant(
      id: _currentTenant.id,
      pgId: _selectedPgId,
      roomNumber: _roomNumber,
      name: _name,
      phoneNumber: _phoneNumber,
      joinDate: _joinDate.toIso8601String(),
      agreedRent: _agreedRent,
      occupancyDetails: _occupancyDetails,
      profilePhotoPath: _currentTenant.profilePhotoPath, // Keeping existing files for MVP
      documentPaths: _currentTenant.documentPaths,
    );

    await Provider.of<TenantProvider>(context, listen: false).updateTenant(updatedTenant);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tenant updated successfully')));
      Navigator.pop(context, updatedTenant);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Tenant')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            const SizedBox(height: 16),
            Consumer(
              builder: (context, PGProvider pgProvider, child) {
                return DropdownButtonFormField(
                  value: _selectedPgId,
                  decoration: const InputDecoration(
                    labelText: 'PG Location',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.business),
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('No location attached')),
                    ...pgProvider.pgLocations.map((pg) => DropdownMenuItem(
                      value: pg.id,
                      child: Text(pg.name),
                    ))
                  ],
                  onChanged: (val) => setState(() => _selectedPgId = val as String?),
                );
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: _name,
              decoration: const InputDecoration(labelText: 'Full Name', border: OutlineInputBorder()),
              validator: (value) => value!.isEmpty ? 'Required' : null,
              onSaved: (value) => _name = value!,
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: _phoneNumber,
              decoration: const InputDecoration(labelText: 'WhatsApp Phone Number', border: OutlineInputBorder()),
              keyboardType: TextInputType.phone,
              validator: (value) => value!.isEmpty ? 'Required' : null,
              onSaved: (value) => _phoneNumber = value!,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: _roomNumber,
                    decoration: const InputDecoration(labelText: 'Room Number', border: OutlineInputBorder()),
                    validator: (value) => value!.isEmpty ? 'Required' : null,
                    onSaved: (value) => _roomNumber = value!,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    initialValue: _agreedRent.toStringAsFixed(2),
                    decoration: const InputDecoration(labelText: 'Agreed Rent', border: OutlineInputBorder()),
                    keyboardType: TextInputType.number,
                    validator: (value) => value!.isEmpty ? 'Required' : null,
                    onSaved: (value) => _agreedRent = double.parse(value!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Join Date (Billing Cycle)'),
              subtitle: Text(
                DateFormat('MMMM dd, yyyy').format(_joinDate),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.indigo),
              ),
              trailing: const Icon(Icons.calendar_month),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _joinDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (picked != null) {
                  setState(() => _joinDate = picked);
                }
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: _occupancyDetails,
              decoration: const InputDecoration(labelText: 'Occupancy Details', border: OutlineInputBorder()),
              onSaved: (value) => _occupancyDetails = value ?? '',
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _submitUpdate,
              style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
              child: const Text('Update Tenant', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
