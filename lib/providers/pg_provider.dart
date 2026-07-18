import 'package:flutter/material.dart';
import '../data/database_helper.dart';
import '../data/models/pg_location_model.dart';

class PGProvider with ChangeNotifier {
  List _pgLocations = [];
  List get pgLocations => [..._pgLocations];

  Future fetchPGLocations() async {
    final db = await DatabaseHelper.instance.database;
    final List maps = await db.query('pg_locations');
    _pgLocations = maps.map((item) => PGLocation.fromMap(item)).toList();
    notifyListeners();
  }

  Future addPGLocation(PGLocation location) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('pg_locations', location.toMap());
    _pgLocations.add(location);
    notifyListeners();
  }

  Future updatePGLocation(PGLocation location) async {
    final db = await DatabaseHelper.instance.database;
    await db.update('pg_locations', location.toMap(), where: 'id = ?', whereArgs: [location.id]);
    final index = _pgLocations.indexWhere((pg) => pg.id == location.id);
    if (index != -1) {
      _pgLocations[index] = location;
      notifyListeners();
    }
  }

  Future deletePGLocation(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('pg_locations', where: 'id = ?', whereArgs: [id]);
    _pgLocations.removeWhere((pg) => pg.id == id);
    notifyListeners();
  }
}