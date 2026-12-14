import 'package:flutter/material.dart';

class Pal {
  const Pal(this.dark);
  final bool dark;
  static Pal of(BuildContext c) => Pal(Theme.of(c).brightness == Brightness.dark);

  static const accent = Color(0xFF7C6CFF);
  static const accent2 = Color(0xFF29D3F5);
  static const gradient = LinearGradient(
    colors: [Color(0xFF7C6CFF), Color(0xFF29D3F5)],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );
  static const bubble = LinearGradient(
    colors: [Color(0xFF6C5CFF), Color(0xFF4F8CFF)],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );

  Color get bg => dark ? const Color(0xFF0B0D1A) : const Color(0xFFF5F6FD);
  Color get surface => dark ? const Color(0xFF151830) : Colors.white;
  Color get surface2 => dark ? const Color(0xFF1E2242) : const Color(0xFFEBEEFB);
  Color get text => dark ? const Color(0xFFEDEFFF) : const Color(0xFF14172E);
  Color get muted => dark ? const Color(0xFF8D93C0) : const Color(0xFF666C8F);
  Color get border => dark ? const Color(0x22FFFFFF) : const Color(0x1A14172E);
  Color get codeBg => dark ? const Color(0xFF080A15) : const Color(0xFF1B1E36);
  Color get danger => const Color(0xFFE5534B);
}

/// Picks the text direction from the first strong letter.
TextDirection dirOf(String s) {
  for (final r in s.runes) {
    if ((r >= 0x0600 && r <= 0x06FF) ||
        (r >= 0x0750 && r <= 0x077F) ||
        (r >= 0xFB50 && r <= 0xFDFF) ||
        (r >= 0xFE70 && r <= 0xFEFF)) {
      return TextDirection.rtl;
    }
    if ((r >= 65 && r <= 90) || (r >= 97 && r <= 122)) return TextDirection.ltr;
  }
  return TextDirection.rtl;
}

void toast(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
