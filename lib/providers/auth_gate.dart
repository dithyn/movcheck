import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:movcheck/Screens/create_username_page.dart';
import 'package:movcheck/Screens/login_page.dart';
import 'package:movcheck/Screens/mainlayout.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      // THE FIX: Use userChanges() instead of authStateChanges().
      // This stream listens for profile updates as well as login/logout events.
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Material(
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          // User is logged in, now check if they have a username.
          if (snapshot.data?.displayName == null ||
              snapshot.data!.displayName!.isEmpty) {
            // If no username, force them to create one.
            return const CreateUsernamePage();
          }
          // If they have a username, show the main app.
          return const Mainlayout();
        }

        // If user is not logged in, show the login page.
        return const LoginPage();
      },
    );
  }
}
