import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future get database async {
    if (_database != null) return _database!;
    _database = await _initDB('tenant_manager.db');
    return _database!;
  }

  Future _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
        path,
        version: 3, // Bumped version for schema reset
        onConfigure: _onConfigure,
        onCreate: _createDB
    );
  }

  Future _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future _createDB(Database db, int version) async {
    // 1. PG Locations (Addresses)
    await db.execute('''
      CREATE TABLE pg_locations (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        address TEXT NOT NULL
      )
    ''');

    // 2. Tenants (Flattened, no rooms table needed)
    // pg_id is nullable (no NOT NULL constraint)
    await db.execute('''
      CREATE TABLE tenants (
        id TEXT PRIMARY KEY,
        pg_id TEXT, 
        room_number TEXT NOT NULL,
        name TEXT NOT NULL,
        phone_number TEXT NOT NULL,
        join_date TEXT NOT NULL,
        agreed_rent REAL NOT NULL,
        occupancy_details TEXT,
        profile_photo_path TEXT,
        document_paths TEXT,
        FOREIGN KEY (pg_id) REFERENCES pg_locations (id) ON DELETE SET NULL
      )
    ''');

    // 3. Payments
    await db.execute('''
      CREATE TABLE payments (
        id TEXT PRIMARY KEY,
        tenant_id TEXT NOT NULL,
        month_year TEXT NOT NULL,
        amount_paid REAL NOT NULL,
        status TEXT NOT NULL,
        proof_path TEXT,
        payment_date TEXT NOT NULL,
        FOREIGN KEY (tenant_id) REFERENCES tenants (id) ON DELETE CASCADE
      )
    ''');
  }
}