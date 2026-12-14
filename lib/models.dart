import 'dart:typed_data';

class Att {
  Att(this.name, this.mime, {this.bytes, this.text});
  final String name, mime;
  final Uint8List? bytes; // images and PDFs, kept in memory only
  final String? text; // text files
  bool get image => mime.startsWith('image/');
  bool get pdf => mime == 'application/pdf';

  Map<String, dynamic> toJson() => {
        'name': name,
        'mime': mime,
        'text': text == null ? null : (text!.length > 20000 ? text!.substring(0, 20000) : text),
      };
  factory Att.fromJson(Map<String, dynamic> j) =>
      Att(j['name'] as String, j['mime'] as String, text: j['text'] as String?);
}

class Call {
  Call(this.id, this.name, this.args);
  final String id, name;
  final Map<String, dynamic> args;
  String? result;
  bool ok = true;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'args': args, 'result': result, 'ok': ok};
  factory Call.fromJson(Map<String, dynamic> j) => Call(j['id'] as String, j['name'] as String,
      Map<String, dynamic>.from(j['args'] as Map))
    ..result = j['result'] as String?
    ..ok = j['ok'] != false;
}

class Msg {
  Msg(this.role, {this.text = '', List<Att>? atts, List<Call>? calls, this.error})
      : atts = atts ?? [],
        calls = calls ?? [];
  final String role; // user | assistant
  String text;
  final List<Att> atts;
  final List<Call> calls;
  String? error;
  bool streaming = false;

  Map<String, dynamic> toJson() => {
        'role': role,
        'text': text,
        'atts': atts.map((a) => a.toJson()).toList(),
        'calls': calls.map((c) => c.toJson()).toList(),
        'error': error,
      };
  factory Msg.fromJson(Map<String, dynamic> j) => Msg(
        j['role'] as String,
        text: (j['text'] ?? '') as String,
        atts: [for (final a in (j['atts'] as List? ?? [])) Att.fromJson(a as Map<String, dynamic>)],
        calls: [for (final c in (j['calls'] as List? ?? [])) Call.fromJson(c as Map<String, dynamic>)],
        error: j['error'] as String?,
      );
}

class Conv {
  Conv(this.id, this.title, {int? updated, List<Msg>? msgs})
      : updated = updated ?? DateTime.now().millisecondsSinceEpoch,
        msgs = msgs ?? [];
  final String id;
  String title;
  int updated;
  final List<Msg> msgs;

  Map<String, dynamic> toJson() =>
      {'id': id, 'title': title, 'updated': updated, 'msgs': msgs.map((m) => m.toJson()).toList()};
  factory Conv.fromJson(Map<String, dynamic> j) => Conv(
        j['id'] as String,
        j['title'] as String,
        updated: j['updated'] as int,
        msgs: [for (final m in j['msgs'] as List) Msg.fromJson(m as Map<String, dynamic>)],
      );
}
