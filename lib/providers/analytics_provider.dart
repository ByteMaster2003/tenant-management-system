import 'package:flutter/material.dart';
import '../data/database_helper.dart';

class AnalyticsProvider with ChangeNotifier {
  double totalEarnings = 0.0;
  double pendingRent = 0.0;
  List<Map<String, dynamic>> tenantStats = [];
  bool isLoading = true;

  Future<void> fetchAnalytics({DateTime? startDate, DateTime? endDate, String? pgId}) async {
    isLoading = true;
    notifyListeners();

    final db = await DatabaseHelper.instance.database;

    // Dynamic Query Builder Variables
    String dateFilter = '';
    String pgFilter = '';
    List<Object> qArgs = [];

    // 1. Date Constraints
    if (startDate != null && endDate != null) {
      dateFilter = ' AND p.payment_date >= ? AND p.payment_date <= ?';
      qArgs.addAll([startDate.toIso8601String(), endDate.toIso8601String()]);
    }

    // 2. Location Constraints (pg_id is now directly on the tenants table)
    if (pgId != null) {
      pgFilter = ' AND t.pg_id = ?';
      qArgs.add(pgId);
    }

    // --- QUERY 1: Total Earnings ---
    final earningsResult = await db.rawQuery('''
      SELECT SUM(p.amount_paid) as total 
      FROM payments p
      INNER JOIN tenants t ON p.tenant_id = t.id
      WHERE (p.status = 'Paid' OR p.status = 'Partial') $dateFilter $pgFilter
    ''', qArgs);
    totalEarnings = (earningsResult.first['total'] as num?)?.toDouble() ?? 0.0;

    // --- QUERY 2: Pending Rent ---
    final pendingResult = await db.rawQuery('''
      SELECT SUM(t.agreed_rent - p.amount_paid) as total_pending 
      FROM payments p 
      INNER JOIN tenants t ON p.tenant_id = t.id 
      WHERE (p.status = 'Partial' OR p.status = 'Pending') $dateFilter $pgFilter
    ''', qArgs);
    pendingRent = (pendingResult.first['total_pending'] as num?)?.toDouble() ?? 0.0;

    // --- QUERY 3: Tenant-wise Statistics ---
    List<Object> statArgs = [];
    String statJoinFilter = '';

    // The date filter goes in the LEFT JOIN so we still see tenants who paid $0 in this period
    if (startDate != null && endDate != null) {
      statJoinFilter = ' AND p.payment_date >= ? AND p.payment_date <= ?';
      statArgs.addAll([startDate.toIso8601String(), endDate.toIso8601String()]);
    }

    // The location filter goes in the WHERE clause
    if (pgId != null) {
      statArgs.add(pgId);
    }

    final statsResult = await db.rawQuery('''
      SELECT 
        t.name, 
        t.room_number, 
        COUNT(p.id) as payment_count, 
        SUM(p.amount_paid) as total_paid
      FROM tenants t
      LEFT JOIN payments p ON t.id = p.tenant_id $statJoinFilter
      WHERE 1=1 ${pgId != null ? 'AND t.pg_id = ?' : ''}
      GROUP BY t.id 
      ORDER BY total_paid DESC
    ''', statArgs);

    tenantStats = statsResult;
    isLoading = false;
    notifyListeners();
  }
}
