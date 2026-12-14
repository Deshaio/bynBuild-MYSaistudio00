import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'models.dart';
import 'tools.dart';

final store = Store();

String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

class Store extends ChangeNotifier {
  late SharedPreferences _p;

  String provider = 'openai';
  String baseUrl = 'https://api.openai.com/v1';
  String apiKey = '';
  String model = '';
  String system = '';
  bool agent = false;
  final themeMode = ValueNotifier<String>('dark');

  List<Conv> convs = [];
  Conv? current;
  List<String> notes = [];
  bool busy = false;
  Runner? _runner;

  Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    provider = _p.getString('provider') ?? provider;
    baseUrl = _p.getString('baseUrl') ?? baseUrl;
    apiKey = _p.getString('apiKey') ?? '';
    model = _p.getString('model') ?? '';
    system = _p.getString('system') ?? '';
    agent = _p.getBool('agent') ?? false;
    themeMode.value = _p.getString('theme') ?? 'dark';
    notes = _p.getStringList('notes') ?? [];
    try {
      convs = [
        for (final c in jsonDecode(_p.getString('convs') ?? '[]') as List) Conv.fromJson(c as Map<String, dynamic>)
      ];
    } catch (_) {
      convs = [];
    }
  }

  void saveSettings() {
    _p.setString('provider', provider);
    _p.setString('baseUrl', baseUrl);
    _p.setString('apiKey', apiKey);
    _p.setString('model', model);
    _p.setString('system', system);
    _p.setBool('agent', agent);
    _p.setString('theme', themeMode.value);
    notifyListeners();
  }

  void setAgent(bool v) {
    agent = v;
    saveSettings();
  }

  Future<void> addNote(String text) async {
    notes.add(text);
    if (notes.length > 100) notes.removeAt(0);
    await _p.setStringList('notes', notes);
    notifyListeners();
  }

  Future<void> clearNotes() async {
    notes = [];
    await _p.setStringList('notes', notes);
    notifyListeners();
  }

  Future<void> _save() async {
    if (convs.length > 60) convs = convs.sublist(0, 60);
    await _p.setString('convs', jsonEncode(convs.map((c) => c.toJson()).toList()));
  }

  void newChat() {
    stop();
    current = null;
    notifyListeners();
  }

  void select(Conv c) {
    stop();
    current = c;
    notifyListeners();
  }

  Future<void> delete(Conv c) async {
    if (current == c) stop();
    convs.remove(c);
    if (current == c) current = null;
    notifyListeners();
    await _save();
  }

  Future<void> clearAll() async {
    stop();
    convs = [];
    current = null;
    notifyListeners();
    await _save();
  }

  void stop() => _runner?.cancel();

  Future<void> send(String text, List<Att> atts) async {
    if (busy) return;
    var conv = current;
    if (conv == null) {
      conv = Conv(_newId(), '');
      convs.insert(0, conv);
      current = conv;
    }
    conv.msgs.add(Msg('user', text: text, atts: atts));
    if (conv.title.isEmpty) {
      final t = text.isNotEmpty ? text.replaceAll('\n', ' ') : atts.first.name;
      conv.title = t.length > 36 ? '${t.substring(0, 36)}…' : t;
    }
    await _loop(conv);
  }

  Future<void> regenerate() async {
    final c = current;
    if (busy || c == null) return;
    while (c.msgs.isNotEmpty && c.msgs.last.role != 'user') {
      c.msgs.removeLast();
    }
    if (c.msgs.isEmpty) return;
    await _loop(c);
  }

  Future<void> _loop(Conv conv) async {
    busy = true;
    final runner = _runner = Runner();
    notifyListeners();
    try {
      final maxSteps = agent ? 8 : 1;
      for (var step = 0; step < maxSteps; step++) {
        final a = Msg('assistant')..streaming = true;
        conv.msgs.add(a);
        final history = conv.msgs.sublist(0, conv.msgs.length - 1);
        try {
          await runner.turn(this, history, a, agent, notifyListeners);
        } catch (e) {
          if (!runner.cancelled) a.error = describeError(e);
        }
        a.streaming = false;
        if (runner.cancelled) {
          if (a.text.isEmpty && a.calls.isEmpty && a.error == null) conv.msgs.remove(a);
          break;
        }
        if (a.error != null || a.calls.isEmpty) break;
        for (final c in a.calls) {
          if (runner.cancelled) break;
          final r = await runTool(c.name, c.args);
          c.result = r.$1;
          c.ok = r.$2;
          notifyListeners();
        }
        if (runner.cancelled) break;
        if (step == maxSteps - 1) {
          conv.msgs.add(Msg('assistant', error: 'وصل الوكيل للحد الأقصى من الخطوات ($maxSteps)'));
        }
      }
    } finally {
      busy = false;
      _runner = null;
      conv.updated = DateTime.now().millisecondsSinceEpoch;
      convs.remove(conv);
      convs.insert(0, conv);
      notifyListeners();
      await _save();
    }
  }
}
