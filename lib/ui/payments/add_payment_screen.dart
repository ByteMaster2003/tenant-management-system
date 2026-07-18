import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/payment_provider.dart';
import '../../data/models/payment_model.dart';
import 'package:intl/intl.dart';

class AddPaymentScreen extends StatefulWidget {
  final String tenantId;
  final double defaultRentAmount;

  const AddPaymentScreen({
    super.key,
    required this.tenantId,
    required this.defaultRentAmount
  });

  @override
  State<AddPaymentScreen> createState() => _AddPaymentScreenState();
}

class _AddPaymentScreenState extends State<AddPaymentScreen> {
  final _formKey = GlobalKey<FormState>();

  late double _amountPaid;
  String _status = 'Paid';
  DateTime _selectedMonth = DateTime.now();
  File? _proofFile;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _amountPaid = widget.defaultRentAmount;
  }

  Future<void> _pickProofFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );

    if (result != null) {
      setState(() {
        _proofFile = File(result.files.single.path!);
      });
    }
  }

  Future<void> _submitPayment() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    setState(() => _isLoading = true);
    final provider = Provider.of<PaymentProvider>(context, listen: false);

    String? permanentProofPath;
    if (_proofFile != null) {
      permanentProofPath = await provider.saveProofLocally(_proofFile!);
    }

    final newPayment = Payment(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      tenantId: widget.tenantId,
      monthYear: DateFormat('MMMM yyyy').format(_selectedMonth),
      amountPaid: _amountPaid,
      status: _status,
      proofPath: permanentProofPath,
      paymentDate: DateTime.now().toIso8601String(),
    );

    await provider.addPayment(newPayment);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment logged successfully')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Log Rent Payment')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            // Month Selector
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Rent Month'),
              subtitle: Text(DateFormat('MMMM yyyy').format(_selectedMonth),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              trailing: const Icon(Icons.calendar_month),
              onTap: () async {
                // Note: A simpler month picker approach for MVP using standard date picker
                final DateTime? picked = await showDatePicker(
                  context: context,
                  initialDate: _selectedMonth,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2030),
                );
                if (picked != null) setState(() => _selectedMonth = picked);
              },
            ),
            const SizedBox(height: 16),

            // Amount Input
            TextFormField(
              initialValue: _amountPaid.toStringAsFixed(2),
              decoration: const InputDecoration(labelText: 'Amount Paid', border: OutlineInputBorder()),
              keyboardType: TextInputType.number,
              validator: (value) => value!.isEmpty ? 'Required' : null,
              onSaved: (value) => _amountPaid = double.parse(value!),
            ),
            const SizedBox(height: 16),

            // Status Dropdown
            DropdownButtonFormField<String>(
              value: _status,
              decoration: const InputDecoration(labelText: 'Payment Status', border: OutlineInputBorder()),
              items: ['Paid', 'Partial', 'Pending']
                  .map((status) => DropdownMenuItem(value: status, child: Text(status)))
                  .toList(),
              onChanged: (value) => setState(() => _status = value!),
            ),
            const SizedBox(height: 24),

            // Proof Attachment
            OutlinedButton.icon(
              onPressed: _pickProofFile,
              icon: const Icon(Icons.receipt_long),
              label: const Text('Attach Payment Proof (Optional)'),
            ),
            if (_proofFile != null) ...[
              const SizedBox(height: 8),
              Text('Attached: ${_proofFile!.path.split('/').last}', style: const TextStyle(color: Colors.green)),
            ],

            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _submitPayment,
              style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
              child: const Text('Save Payment', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
