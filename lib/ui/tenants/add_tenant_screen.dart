import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../providers/tenant_provider.dart';
import '../../providers/pg_provider.dart';
import '../../data/models/tenant_model.dart';

class AddTenantScreen extends StatefulWidget {
  const AddTenantScreen({super.key});

  @override
  State<AddTenantScreen> createState() => _AddTenantScreenState();
}

class _AddTenantScreenState extends State<AddTenantScreen> {
  final _formKey = GlobalKey<FormState>();

  String? _selectedPgId;
  String _name = '';
  String _phoneNumber = '';
  String _roomNumber = '';
  double _agreedRent = 0.0;
  String _occupancyDetails = '';
  DateTime _joinDate = DateTime.now();

  File? _profileImage;
  final List<File> _documents = [];
  bool _isLoading = false;

  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source, {required bool isProfile}) async {
    final XFile? pickedFile = await _picker.pickImage(source: source);
    if (pickedFile != null) {
      setState(() {
        if (isProfile) {
          _profileImage = File(pickedFile.path);
        } else {
          _documents.add(File(pickedFile.path));
        }
      });
    }
  }

  Future<void> _pickPdfFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result != null) {
      setState(() {
        _documents.addAll(result.paths.map((path) => File(path!)).toList());
      });
    }
  }

  void _showDocumentPickerMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('Attach Document', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.indigo),
              title: const Text('Take Photo (Camera)'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera, isProfile: false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.indigo),
              title: const Text('Upload Image (Gallery)'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery, isProfile: false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf, color: Colors.indigo),
              title: const Text('Upload Document (PDF)'),
              onTap: () {
                Navigator.pop(context);
                _pickPdfFile();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    setState(() => _isLoading = true);

    final provider = Provider.of<TenantProvider>(context, listen: false);

    String? permanentPhotoPath;
    if (_profileImage != null) {
      permanentPhotoPath = await provider.saveFileLocally(_profileImage!, 'profiles');
    }

    List<String> permanentDocPaths = [];
    for (var doc in _documents) {
      String savedPath = await provider.saveFileLocally(doc, 'documents');
      permanentDocPaths.add(savedPath);
    }

    final newTenant = Tenant(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      pgId: _selectedPgId, // Optional location
      roomNumber: _roomNumber,
      name: _name,
      phoneNumber: _phoneNumber,
      joinDate: _joinDate.toIso8601String(), // Saved as ISO string for SQLite
      agreedRent: _agreedRent,
      occupancyDetails: _occupancyDetails,
      profilePhotoPath: permanentPhotoPath,
      documentPaths: permanentDocPaths,
    );

    await provider.addTenant(newTenant);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tenant saved successfully')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Tenant')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            // Profile Photo Picker
            Center(
              child: GestureDetector(
                onTap: () => _pickImage(ImageSource.camera, isProfile: true),
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.grey[300],
                  backgroundImage: _profileImage != null ? FileImage(_profileImage!) : null,
                  child: _profileImage == null
                      ? const Icon(Icons.camera_alt, size: 40, color: Colors.grey)
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Optional PG Location Dropdown
            Consumer<PGProvider>(
              builder: (context, pgProvider, child) {
                return DropdownButtonFormField<String?>(
                  value: _selectedPgId,
                  decoration: const InputDecoration(
                    labelText: 'PG Location (Optional)',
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
                  onChanged: (val) => setState(() => _selectedPgId = val),
                );
              },
            ),
            const SizedBox(height: 16),

            // Name and Phone
            TextFormField(
              decoration: const InputDecoration(labelText: 'Full Name', border: OutlineInputBorder()),
              validator: (value) => value!.isEmpty ? 'Required' : null,
              onSaved: (value) => _name = value!,
            ),
            const SizedBox(height: 16),

            TextFormField(
              decoration: const InputDecoration(
                labelText: 'WhatsApp Phone Number',
                border: OutlineInputBorder(),
                hintText: 'e.g., 919876543210 (include country code)',
              ),
              keyboardType: TextInputType.phone,
              validator: (value) => value!.isEmpty ? 'Required' : null,
              onSaved: (value) => _phoneNumber = value!,
            ),
            const SizedBox(height: 16),

            // Room and Rent
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    decoration: const InputDecoration(labelText: 'Room Number', border: OutlineInputBorder()),
                    validator: (value) => value!.isEmpty ? 'Required' : null,
                    onSaved: (value) => _roomNumber = value!,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    decoration: const InputDecoration(labelText: 'Agreed Rent', border: OutlineInputBorder()),
                    keyboardType: TextInputType.number,
                    validator: (value) => value!.isEmpty ? 'Required' : null,
                    onSaved: (value) => _agreedRent = double.parse(value!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Join Date (Billing Cycle)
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

            // Occupancy Details
            TextFormField(
              decoration: const InputDecoration(labelText: 'Occupancy Details (e.g., Student, Working)', border: OutlineInputBorder()),
              onSaved: (value) => _occupancyDetails = value ?? '',
            ),
            const SizedBox(height: 24),

            // Document Picker
            OutlinedButton.icon(
              onPressed: _showDocumentPickerMenu,
              icon: const Icon(Icons.add_a_photo),
              label: const Text('Scan/Attach Identity Documents'),
            ),
            if (_documents.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('${_documents.length} document(s) attached', style: const TextStyle(color: Colors.green)),
            ],

            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _submitForm,
              style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
              child: const Text('Save Tenant', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
