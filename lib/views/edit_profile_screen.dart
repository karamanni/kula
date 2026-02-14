import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../models/user_model.dart';
import '../services/database_service.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Kontrolcüler
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _ageController;
  late TextEditingController _educationController;
  late TextEditingController _skillsController; // Yeni
  late TextEditingController _addressController; // Yeni
  
  String? _selectedGender;
  final List<String> _genders = ["Erkek", "Kadın", "Belirtmek İstemiyorum"];

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().userModel;
    
    // Mevcut verileri form alanlarına doldur
    _nameController = TextEditingController(text: user?.displayName ?? "");
    _phoneController = TextEditingController(text: user?.phoneNumber ?? "");
    _ageController = TextEditingController(text: user?.age ?? "");
    _educationController = TextEditingController(text: user?.education ?? "");
    _addressController = TextEditingController(text: user?.address ?? "");
    
    // Becerileri virgülle ayrılmış metne dönüştür
    _skillsController = TextEditingController(
      text: user?.skills != null ? user!.skills.join(", ") : ""
    );
    
    _selectedGender = user?.gender;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _ageController.dispose();
    _educationController.dispose();
    _skillsController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Profil Bilgilerim", style: TextStyle(color: Color(0xFF264653), fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF264653)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          children: [
            const Text(
              "Bilgilerinizi düzenlemek için alanlara dokunun.",
              style: TextStyle(color: Colors.grey, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // --- TEMEL BİLGİLER ---
            _buildFieldTitle("Ad Soyad"),
            TextFormField(
              controller: _nameController,
              decoration: _inputDecoration("İsim giriniz", Icons.person_outline),
              validator: (v) => v!.isEmpty ? "Lütfen isim girin" : null,
            ),
            const SizedBox(height: 20),

            _buildFieldTitle("Telefon Numarası"),
            TextFormField(
              controller: _phoneController,
              decoration: _inputDecoration("05xx xxx xx xx", Icons.phone_outlined),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldTitle("Yaş"),
                      TextFormField(
                        controller: _ageController,
                        decoration: _inputDecoration("Yaş", Icons.cake_outlined),
                        keyboardType: TextInputType.number,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldTitle("Cinsiyet"),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedGender,
                        decoration: _inputDecoration("Seç", Icons.wc_outlined),
                        items: _genders.map((g) => DropdownMenuItem(value: g, child: Text(g, style: const TextStyle(fontSize: 14)))).toList(),
                        onChanged: (val) => setState(() => _selectedGender = val),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // --- EĞİTİM VE BECERİ ---
            _buildFieldTitle("Eğitim Durumu"),
            TextFormField(
              controller: _educationController,
              decoration: _inputDecoration("Üniversite, Lise vb.", Icons.school_outlined),
            ),
            const SizedBox(height: 20),

            _buildFieldTitle("Yetenekler / Beceriler"),
            TextFormField(
              controller: _skillsController,
              decoration: _inputDecoration("Örn: Boya, Tamirat, İngilizce (Virgül ile ayırın)", Icons.build_outlined),
              maxLines: 2,
            ),
            const SizedBox(height: 20),

            // --- ADRES ---
            _buildFieldTitle("Adres"),
            TextFormField(
              controller: _addressController,
              decoration: _inputDecoration("Şehir, İlçe, Mahalle...", Icons.location_on_outlined),
              maxLines: 2,
            ),
            const SizedBox(height: 40),

            // KAYDET BUTONU
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2A9D8F),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 2,
              ),
              onPressed: _saveAllData,
              child: const Text("TÜMÜNÜ KAYDET", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // Kayıt Fonksiyonu
  Future<void> _saveAllData() async {
    if (_formKey.currentState!.validate()) {
      final auth = context.read<AuthProvider>();
      final user = auth.userModel;
      
      if (user != null) {
        // Becerileri string listesine çevir
        List<String> skillsList = _skillsController.text
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();

        final updatedUser = UserModel(
          uid: user.uid,
          email: user.email,
          referralCode: user.referralCode,
          displayName: _nameController.text.trim(),
          phoneNumber: _phoneController.text.trim(),
          age: _ageController.text.trim(),
          gender: _selectedGender,
          education: _educationController.text.trim(),
          address: _addressController.text.trim(), // Adres eklendi
          skills: skillsList, // Beceriler eklendi
          
          // Sabit kalması gereken diğer veriler
          profileImageUrl: user.profileImageUrl,
          totalPoints: user.totalPoints,
          rating: user.rating,
          ratingCount: user.ratingCount,
          kulaScore: user.kulaScore,
          location: user.location,
          accountStatus: user.accountStatus,
          badges: user.badges,
          canPostListing: user.canPostListing,
          penaltyCount: user.penaltyCount,
          successfulHelps: user.successfulHelps,
          successfulSupports: user.successfulSupports,
          reservedPoints: user.reservedPoints,
          isProfileComplete: true,
        );

        // Veritabanına kaydet
        await DatabaseService().saveUser(updatedUser);

        if (!mounted) return;

        // Provider'ı yenile
        await auth.reloadUser();

        // Navigasyon kontrolü
        if (!context.mounted) return;

        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Profil bilgileriniz başarıyla güncellendi!"),
            backgroundColor: Color(0xFF2A9D8F),
          ),
        );
      }
    }
  }

  Widget _buildFieldTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF264653))),
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
      prefixIcon: Icon(icon, color: const Color(0xFF2A9D8F), size: 20),
      filled: true,
      fillColor: Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2A9D8F), width: 1.5)),
    );
  }
}