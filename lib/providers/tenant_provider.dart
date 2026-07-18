import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:path/path.dart' as p;
import '../data/database_helper.dart';
import '../data/models/tenant_model.dart';

class TenantProvider with ChangeNotifier {
  List _allTenants = [];
  List get allTenants => [..._allTenants];

  // A map to hold the "Due" status so the UI can quickly paint red/green without recalculating
  Map tenantDueStatus = {};

  Future fetchAllTenants() async {
    final db = await DatabaseHelper.instance.database;

    // 1. Fetch all tenants
    final List maps = await db.query('tenants');
    List loadedTenants = maps.map((item) => Tenant.fromMap(item)).toList();

    // 2. Evaluate Due Status & Sort
    final String currentMonth = DateFormat('MMMM yyyy').format(DateTime.now());
    final int today = DateTime.now().day;

    for (var tenant in loadedTenants) {
    // Check if they paid this month
    final paymentQuery = await db.query(
    'payments',
    where: 'tenant_id = ? AND month_year = ? AND status = ?',
    whereArgs: [tenant.id, currentMonth, 'Paid'],
    );

    bool hasPaidThisMonth = paymentQuery.isNotEmpty;

    // Their billing day is the day they joined
    final int billingDay = DateTime.parse(tenant.joinDate).day;

    // They are "Due" if they haven't paid AND today is past or equal to their billing day
    bool isDue = !hasPaidThisMonth && (today >= billingDay);

    tenantDueStatus[tenant.id] = isDue;
    }

    // Sort: Due tenants on top, then sort alphabetically
    loadedTenants.sort((a, b) {
    if (tenantDueStatus[a.id] == true && tenantDueStatus[b.id] == false) return -1;
    if (tenantDueStatus[a.id] == false && tenantDueStatus[b.id] == true) return 1;
    return a.name.compareTo(b.name);
    });

    _allTenants = loadedTenants;
    notifyListeners();
  }

  Future addTenant(Tenant tenant) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('tenants', tenant.toMap());
    await fetchAllTenants(); // Re-fetch to apply sorting
  }

  Future updateTenant(Tenant tenant) async {
    final db = await DatabaseHelper.instance.database;
    await db.update('tenants', tenant.toMap(), where: 'id = ?', whereArgs: [tenant.id]);
    await fetchAllTenants(); // Re-fetch to apply sorting
  }

  Future deleteTenant(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('tenants', where: 'id = ?', whereArgs: [id]);
    _allTenants.removeWhere((t) => t.id == id);
    tenantDueStatus.remove(id);
    notifyListeners();
  }

  Future saveFileLocally(File sourceFile, String subFolder) async {
    final appDir = await getApplicationDocumentsDirectory();
    final directory = Directory('${appDir.path}/$subFolder');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    final fileName = p.basename(sourceFile.path);
    final destinationFile = File('${directory.path}/$fileName');
    await sourceFile.copy(destinationFile.path);
    return destinationFile.path;
  }
}