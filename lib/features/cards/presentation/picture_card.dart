import 'dart:math' show min;

import 'package:flutter/material.dart';

import '../../../core/theme/olitun_fonts.dart';

const _site = 'olitun.in';

/// The square picture a learner shares: their words in an Olitun font, with a
/// small Olitun mark so the people who receive it know where it was made.
class PictureCard extends StatelessWidget {
  const PictureCard({super.key, required this.text, required this.font});

  final String text;
  final OlitunFont font;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.maxWidth;
          final line = BorderSide(
            color: font.ink.withValues(alpha: 0.5),
            width: side * 0.004,
          );
          return Container(
            color: font.paper,
            padding: EdgeInsets.all(side * 0.045),
            child: Container(
              decoration: BoxDecoration(border: Border.fromBorderSide(line)),
              child: Column(
                children: [
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        side * 0.09,
                        side * 0.09,
                        side * 0.09,
                        side * 0.02,
                      ),
                      child: _FittedWords(text: text, font: font),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(side * 0.014),
                        child: Image.asset(
                          'assets/icons/app_icon.png',
                          width: side * 0.06,
                          height: side * 0.06,
                          cacheWidth: 192,
                          excludeFromSemantics: true,
                        ),
                      ),
                      SizedBox(width: side * 0.022),
                      Text(
                        _site,
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: side * 0.038,
                          fontWeight: FontWeight.w600,
                          color: font.ink,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: side * 0.045),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// [text] as large as it fits without cutting a word in two.
class _FittedWords extends StatelessWidget {
  const _FittedWords({required this.text, required this.font});

  final String text;
  final OlitunFont font;

  TextStyle _style(double size) => TextStyle(
    fontFamily: font.family,
    fontFamilyFallback: const ['OlChiki'],
    fontSize: size,
    height: 1.3,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    color: font.ink,
  );

  Size _measure(String words, double size, {double? maxWidth}) {
    final painter = TextPainter(
      text: TextSpan(text: words, style: _style(size)),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth ?? double.infinity);
    final measured = painter.size;
    painter.dispose();
    return measured;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final box = constraints.biggest;
        // The widest word decides how large the letters can be, with a little
        // room for fonts whose strokes reach past the letter.
        var size = box.height * 0.5;
        for (final word in text.split(RegExp(r'\s+'))) {
          final width = _measure(word, 100).width;
          if (width > 0) size = min(size, box.width * 0.96 / width * 100);
        }
        while (size > 4 &&
            _measure(text, size, maxWidth: box.width).height > box.height) {
          size *= 0.95;
        }
        // RichText, because Text would add styles that were not measured.
        return Center(
          child: RichText(
            textAlign: TextAlign.center,
            text: TextSpan(text: text, style: _style(size)),
          ),
        );
      },
    );
  }
}
