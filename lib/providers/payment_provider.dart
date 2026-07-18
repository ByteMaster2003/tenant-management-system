import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:path/path.dart' as p;
import '../data/database_helper.dart';
import '../data/models/payment_model.dart';

class PaymentProvider with ChangeNotifier {
  List _tenantPayments = [];
  List get tenantPayments => [..._tenantPayments];

  Future fetchPaymentsForTenant(String tenantId) async {
    final db = await DatabaseHelper.instance.database;
    final List maps = await db.query(
    'payments',
    where: 'tenant_id = ?',
    whereArgs: [tenantId],
    orderBy: 'payment_date DESC',
    );
    _tenantPayments = maps.map((item) => Payment.fromMap(item)).toList();
    notifyListeners();
  }

  Future addPayment(Payment payment) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('payments', payment.toMap());
    _tenantPayments.insert(0, payment); // Add to top of list
    notifyListeners();
  }

  Future saveProofLocally(File sourceFile) async {
    final appDir = await getApplicationDocumentsDirectory();
    final directory = Directory('${appDir.path}/payment_proofs');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    final fileName = '${DateTime.now().millisecondsSinceEpoch}_${p.basename(sourceFile.path)}';
    final destinationFile = File('${directory.path}/$fileName');
    await sourceFile.copy(destinationFile.path);
    return destinationFile.path;
  }
}
