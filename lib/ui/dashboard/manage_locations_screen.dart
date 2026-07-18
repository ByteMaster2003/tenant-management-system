import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/pg_provider.dart';
import '../../data/models/pg_location_model.dart';

class ManageLocationsScreen extends StatelessWidget {
  const ManageLocationsScreen({super.key});

  void _showLocationDialog(BuildContext context, {PGLocation? existingLocation}) {
    final nameController = TextEditingController(text: existingLocation?.name ?? '');
    final addressController = TextEditingController(text: existingLocation?.address ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(existingLocation == null ? 'Add Location' : 'Edit Location'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Location Name')),
            TextField(controller: addressController, decoration: const InputDecoration(labelText: 'Full Address')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.isNotEmpty) {
                final provider = Provider.of<PGProvider>(context, listen: false);
                if (existingLocation == null) {
                  provider.addPGLocation(PGLocation(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    name: nameController.text,
                    address: addressController.text,
                  ));
                } else {
                  provider.updatePGLocation(PGLocation(
                    id: existingLocation.id,
                    name: nameController.text,
                    address: addressController.text,
                  ));
                }
                Navigator.pop(context);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Locations')),
      body: Consumer(
        builder: (context, PGProvider provider, child) {
          if (provider.pgLocations.isEmpty) {
            return const Center(child: Text('No locations added.'));
          }
          return ListView.builder(
            itemCount: provider.pgLocations.length,
            itemBuilder: (context, index) {
              final pg = provider.pgLocations[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: ListTile(
                  leading: const Icon(Icons.business, color: Colors.indigo),
                  title: Text(pg.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(pg.address),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => _showLocationDialog(context, existingLocation: pg),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => provider.deletePGLocation(pg.id),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showLocationDialog(context),
        icon: const Icon(Icons.add_location_alt),
        label: const Text('Add Location'),
      ),
    );
  }
}
