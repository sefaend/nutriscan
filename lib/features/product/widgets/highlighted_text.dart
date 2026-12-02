import 'package:flutter/material.dart';

import 'product_style.dart';

/// [terms] içindeki kelimeleri metinde kırmızı + kalın gösterir.
class HighlightedText extends StatelessWidget {
  const HighlightedText({super.key, required this.text, required this.terms});

  final String text;
  final Set<String> terms;

  @override
  Widget build(BuildContext context) {
    const base = TextStyle(
      fontSize: 14,
      height: 1.5,
      color: ProductColors.textSecondary,
    );
    final clean = terms.where((t) => t.length >= 3).toList();
    if (clean.isEmpty) return Text(text, style: base);

    final regex = RegExp(
      clean.map(RegExp.escape).join('|'),
      caseSensitive: false,
    );
    final spans = <TextSpan>[];
    var last = 0;
    for (final m in regex.allMatches(text)) {
      if (m.start > last)
        spans.add(TextSpan(text: text.substring(last, m.start)));
      spans.add(
        TextSpan(
          text: text.substring(m.start, m.end),
          style: const TextStyle(
            color: ProductColors.danger,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return RichText(
      text: TextSpan(style: base, children: spans),
    );
  }
}
