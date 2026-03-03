import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class ResponsiveWrapper extends StatelessWidget {
  final Widget? child;

  const ResponsiveWrapper({super.key, this.child});

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      return child ?? const SizedBox.shrink();
    }
    return Scaffold(
      backgroundColor: Colors.grey[200],
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 480),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha:0.1),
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
