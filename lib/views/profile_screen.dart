import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; 
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart'; 
import 'dart:io'; 
import '../providers/auth_provider.dart';
import '../services/database_service.dart';
import 'edit_profile_screen.dart';
import 'welcome_screen.dart';
import 'leaderboard_screen.dart';
import 'support_screen.dart';
import 'package:share_plus/share_plus.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final DatabaseService _dbService = DatabaseService();
  final ImagePicker _picker = ImagePicker();
  bool _isUploading = false;

  // 📸 Fotoğraf Seç ve Yükle
  Future<void> _pickAndUploadImage(String uid) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 50);
      if (pickedFile == null) return;

      setState(() => _isUploading = true);

      File imageFile = File(pickedFile.path);
      String? url = await _dbService.uploadProfilePhoto(imageFile, uid);

      if (!mounted) return;

      setState(() => _isUploading = false);
      if (url != null) {
        await context.read<AuthProvider>().reloadUser(); 
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Profil fotoğrafı güncellendi! ✨"))
        );
      }
    } catch (e) {
      if (mounted) setState(() => _isUploading = false);
      debugPrint("Resim hatası: $e");
    }
  }

  // ❄️ HESABI PASİFE ALMA DİYALOĞU
  void _showDeactivateDialog(String uid) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.pause_circle_filled, color: Colors.orange),
            SizedBox(width: 10),
            Text("Hesabı Pasife Al"),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Hesabınızı geçici olarak dondurmak üzeresiniz.", style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text("• İlanlarınız yayından kaldırılır.\n• Profiliniz diğer kullanıcılara görünmez.\n\nTekrar giriş yaptığınızda hesabınız otomatik olarak aktifleşir.", style: TextStyle(fontSize: 14)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Vazgeç")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              await _dbService.setAccountStatus(uid, 'passive');
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Hesabınız pasife alındı."))
              );
            }, 
            child: const Text("Pasife Al")
          ),
        ],
      ),
    );
  }

  // 🗑️ HESABI SİLME DİYALOĞU
  void _showDeleteDialog(String uid, AuthProvider auth) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_rounded, color: Colors.red),
            SizedBox(width: 10),
            Text("Hesabı Kaldır"),
          ],
        ),
        content: const Text("Hesabınızı uygulamadan kaldırmak istediğinizden emin misiniz?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Vazgeç")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              await _dbService.setAccountStatus(uid, 'deleted');
              await auth.signOut();
              if (!mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (context) => const WelcomeScreen()),
                (route) => false,
              );
            }, 
            child: const Text("Onaylıyorum")
          ),
        ],
      ),
    );
  }

  void _shareInviteCode(String? referralCode) {
    if (referralCode == null) return;
    final String message = "KULA'ya gel, iyilik halkasına katıl! Davet Kodum: $referralCode";
    Share.share(message);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final u = auth.userModel;
    final Color primaryColor = const Color(0xFF2A9D8F);

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Text("Profilim", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF264653))),
        backgroundColor: const Color(0xFFF9FAFB),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          children: [
            // 1. PROFİL BAŞLIĞI
            Center(
              child: Column(
                children: [
                  Stack(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: primaryColor.withValues(alpha: 0.1),
                          backgroundImage: (u?.profileImageUrl != null && u!.profileImageUrl!.isNotEmpty)
                              ? NetworkImage(u.profileImageUrl!)
                              : null,
                          child: (u?.profileImageUrl == null || u!.profileImageUrl!.isEmpty)
                              ? (_isUploading 
                                  ? const CircularProgressIndicator() 
                                  : Text(
                                      (u?.displayName != null && u!.displayName!.isNotEmpty)
                                          ? u.displayName!.substring(0, 1).toUpperCase() 
                                          : "M",
                                      style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: primaryColor),
                                    ))
                              : null,
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: () { if (u != null) _pickAndUploadImage(u.uid); },
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 5)],
                            ),
                            child: Icon(Icons.camera_alt, size: 18, color: primaryColor),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(u?.displayName ?? "Kullanıcı", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  Text(u?.email ?? "", style: const TextStyle(color: Colors.grey)),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // 2. İSTATİSTİK KARTI
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 15)],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem("Puan", "${u?.totalPoints ?? 0}", Icons.stars, Colors.orange),
                  _buildVerticalDivider(),
                  _buildStatItem("Destek", "${u?.successfulSupports ?? 0}", Icons.volunteer_activism, primaryColor),
                  _buildVerticalDivider(),
                  _buildStatItem("Yardım", "${u?.successfulHelps ?? 0}", Icons.pan_tool_outlined, Colors.blueAccent),
                  _buildVerticalDivider(),
                  _buildStatItem("Karma", "${u?.kulaScore ?? 0}", Icons.auto_awesome, Colors.purple),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // 3. REFERANS KODU KARTI
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: primaryColor.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => _shareInviteCode(u?.referralCode),
                    child: Icon(Icons.share_outlined, color: primaryColor),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Text(
                      u?.referralCode ?? "Kod Yok",
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: primaryColor),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      final code = u?.referralCode;
                      if (code != null) {
                        Clipboard.setData(ClipboardData(text: code));
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Kopyalandı!")));
                      }
                    },
                    child: const Text("KOPYALA"),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // 4. MENÜ
            _buildMenu(context, u, auth),

            const SizedBox(height: 20),

            // 5. BUTONLAR
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade50, foregroundColor: Colors.orange.shade800, elevation: 0),
                    onPressed: () { if (u != null) _showDeactivateDialog(u.uid); },
                    icon: const Icon(Icons.pause_circle_outline),
                    label: const Text("Pasife Al"),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade50, foregroundColor: Colors.red.shade800, elevation: 0),
                    onPressed: () { if (u != null) _showDeleteDialog(u.uid, auth); },
                    icon: const Icon(Icons.delete_forever),
                    label: const Text("Kaldır"),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // ÇIKIŞ
            TextButton.icon(
              onPressed: () async {
                final navigator = Navigator.of(context);
                await auth.signOut(); 
                if (!mounted) return;
                navigator.pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const WelcomeScreen()),
                  (route) => false,
                );
              },
              icon: const Icon(Icons.logout, color: Colors.grey),
              label: const Text("Çıkış Yap", style: TextStyle(color: Colors.grey)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenu(BuildContext context, dynamic u, AuthProvider auth) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade100)),
      child: Column(
        children: [
          _buildMenuTile(
            icon: Icons.person_outline, 
            title: "Kişisel Bilgiler", 
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
          ),
          _buildDivider(),
          _buildMenuTile(
            icon: Icons.my_location, 
            title: "Konumumu Güncelle", 
            iconDataColor: Colors.blue,
            onTap: () async {
              if (u != null) {
                await _dbService.updateUserLocation(u.uid);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Konum güncellendi!")));
              }
            }, 
          ),
          _buildDivider(),
          _buildMenuTile(
            icon: Icons.emoji_events_outlined, 
            title: "İyilik Kahramanları", 
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LeaderboardScreen())),
          ),
          _buildDivider(),
          _buildMenuTile(
            icon: Icons.help_outline, 
            title: "Yardım ve Destek", 
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen())),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }

  Widget _buildVerticalDivider() => Container(height: 30, width: 1, color: Colors.grey.shade200);
  Widget _buildDivider() => Divider(height: 1, color: Colors.grey.shade100, indent: 20, endIndent: 20);

  Widget _buildMenuTile({required IconData icon, required String title, required VoidCallback onTap, Color? iconDataColor}) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: iconDataColor ?? const Color(0xFF2A9D8F)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
    );
  }
}