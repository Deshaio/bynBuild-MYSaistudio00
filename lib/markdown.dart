import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

List<InlineSpan> _spans(String s, TextStyle base, Pal pal) {
  final re = RegExp(r'\*\*(.+?)\*\*|`([^`]+)`|\*([^*\n]+)\*|\[([^\]]+)\]\(([^)]+)\)');
  final out = <InlineSpan>[];
  var last = 0;
  for (final m in re.allMatches(s)) {
    if (m.start > last) out.add(TextSpan(text: s.substring(last, m.start)));
    if (m[1] != null) {
      out.add(TextSpan(text: m[1], style: const TextStyle(fontWeight: FontWeight.bold)));
    } else if (m[2] != null) {
      out.add(TextSpan(
        text: ' ${m[2]} ',
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: (base.fontSize ?? 15) * .9,
          backgroundColor: pal.surface2,
          color: pal.dark ? const Color(0xFFC9C2FF) : const Color(0xFF4A3FD0),
        ),
      ));
    } else if (m[3] != null) {
      out.add(TextSpan(text: m[3], style: const TextStyle(fontStyle: FontStyle.italic)));
    } else {
      out.add(TextSpan(
        text: '${m[4]} (${m[5]})',
        style: const TextStyle(color: Pal.accent2, decoration: TextDecoration.underline),
      ));
    }
    last = m.end;
  }
  if (last < s.length) out.add(TextSpan(text: s.substring(last)));
  return out;
}

Widget _rich(String s, TextStyle style, Pal pal) => SizedBox(
      width: double.infinity,
      child: Text.rich(
        TextSpan(style: style, children: _spans(s, style, pal)),
        textDirection: dirOf(s),
        textAlign: TextAlign.start,
      ),
    );

List<String> _cells(String l) {
  var s = l.trim();
  if (s.startsWith('|')) s = s.substring(1);
  if (s.endsWith('|')) s = s.substring(0, s.length - 1);
  return s.split('|').map((e) => e.trim()).toList();
}

class Md extends StatelessWidget {
  const Md(this.text, {super.key});
  final String text;

