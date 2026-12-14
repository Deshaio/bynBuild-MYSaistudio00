import 'package:flutter/material.dart';

import 'api.dart';
import 'store.dart';
import 'theme.dart';

const presets = <(String, String, String)>[
  ('OpenAI', 'openai', 'https://api.openai.com/v1'),
  ('Anthropic', 'anthropic', 'https://api.anthropic.com/v1'),
  ('OpenRouter', 'openai', 'https://openrouter.ai/api/v1'),
  ('Groq', 'openai', 'https://api.groq.com/openai/v1'),
  ('DeepSeek', 'openai', 'https://api.deepseek.com/v1'),
  ('Gemini', 'openai', 'https://generativelanguage.googleapis.com/v1beta/openai'),
  ('Ollama (شبكتك)', 'openai', 'http://192.168.1.10:11434/v1'),
];

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final base = TextEditingController(text: store.baseUrl);
  late final key = TextEditingController(text: store.apiKey);
  late final model = TextEditingController(text: store.model);
  late final system = TextEditingController(text: store.system);
  bool hide = true;
  bool loading = false;

  @override
  void dispose() {
    for (final c in [base, key, model, system]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> loadModels() async {
    setState(() => loading = true);
    try {
      final ids = await fetchModels(store);
      if (!mounted) return;
      if (ids.isEmpty) {
        toast(context, 'لم يتم العثور على نماذج');
      } else {
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (sheet) => SizedBox(
            height: MediaQuery.of(sheet).size.height * .7,
            child: ListView(children: [
              for (final id in ids)
                ListTile(
                  title: Text(id, textDirection: TextDirection.ltr),
                  selected: id == store.model,
                  onTap: () {
                    model.text = id;
                    store.model = id;
                    store.saveSettings();
                    Navigator.pop(sheet);
                  },
                ),
            ]),
          ),
        );
      }
    } catch (e) {
      if (mounted) toast(context, describeError(e));
    }
    if (mounted) setState(() => loading = false);
  }

  Widget section(String title, List<Widget> children) => Padding(
        padding: const EdgeInsets.only(bottom: 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Pal.accent)),
          ),
          ...children,
        ]),
      );

  Widget gap() => const SizedBox(height: 12);

  Future<bool> confirm(String text) async =>
      await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
          content: Text(text),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('تأكيد')),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات'), centerTitle: true),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(padding: const EdgeInsets.all(18), children: [
              section('المزوّد', [
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final p in presets)
                    ChoiceChip(
                      label: Text(p.$1),
                      selected: store.baseUrl == p.$3 && store.provider == p.$2,
                      onSelected: (_) => setState(() {
                        store.provider = p.$2;
                        store.baseUrl = p.$3;
                        base.text = p.$3;
                        store.saveSettings();
                      }),
                    ),
                ]),
                gap(),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'openai', label: Text('OpenAI متوافق')),
                    ButtonSegment(value: 'anthropic', label: Text('Anthropic')),
                  ],
                  selected: {store.provider},
                  onSelectionChanged: (s) => setState(() {
                    store.provider = s.first;
                    store.saveSettings();
                  }),
                ),
                gap(),
                TextField(
                  controller: base,
                  textDirection: TextDirection.ltr,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(labelText: 'رابط الـ API (Base URL)'),
                  onChanged: (v) {
                    store.baseUrl = v;
                    store.saveSettings();
                  },
                ),
                gap(),
                TextField(
                  controller: key,
                  obscureText: hide,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: 'مفتاح الـ API',
                    helperText: 'محفوظ على جهازك داخل بيانات التطبيق، ويُرسل للمزوّد المختار فقط',
                    helperMaxLines: 2,
                    suffixIcon: IconButton(
                      icon: Icon(hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => hide = !hide),
                    ),
                  ),
                  onChanged: (v) {
                    store.apiKey = v;
                    store.saveSettings();
                  },
                ),
                gap(),
                TextField(
                  controller: model,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(labelText: 'اسم النموذج (Model)'),
                  onChanged: (v) {
                    store.model = v;
                    store.saveSettings();
                  },
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: loading ? null : loadModels,
                    icon: loading
                        ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.cloud_download_outlined),
                    label: const Text('جلب النماذج المتاحة'),
                  ),
                ),
                Text('مع Ollama استخدم عنوان الجهاز على شبكتك بدل localhost.',
                    style: TextStyle(color: pal.muted, fontSize: 12.5)),
              ]),
              section('السلوك', [
                TextField(
                  controller: system,
                  minLines: 2,
                  maxLines: 6,
                  decoration: const InputDecoration(labelText: 'تعليمات النظام (اختياري)'),
                  onChanged: (v) {
                    store.system = v;
                    store.saveSettings();
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('وضع الوكيل'),
                  subtitle: const Text('يفتح الروابط، يحسب، ويحفظ ملاحظات. يحتاج نموذجًا يدعم الأدوات'),
                  value: store.agent,
                  onChanged: store.setAgent,
                ),
              ]),
              section('المظهر', [
                ValueListenableBuilder<String>(
                  valueListenable: store.themeMode,
                  builder: (_, mode, __) => SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'dark', label: Text('داكن'), icon: Icon(Icons.dark_mode_outlined)),
                      ButtonSegment(value: 'light', label: Text('فاتح'), icon: Icon(Icons.light_mode_outlined)),
                      ButtonSegment(value: 'system', label: Text('النظام')),
                    ],
                    selected: {mode},
                    onSelectionChanged: (s) {
                      store.themeMode.value = s.first;
                      store.saveSettings();
                    },
                  ),
                ),
              ]),
              section('البيانات', [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.bookmarks_outlined),
                  title: Text('ملاحظات الوكيل (${store.notes.length})'),
                  trailing: TextButton(
                    onPressed: store.notes.isEmpty
                        ? null
                        : () async {
                            if (await confirm('مسح كل ملاحظات الوكيل؟')) {
                              await store.clearNotes();
                              if (mounted) setState(() {});
                            }
                          },
                    child: const Text('مسح'),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.delete_sweep_outlined),
                  title: Text('المحادثات (${store.convs.length})'),
                  trailing: TextButton(
                    onPressed: store.convs.isEmpty
                        ? null
                        : () async {
                            if (await confirm('مسح كل المحادثات؟')) {
                              await store.clearAll();
                              if (mounted) setState(() {});
                            }
                          },
                    child: const Text('مسح'),
                  ),
                ),
                Text('الصور وملفات PDF لا تُحفظ مع المحادثة بعد إغلاق التطبيق، فقط نصوصها وأسماؤها.',
                    style: TextStyle(color: pal.muted, fontSize: 12.5)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}
