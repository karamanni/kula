import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  late TextEditingController _professionController;
  late TextEditingController _skillsController;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().userModel;
    _nameController = TextEditingController(text: user?.displayName);
    _phoneController = TextEditingController(text: user?.phoneNumber);
    _addressController = TextEditingController(text: user?.address);
    _professionController = TextEditingController(text: user?.profession);
    _skillsController = TextEditingController(text: user?.skills.join(', '));
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text("Profili Düzenle")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const CircleAvatar(radius: 50, child: Icon(Icons.camera_alt, size: 30)),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: "Ad Soyad", border: OutlineInputBorder()),
                validator: (v) => v!.isEmpty ? "Boş bırakılamaz" : null,
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(labelText: "Telefon Numarası", border: OutlineInputBorder()),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: _professionController,
                decoration: const InputDecoration(labelText: "Meslek", border: OutlineInputBorder()),
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: _skillsController,
                decoration: const InputDecoration(labelText: "Beceriler (virgülle ayırın)", border: OutlineInputBorder(), hintText: "Marangozluk, Yazılım, Aşçılık..."),
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(labelText: "Adres", border: OutlineInputBorder()),
                maxLines: 3,
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, padding: const EdgeInsets.all(15)),
                  onPressed: () async {
                    if (_formKey.currentState!.validate()) {
                      await authProvider.updateProfile(
                        displayName: _nameController.text,
                        phoneNumber: _phoneController.text,
                        address: _addressController.text,
                        profession: _professionController.text,
                        skills: _skillsController.text,
                      );
                      if (mounted) {
                        messenger.showSnackBar(const SnackBar(content: Text("Profil Güncellendi!")));
                        navigator.pop();
                      }
                    }
                  },
                  child: const Text("KAYDET VE GÜNCELLE", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}