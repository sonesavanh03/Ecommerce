import 'package:flutter/material.dart';

import 'auth_gate.dart';
import 'customer/customer_gate.dart';

class AppSelector extends StatelessWidget {
  const AppSelector({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose Mode')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton.icon(
                icon: const Icon(Icons.admin_panel_settings),
                label: const Text('Admin (manage products/orders)'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AuthGate()),
                  );
                },
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                icon: const Icon(Icons.shopping_bag),
                label: const Text('Customer (MVP shopping flow)'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CustomerGate()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
