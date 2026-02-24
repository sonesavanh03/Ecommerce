import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'customer_app.dart';
import 'pages/customer_auth_page.dart';

class CustomerGate extends StatelessWidget {
  const CustomerGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.active) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        final user = snap.data;

        // ✅ not logged in -> show login/signup
        if (user == null) {
          return const CustomerAuthPage();
        }

        // ✅ logged in -> customer app
        return const CustomerApp();
      },
    );
  }
}
