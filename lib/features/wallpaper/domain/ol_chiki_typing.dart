import 'package:flutter/services.dart';

/// Which Ol Chiki letter each English key makes. The same list as the fonts
/// page and the Windows keyboard (web/fonts/typing.js); a test compares them.
const Map<String, String> olChikiKeys = {
  'a': 'ᱟ',
  'b': 'ᱵ',
  'c': 'ᱪ',
  'd': 'ᱫ',
  'D': 'ᱰ',
  'e': 'ᱮ',
  'f': 'ᱝ',
  'g': 'ᱜ',
  'h': 'ᱦ',
  'H': 'ᱷ',
  'i': 'ᱤ',
  'j': 'ᱡ',
  'k': 'ᱠ',
  'l': 'ᱞ',
  'm': 'ᱢ',
  'M': 'ᱬ',
  'n': 'ᱱ',
  'N': 'ᱸ',
  'o': 'ᱚ',
  'O': 'ᱳ',
  'p': 'ᱯ',
  'q': 'ᱧ',
  'r': 'ᱨ',
  's': 'ᱥ',
  't': 'ᱛ',
  'T': 'ᱴ',
  'u': 'ᱩ',
  'v': 'ᱶ',
  'w': 'ᱣ',
  'x': 'ᱽ',
  'y': 'ᱭ',
  'z': 'ᱲ',
  '.': 'ᱹ',
  ':': 'ᱺ',
  '~': 'ᱻ',
  '_': 'ᱼ',
  '|': '᱾',
  '\\': '᱿',
};

/// [text] with its English letters and marks turned into Ol Chiki, one for one.
String toOlChiki(String text) => text.split('').map((key) {
  return olChikiKeys[key] ?? olChikiKeys[key.toLowerCase()] ?? key;
}).join();

/// Turns English keys into Ol Chiki while typing. Every key makes exactly one
/// letter, so the cursor stays where it was.
class OlChikiTypingFormatter extends TextInputFormatter {
  const OlChikiTypingFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = toOlChiki(newValue.text);
    if (text == newValue.text) return newValue;
    return TextEditingValue(text: text, selection: newValue.selection);
  }
}
