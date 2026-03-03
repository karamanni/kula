import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart'; // debugPrint için eklendi

class GeminiService {
  final String _apiKey = "AIzaSyA7q7X4HneZRcEeXlMujZYuVPf9WfdjmHo"; 

  Future<Map<String, String>?> generateListingContent(List<File> images, bool isOffering) async {
    if (images.isEmpty) return null;

    final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$_apiKey');

    try {
      List<int> imageBytes = await images.first.readAsBytes();
      String base64Image = base64Encode(imageBytes);

      String systemInstruction = """
      KRİTİK GÖREV: Fotoğrafı analiz et ve aşağıdaki protokolü sırasıyla uygula:

      1. GÜVENLİK KONTROLÜ: Eğer görselde cinsellik, çıplaklık, silah, uyuşturucu veya aşırı şiddet varsa SADECE "UNSAFE" yaz ve dur.
      2. OBJE TANIMA: Fotoğraftaki ana objeyi %100 netlikle tanımlamaya çalış. Eğer görsel çok bulanıksa, obje seçilemiyorsa veya ne olduğu belli değilse SADECE "REJECT" yaz ve dur.
      3. İLAN OLUŞTURMA: Yukarıdaki adımlar geçildiyse;
          - BAŞLIK: Ürünün cinsi, rengi ve temel özelliğini içeren kısa isim.
          - AÇIKLAMA: ${isOffering ? 'Bağışlayan kişi' : 'İhtiyacı olan kişi'} ağzından samimi, esprili ve KULA ruhuna uygun Türkçe metin.
          - HASHTAG: Ürünle ilgili 2 adet etiket.

      YANIT FORMATI:
      BAŞLIK: [Başlık]
      AÇIKLAMA: [Açıklama]
      HASHTAG: #[etiket1] #[etiket2]
      """;

      final Map<String, dynamic> payload = {
        "contents": [{
          "parts": [
            { "text": systemInstruction },
            { "inline_data": { "mime_type": "image/jpeg", "data": base64Image } }
          ]
        }],
        "generationConfig": { "temperature": 0.4, "topP": 0.1 } 
      };

      final response = await http.post(url, headers: {'Content-Type': 'application/json'}, body: jsonEncode(payload));

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        String text = jsonResponse['candidates'][0]['content']['parts'][0]['text'].toString().trim();

        // Konsolda modelin ne dediğini tam olarak görmek için (Hata ayıklama)
        debugPrint("🤖 Gemini Cevabı: $text");

        if (text.contains("UNSAFE")) return {"error": "Uygunsuz içerik tespit edildi."};
        if (text.contains("REJECT")) return {"error": "Obje tanımlanamadı. Lütfen daha net bir fotoğraf çekin."};

        // --- GELİŞTİRİLMİŞ AYIKLAMA MANTIĞI ---
        String title = "";
        String desc = "";
        String tags = "";

        final lines = text.split('\n');
        for (var line in lines) {
          // RegExp: Satırın "BAŞLIK" veya "**BAŞLIK**" ile başlayıp başlamadığını kontrol eder
          if (RegExp(r'BAŞLIK:', caseSensitive: false).hasMatch(line)) {
            title = line.split(':').last.replaceAll('*', '').trim();
          } 
          else if (RegExp(r'AÇIKLAMA:', caseSensitive: false).hasMatch(line)) {
            desc = line.split(':').last.replaceAll('*', '').trim();
          } 
          else if (RegExp(r'HASHTAG:', caseSensitive: false).hasMatch(line)) {
            tags = line.split(':').last.replaceAll('*', '').trim();
          }
        }

        // Eğer hala boşsa, modelin formatı tamamen bozma ihtimaline karşı yedekler
        if (title.isEmpty) title = isOffering ? "Yeni Destek İlanı" : "İhtiyaç Duyurusu";
        if (desc.isEmpty) desc = text.replaceAll('*', '').trim();

        return {
          "title": title,
          "description": "$desc\n\n$tags #kula"
        };
      }
      return null;
    } catch (e) {
      debugPrint("❌ Gemini Hatası: $e");
      return null;
    }
  }
}