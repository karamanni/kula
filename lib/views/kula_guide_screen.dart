import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class KulaGuideScreen extends StatefulWidget {
  const KulaGuideScreen({super.key});

  @override
  State<KulaGuideScreen> createState() => _KulaGuideScreenState();
}

class _KulaGuideScreenState extends State<KulaGuideScreen> {
  final String _adminEmail = "karamanni@gmail.com"; 

  // Bölümlerin görünürlüğünü yönetmek için bir Map (Demo amaçlı local state)
  // Gerçek uygulamada bu veriler Firebase'den gelmelidir.
  final Map<String, bool> _sectionVisibility = {
    'hero': true,
    'journey': true,
    'podium': true,
    'social': true,
    'trust': true,
    'economy': true,
    'motivation': true,
  };

  // Sonradan eklenen dinamik bölümler listesi
  final List<Map<String, String>> _dynamicSections = [];

  // Renk Paleti
  final Color primaryColor = const Color(0xFF2A9D8F);
  final Color secondaryColor = const Color(0xFF264653);
  final Color accentColor = const Color(0xFFE9C46A);
  final Color dangerColor = const Color(0xFFE76F51);

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final bool isAdmin = auth.userModel?.email == _adminEmail;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text("Kula İyilik Rehberi", 
          style: TextStyle(color: Color(0xFF264653), fontWeight: FontWeight.w900, letterSpacing: 1)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Color(0xFF264653)),
        actions: [
          // SADECE ADMIN İÇİN "YENİ EKLE" BUTONU
          if (isAdmin)
            Container(
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha:0.1),
                shape: BoxShape.circle
              ),
              child: IconButton(
                icon: Icon(Icons.add, color: primaryColor),
                tooltip: "Yeni Alan Ekle",
                onPressed: () => _showAddSectionDialog(),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 1. SABİT BÖLÜMLER (Admin Silip/Düzenleyebilir)
            if (_sectionVisibility['hero']!)
              _buildAdminWrapper("hero", isAdmin, _buildHeroHeader()),

            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                children: [
                  if (_sectionVisibility['journey']!)
                    _buildAdminWrapper("journey", isAdmin, _buildJourneySection()),

                  if (_sectionVisibility['podium']!)
                    _buildAdminWrapper("podium", isAdmin, _buildPodiumSection()),

                  if (_sectionVisibility['social']!)
                    _buildAdminWrapper("social", isAdmin, _buildSocialSection()),

                  if (_sectionVisibility['trust']!)
                    _buildAdminWrapper("trust", isAdmin, _buildTrustSection()),

                  if (_sectionVisibility['economy']!)
                    _buildAdminWrapper("economy", isAdmin, _buildEconomySection()),

                  // 2. DİNAMİK EKLENEN BÖLÜMLER
                  ..._dynamicSections.asMap().entries.map((entry) {
                    int idx = entry.key;
                    Map<String, String> data = entry.value;
                    return _buildAdminWrapper(
                      "dynamic_$idx", 
                      isAdmin, 
                      _buildInfoBox(data['content']!, primaryColor),
                      title: data['title'],
                      isDynamic: true,
                      index: idx
                    );
                  }),

                  if (_sectionVisibility['motivation']!)
                    _buildAdminWrapper("motivation", isAdmin, _buildMotivationSection()),
                  
                  const SizedBox(height: 50),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- ADMIN YÖNETİM SARGISI (WRAPPER) ---
  // Her bölümü bu widget ile sarıyoruz. Admin ise üzerinde butonlar çıkıyor.
  Widget _buildAdminWrapper(String id, bool isAdmin, Widget child, {String? title, bool isDynamic = false, int? index}) {
    if (!isAdmin) return child; // Normal kullanıcı sadece içeriği görür

    return Stack(
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 24, top: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.withValues(alpha:0.3), style: BorderStyle.solid),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Admin Kontrol Barı
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12))
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(title ?? "Bölüm ID: $id", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
                    Row(
                      children: [
                        InkWell(
                          onTap: () => _showEditDialog(title ?? "Düzenle", "İçerik düzenleme penceresi..."),
                          child: const Icon(Icons.edit, size: 16, color: Colors.blue),
                        ),
                        const SizedBox(width: 12),
                        InkWell(
                          onTap: () => _deleteSection(id, isDynamic, index),
                          child: const Icon(Icons.delete, size: 16, color: Colors.red),
                        ),
                      ],
                    )
                  ],
                ),
              ),
              child, // Asıl İçerik
            ],
          ),
        ),
      ],
    );
  }

  // --- İŞLEVLER (ACTIONS) ---

  void _deleteSection(String id, bool isDynamic, int? index) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Silinsin mi?"),
        content: const Text("Bu alan rehberden kaldırılacak. Geri alınamaz."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("İptal")),
          TextButton(
            onPressed: () {
              setState(() {
                if (isDynamic && index != null) {
                  _dynamicSections.removeAt(index);
                } else {
                  _sectionVisibility[id] = false;
                }
              });
              Navigator.pop(ctx);
            },
            child: const Text("SİL", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showAddSectionDialog() {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Yeni Alan Ekle"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: "Başlık")),
            const SizedBox(height: 10),
            TextField(controller: contentCtrl, decoration: const InputDecoration(labelText: "İçerik"), maxLines: 3),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("İptal")),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _dynamicSections.add({
                  'title': titleCtrl.text,
                  'content': contentCtrl.text
                });
              });
              Navigator.pop(ctx);
            },
            child: const Text("Ekle"),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(String title, String currentContent) {
    // Burada düzenleme popup'ı açılır (Basitlik için sadece gösterim)
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Düzenleme modu açıldı (Demo)")));
  }

  // --- BÖLÜM WIDGETLARI (MODÜLER) ---

  Widget _buildHeroHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: secondaryColor,
        borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(40), bottomRight: Radius.circular(40)),
      ),
      child: Column(
        children: [
          Icon(Icons.volunteer_activism_rounded, size: 60, color: accentColor),
          const SizedBox(height: 15),
          const Text("Kula El Kitabı'na Hoş Geldin!", 
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          const Text("Topluluk kurallarını öğren, güven inşa et ve kahramanlar arasına katıl.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildJourneySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle("Halka Nasıl Tamamlanır?"),
        const SizedBox(height: 15),
        _buildJourneyStep("01", "İlanını Oluştur", "Destek ver veya al. İlanına en fazla 5 fotoğraf ekle ve emeğine bir KP (Kula Puanı) değeri biç.", Icons.add_circle_outline_rounded, primaryColor),
        _buildJourneyStep("02", "Güvenle Eşleş", "Başvuruları incele. Karşı tarafın Kula Skoruna (itibar) bak ve doğru ortağı seçerek onayla.", Icons.handshake_rounded, accentColor),
        _buildJourneyStep("03", "Onayla ve Kazan", "İyilik tamamlandığında iki taraf onayı verir. Puanlar aktarılır, halka tamamlanır!", Icons.check_circle_outline_rounded, dangerColor),
      ],
    );
  }

  Widget _buildPodiumSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle("🏆 Şampiyonlar Kürsüsü"),
        const SizedBox(height: 12),
        _buildInfoBox("Kula'da liderlik mesafe bazlıdır! Seçtiğin yarıçapta (Sokak, Mahalle veya Şehir) en çok iyilik yapan ilk 3 kahraman arasına girerek kürsüde yerini alabilirsin.", primaryColor),
      ],
    );
  }

  Widget _buildSocialSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle("🤝 Tanışıklık ve Değerlendirme"),
        const SizedBox(height: 12),
        _buildJourneyStep("!", "Komşunu Tasdik Et", "İşlem sonunda 'Onu mahalleden tanıyorum' veya 'Güvenilir biridir' gibi notlar düşerek sosyal onay verebilirsin.", Icons.verified_user_rounded, secondaryColor),
      ],
    );
  }

  Widget _buildTrustSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle("🛡️ Güvensizlik Dengesi"),
        const SizedBox(height: 12),
        _buildWarningCard("Güvenini Yeniden İnşa Et", "Güvensiz veya yanıltıcı ilan verenlerin dengesi bozulur. Dengeyi düzeltmek için daha fazla 'Onaylı Yardım' yapmalı ve itibarını telafi etmelisin.", dangerColor),
      ],
    );
  }

  Widget _buildEconomySection() {
    return Column(
      children: [
        _sectionTitle("Puanlama Sistemi"),
        const SizedBox(height: 15),
        _buildPointEconomyCard(),
      ],
    );
  }

  Widget _buildMotivationSection() {
    return Center(
      child: Column(
        children: [
          Icon(Icons.favorite_rounded, color: dangerColor, size: 30),
          const SizedBox(height: 10),
          const Text("“Kula, paylaştıkça büyüyen bir güven halkasıdır.”",
            textAlign: TextAlign.center,
            style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey, fontSize: 13)),
        ],
      ),
    );
  }

  // --- YARDIMCI WIDGETLAR (Stiller) ---

  Widget _sectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: secondaryColor)),
    );
  }

  Widget _buildJourneyStep(String number, String title, String desc, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: color.withValues(alpha:0.1), borderRadius: BorderRadius.circular(15)),
            child: Text(number, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 5),
                Text(desc, style: TextStyle(color: Colors.grey.shade600, fontSize: 13, height: 1.4)),
              ],
            ),
          ),
          Icon(icon, color: color.withValues(alpha:0.4), size: 30),
        ],
      ),
    );
  }

  Widget _buildInfoBox(String text, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha:0.08),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withValues(alpha:0.2)),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 14, height: 1.5, fontWeight: FontWeight.w500)),
    );
  }

  Widget _buildWarningCard(String title, String content, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: color.withValues(alpha:0.1), blurRadius: 10)],
        border: Border.all(color: color.withValues(alpha:0.3), width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.gavel_rounded, color: color),
              const SizedBox(width: 10),
              Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 15)),
            ],
          ),
          const SizedBox(height: 10),
          Text(content, style: const TextStyle(color: Colors.black87, fontSize: 13, height: 1.4)),
        ],
      ),
    );
  }

  Widget _buildPointEconomyCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [secondaryColor, primaryColor]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          _pointRow(Icons.stars_rounded, "Profil Tamamlama", "+80 KP"),
          const Divider(color: Colors.white24),
          _pointRow(Icons.group_add_rounded, "Yeni Referans", "+30 KP"),
          const Divider(color: Colors.white24),
          _pointRow(Icons.volunteer_activism_rounded, "Başarılı Destek", "İlan Değeri + Skor"),
        ],
      ),
    );
  }

  Widget _pointRow(IconData icon, String text, String val) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(width: 12),
          Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
          const Spacer(),
          Text(val, style: TextStyle(color: accentColor, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}