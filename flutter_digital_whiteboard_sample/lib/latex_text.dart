import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

/// A widget that renders a mix of plain text and LaTeX.
/// Supports:
/// - $inline$
/// - $$block$$
/// - plaintext
class LatexText extends StatelessWidget {
  final String text;
  final TextStyle style;

  const LatexText(this.text, {super.key, required this.style});

  @override
  Widget build(BuildContext context) {
    return _buildRich(text, style);
  }

  Widget _buildRich(String input, TextStyle style) {
    final spans = <InlineSpan>[];
    final regex = RegExp(r'(\${1,2})(.+?)\1', dotAll: true);

    int last = 0;
    for (final m in regex.allMatches(input)) {
      // Plain text before match
      if (m.start > last) {
        spans.add(TextSpan(text: input.substring(last, m.start), style: style));
      }

      final delimiter = m.group(1)!; // "$" or "$$"
      final math = m.group(2)!;

      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Math.tex(
            math.trim(),
            textStyle: style.copyWith(fontSize: style.fontSize! + 2),
          ),
        ),
      );

      last = m.end;
    }

    // Remaining text after last match
    if (last < input.length) {
      spans.add(TextSpan(text: input.substring(last), style: style));
    }

    return SelectableText.rich(
      TextSpan(children: spans),
      textAlign: TextAlign.left,
    );
  }
}
