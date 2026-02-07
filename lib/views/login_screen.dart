import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'signup_screen.dart';
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final email = TextEditingController(), pass = TextEditingController();
    return Scaffold(
      appBar: AppBar(title: const Text("Giriş Yap")),
      body: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
          TextField(controller: email, decoration: const InputDecoration(labelText: "E-posta")),
          TextField(controller: pass, decoration: const InputDecoration(labelText: "Şifre"), obscureText: true),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: () async { await context.read<AuthProvider>().signIn(email.text, pass.text); if (context.mounted) Navigator.pop(context); }, child: const Text("Giriş Yap")),
          TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignupScreen())), child: const Text("Kayıt Ol"))
      ])),
    );
  }
}
