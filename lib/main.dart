import 'package:flutter/material.dart';

import 'package:provider/provider.dart';
import 'providers/tenant_provider.dart';
import 'providers/payment_provider.dart';
import 'providers/analytics_provider.dart';
import 'providers/pg_provider.dart';

import 'ui/dashboard/dashboard_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TenantManagerApp());
}

class TenantManagerApp extends StatelessWidget {
  const TenantManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PGProvider()..fetchPGLocations()),
        ChangeNotifierProvider(create: (_) => TenantProvider()..fetchAllTenants()),
        ChangeNotifierProvider(create: (_) => PaymentProvider()),
        ChangeNotifierProvider(create: (_) => AnalyticsProvider()),
      ],
      child: MaterialApp(
        title: 'Tenant Manager',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: Colors.indigo,
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.indigo,
              foregroundColor: Colors.white,
            )
        ),
        home: const DashboardScreen(), // Set the dashboard as the home screen
      ),
    );
  }
}