  static final _special = RegExp(r'^\s*(```|#{1,4}\s|[-*•]\s|\d+[.)]\s|>|\|)');

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    final base = TextStyle(color: pal.text, fontSize: 15.5, height: 1.75);
    final lines = text.split('\n');
    final out = <Widget>[];
    void add(Widget w) => out.add(Padding(padding: const EdgeInsets.only(bottom: 8), child: w));
    var i = 0;
    while (i < lines.length) {
      final t = lines[i].trim();
      if (t.startsWith('```')) {
        final lang = t.substring(3).trim();
        final code = <String>[];
        i++;
        while (i < lines.length && !lines[i].trim().startsWith('```')) {
          code.add(lines[i]);
          i++;
        }
        i++;
        add(CodeBlock(code.join('\n'), lang));
        continue;
      }
      if (t.isEmpty) {
        i++;
        continue;
      }
      if (RegExp(r'^[-*_]{3,}$').hasMatch(t)) {
        add(Divider(color: pal.border));
        i++;
        continue;
      }
      final h = RegExp(r'^(#{1,4})\s+(.*)$').firstMatch(t);
      if (h != null) {
        final size = [22.0, 19.0, 17.0, 16.0][h[1]!.length - 1];
        add(_rich(h[2]!, base.copyWith(fontSize: size, fontWeight: FontWeight.bold, height: 1.5), pal));
        i++;
        continue;
      }
      if (t.startsWith('|') && i + 1 < lines.length && lines[i + 1].contains('-') &&
          RegExp(r'^\|?[\s:|-]+\|?$').hasMatch(lines[i + 1].trim())) {
        final header = _cells(t);
        i += 2;
        final rows = <List<String>>[];
        while (i < lines.length && lines[i].trim().startsWith('|')) {
          rows.add(_cells(lines[i]));
          i++;
        }
        final cols = rows.fold<int>(header.length, (m, r) => r.length > m ? r.length : m);
        TableRow row(List<String> r, bool head) => TableRow(
              decoration: head ? BoxDecoration(color: pal.surface2) : null,
              children: [
                for (var c = 0; c < cols; c++)
                  Padding(
                    padding: const EdgeInsets.all(9),
                    child: Text.rich(
                      TextSpan(
                        style: base.copyWith(fontSize: 14, fontWeight: head ? FontWeight.bold : null, height: 1.5),
                        children: _spans(c < r.length ? r[c] : '', base.copyWith(fontSize: 14), pal),
                      ),
                      textDirection: dirOf(c < r.length ? r[c] : ''),
                    ),
                  ),
              ],
            );
        add(SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            border: TableBorder.all(color: pal.border, borderRadius: BorderRadius.circular(10)),
            children: [row(header, true), for (final r in rows) row(r, false)],
          ),
        ));
        continue;
      }
      final b = RegExp(r'^(\s*)[-*•]\s+(.*)$').firstMatch(lines[i]);
      if (b != null) {
        add(Padding(
          padding: EdgeInsetsDirectional.only(start: (b[1]!.length ~/ 2) * 14.0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(width: 6, height: 6, decoration: const BoxDecoration(color: Pal.accent, shape: BoxShape.circle)),
            ),
            const SizedBox(width: 10),
            Expanded(child: _rich(b[2]!, base, pal)),
          ]),
        ));
        i++;
        continue;
      }
      final n = RegExp(r'^(\s*)(\d+)[.)]\s+(.*)$').firstMatch(lines[i]);
      if (n != null) {
        add(Padding(
          padding: EdgeInsetsDirectional.only(start: (n[1]!.length ~/ 2) * 14.0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 26,
              child: Text('${n[2]}.',
                  textDirection: TextDirection.ltr,
                  style: base.copyWith(color: Pal.accent, fontWeight: FontWeight.bold)),
            ),
            Expanded(child: _rich(n[3]!, base, pal)),
          ]),
        ));
        i++;
        continue;
      }
      if (t.startsWith('>')) {
        final q = <String>[];
        while (i < lines.length && lines[i].trim().startsWith('>')) {
          q.add(lines[i].trim().replaceFirst(RegExp(r'^>\s?'), ''));
          i++;
        }
        add(Container(
          padding: const EdgeInsetsDirectional.only(start: 12),
          decoration: const BoxDecoration(border: BorderDirectional(start: BorderSide(color: Pal.accent, width: 3))),
          child: _rich(q.join('\n'), base.copyWith(color: pal.muted), pal),
        ));
        continue;
      }
      final p = <String>[];
      while (i < lines.length && lines[i].trim().isNotEmpty && !_special.hasMatch(lines[i])) {
        p.add(lines[i]);
        i++;
      }
      if (p.isEmpty) {
        p.add(lines[i]);
        i++;
      }
      add(_rich(p.join('\n'), base, pal));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: out);
  }
}

class CodeBlock extends StatefulWidget {
  const CodeBlock(this.code, this.lang, {super.key});
  final String code, lang;
  @override
  State<CodeBlock> createState() => _CodeBlockState();
}

class _CodeBlockState extends State<CodeBlock> {
  bool copied = false;

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        decoration: BoxDecoration(
          color: pal.codeBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x22FFFFFF)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
            decoration: const BoxDecoration(
              color: Color(0x14FFFFFF),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(children: [
              Expanded(
                child: Text(widget.lang.isEmpty ? 'code' : widget.lang,
                    style: const TextStyle(color: Color(0xFF9AA0D0), fontSize: 12)),
              ),
              TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: widget.code));
                  if (!mounted) return;
                  setState(() => copied = true);
                  await Future<void>.delayed(const Duration(seconds: 2));
                  if (mounted) setState(() => copied = false);
                },
                icon: Icon(copied ? Icons.check : Icons.copy_rounded, size: 15),
                label: Text(copied ? 'تم النسخ' : 'نسخ', style: const TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(foregroundColor: const Color(0xFFB7BCEB)),
              ),
            ]),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(14),
            child: Text(widget.code,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.55, color: Color(0xFFE6E8FF))),
          ),
        ]),
      ),
    );
  }
}
