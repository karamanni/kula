import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart' as my_auth; 
import '../services/database_service.dart';
import '../models/user_model.dart';
import 'main_navigation_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _n = TextEditingController(); 
  final _e = TextEditingController(); 
  final _p = TextEditingController(); 
  final _r = TextEditingController(); 
  bool _loading = false;
  final _formKey = GlobalKey<FormState>();

  Future<void> _handleSignup() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      final db = DatabaseService();
      if (_r.text.isNotEmpty) {
        bool exists = await db.checkReferralCodeExists(_r.text.trim());
        if (!exists) {
          if (!mounted) return;
          _showError("Girdiğiniz referans kodu sistemde kayıtlı değil.");
          setState(() => _loading = false);
          return;
        }
      }

      if (!mounted) return;
      final authProvider = context.read<my_auth.AuthProvider>();
      await authProvider.signUpWithInfo(_e.text.trim(), _p.text.trim(), _n.text.trim());
      
      final currentUser = authProvider.user;
      if (currentUser != null) {
        String myNewCode = db.generateReferralCode(_e.text);
        int startingPoints = _r.text.isNotEmpty ? 30 : 20;

        UserModel newUser = UserModel(
          uid: currentUser.uid, 
          email: _e.text.trim(),
          displayName: _n.text.trim(),
          referralCode: myNewCode, 
          isProfileComplete: false,
          totalPoints: startingPoints,
        );

        await db.createUser(newUser);
        if (_r.text.isNotEmpty) {
          await db.rewardReferrer(_r.text.trim(), 20);
        }

        if (mounted) _navigateToMain();
      }
    } catch (e) {
      _showError("Hata: $e");
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handleGoogleSignup() async {
    setState(() => _loading = true);
    try {
      if (!mounted) return;
      final authProvider = context.read<my_auth.AuthProvider>();
      bool success = await authProvider.signInWithGoogle();
      
      if (success && mounted) {
        final currentUser = authProvider.user;
        final userDoc = await DatabaseService().getUser(currentUser!.uid);

        if (userDoc == null) {
          if (mounted) await _showReferralDialog(currentUser);
        } else {
          _navigateToMain();
        }
      }
    } catch (e) {
      _showError("Google Giriş Hatası: $e");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showReferralDialog(dynamic currentUser) async {
    final TextEditingController diagR = TextEditingController();
    bool dialogLoading = false;
    
    // 🟢 KRİTİK DÜZELTME: Navigator'ı önceden değişkene alıyoruz
    final navigator = Navigator.of(context);

    if (!mounted) return;

    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (stfContext, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text("Hoş Geldiniz! 🎉", style: TextStyle(color: Color(0xFF264653))),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Seni davet eden arkadaşının e-postasını girerek +10 KP daha kazanabilirsin."),
              const SizedBox(height: 15),
              TextField(
                controller: diagR,
                decoration: InputDecoration(
                  labelText: "Referans E-postası",
                  prefixIcon: const Icon(Icons.card_giftcard, color: Colors.orange),
                  filled: true,
                  fillColor: Colors.orange..withValues(alpha:0.05),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: dialogLoading ? null : () async {
                await _completeGoogleSignup(currentUser, "");
                // 🟢 Navigator değişkenini kullanıyoruz
                navigator.pop();
                _navigateToMain();
              },
              child: const Text("Geç", style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF264653)),
              onPressed: dialogLoading ? null : () async {
                String code = diagR.text.trim();
                if (code.isNotEmpty) {
                  setDialogState(() => dialogLoading = true);
                  bool exists = await DatabaseService().checkReferralCodeExists(code);
                  if (!exists) {
                    setDialogState(() => dialogLoading = false);
                    _showError("Bu referans e-postası kayıtlı değil.");
                    return;
                  }
                }
                await _completeGoogleSignup(currentUser, code);
                // 🟢 Navigator değişkenini kullanıyoruz
                navigator.pop();
                _navigateToMain();
              },
              child: dialogLoading 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Text("Puan Kazan", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _completeGoogleSignup(dynamic currentUser, String refCode) async {
    final db = DatabaseService();
    String myNewCode = db.generateReferralCode(currentUser.email ?? currentUser.uid);
    UserModel newUser = UserModel(
      uid: currentUser.uid,
      email: currentUser.email ?? "",
      displayName: currentUser.displayName ?? "Yeni Kullanıcı",
      referralCode: myNewCode,
      isProfileComplete: false,
      totalPoints: refCode.isNotEmpty ? 30 : 20,
    );
    await db.createUser(newUser);
    if (refCode.isNotEmpty) {
      await db.rewardReferrer(refCode, 20);
    }
  }

  void _navigateToMain() {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
      (route) => false,
    );
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red, duration: const Duration(seconds: 3))
    );
  }

  @override
  void dispose() {
    _n.dispose(); _e.dispose(); _p.dispose(); _r.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF264653)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24), 
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Aramıza Katıl", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF264653))),
              const SizedBox(height: 8),
              const Text("Kayıt ol ve anında 20 İyilik Puanı kazan!", style: TextStyle(fontSize: 16, color: Color(0xFF2A9D8F), fontWeight: FontWeight.bold)),
              const SizedBox(height: 30),
              _buildModernTextField(_n, "Ad Soyad", Icons.person_outline),
              const SizedBox(height: 15), 
              _buildModernTextField(_e, "E-posta", Icons.email_outlined),
              const SizedBox(height: 15), 
              _buildModernTextField(_p, "Şifre", Icons.lock_outline, isPassword: true),
              const SizedBox(height: 15), 
              TextFormField(
                controller: _r,
                decoration: InputDecoration(
                  labelText: "Referans Kodu (Varsa)",
                  hintText: "Arkadaşının kodunu yapıştır",
                  prefixIcon: const Icon(Icons.card_giftcard, color: Colors.orange),
                  filled: true,
                  fillColor: Colors.orange..withValues(alpha:0.05),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.orange)),
                ),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity, 
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF264653), 
                    foregroundColor: Colors.white, 
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ), 
                  onPressed: _loading ? null : _handleSignup, 
                  child: _loading 
                    ? const CircularProgressIndicator(color: Colors.white) 
                    : const Text("HESAP OLUŞTUR (+20 KP)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                )
              ),
              const SizedBox(height: 25),
              Row(
                children: [
                  Expanded(child: Divider(color: Colors.grey.shade300)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text("VEYA", style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                  ),
                  Expanded(child: Divider(color: Colors.grey.shade300)),
                ],
              ),
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: OutlinedButton.icon(
                  onPressed: _loading ? null : _handleGoogleSignup,
                  icon: const Icon(Icons.g_mobiledata, size: 32, color: Colors.red),
                  label: const Text("Google ile Devam Et", style: TextStyle(fontSize: 16, color: Colors.black87, fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.grey.shade300),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    backgroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ]
          ),
        ),
      ),
    );
  }

  Widget _buildModernTextField(TextEditingController controller, String label, IconData icon, {bool isPassword = false}) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword,
      validator: (v) => v!.isEmpty ? "$label boş olamaz" : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.grey),
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF2A9D8F))),
      ),
    );
  }
}