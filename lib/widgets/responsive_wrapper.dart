import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class ResponsiveWrapper extends StatelessWidget {
  final Widget? child;

  const ResponsiveWrapper({super.key, this.child});

  @override
  Widget build(BuildContext context) {
    // Web değilse direkt çocuğu döndür (Mobil App)
    if (!kIsWeb) {
      return child ?? const SizedBox.shrink();
    }

    // Web ise ortalanmış mobil çerçeve göster
    return Scaffold(
      backgroundColor: Colors.grey[200],
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 480), // Mobil Genişliği
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: ClipRRect(
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
