import 'package:flutter/services.dart';

/// One of the 27 Olitun display fonts with the colours of its poster on
/// olitun.in/fonts. The app and that page use the same font files.
class OlitunFont {
  const OlitunFont(this.name, this.paper, this.ink);

  final String name;
  final Color paper;
  final Color ink;

  String get family => 'Olitun $name';
  String get asset => 'web/fonts/files/$name-Regular.ttf';

  static final Map<String, Future<void>> _loads = {};

  /// Loads the font the first time it is shown. Declaring all 27 in pubspec
  /// would make the web app download every one of them at startup.
  Future<void> load() => _loads[name] ??= _load();

  Future<void> _load() async {
    try {
      await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
    } catch (_) {
      _loads.remove(name); // offline on the web: try again next time
      rethrow;
    }
  }
}

const List<OlitunFont> olitunFonts = [
  OlitunFont('Bir', Color(0xFFF8E7DD), Color(0xFF9A213D)),
  OlitunFont('Hamal', Color(0xFF78252B), Color(0xFFFFE5BD)),
  OlitunFont('Hoy', Color(0xFFE4E5ED), Color(0xFF302D48)),
  OlitunFont('Ipil', Color(0xFFFFE8AE), Color(0xFF2D2920)),
  OlitunFont('Chene', Color(0xFF1B393D), Color(0xFFF0DFAD)),
  OlitunFont('Jiling', Color(0xFFE7DABF), Color(0xFF45291D)),
  OlitunFont('Hopon', Color(0xFFFB9067), Color(0xFF481F1C)),
  OlitunFont('Serma', Color(0xFFEDE6DB), Color(0xFF21345A)),
  OlitunFont('Sakam', Color(0xFF182620), Color(0xFFF8D697)),
  OlitunFont('Dharti', Color(0xFFEDE1C8), Color(0xFF754B19)),
  OlitunFont('Lingi', Color(0xFFD8EBDA), Color(0xFF064B36)),
  OlitunFont('Dare', Color(0xFFF4EBD9), Color(0xFF343528)),
  OlitunFont('Ato', Color(0xFFDDDDAD), Color(0xFF224426)),
  OlitunFont('Lil', Color(0xFF293845), Color(0xFFFFF3DB)),
  OlitunFont('Loa', Color(0xFFF5E8E0), Color(0xFF593627)),
  OlitunFont('Gate', Color(0xFF3C2458), Color(0xFFF5DFBF)),
  OlitunFont('Gitil', Color(0xFFF6D7C8), Color(0xFF432A25)),
  OlitunFont('Landa', Color(0xFFDAEADE), Color(0xFF193A37)),
  OlitunFont('Ratang', Color(0xFFE0F3FF), Color(0xFF2E5394)),
  OlitunFont('Raha', Color(0xFFA5472D), Color(0xFFFFF0D7)),
  OlitunFont('Singi', Color(0xFFFBE7F1), Color(0xFF201623)),
  OlitunFont('Tuyu', Color(0xFFFFD13E), Color(0xFF121427)),
  OlitunFont('Osar', Color(0xFFDDE8FA), Color(0xFF143E9F)),
  OlitunFont('Sengel', Color(0xFF200E15), Color(0xFFF05F45)),
  OlitunFont('Baha', Color(0xFF135354), Color(0xFFFCE5AE)),
  OlitunFont('Nanha', Color(0xFFF0DFD3), Color(0xFF651342)),
  OlitunFont('Marang', Color(0xFF2C1856), Color(0xFFD2FA5C)),
];
