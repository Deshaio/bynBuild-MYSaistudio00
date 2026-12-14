import 'dart:ui' show ImageFilter;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'attach.dart';
import 'markdown.dart';
import 'models.dart';
import 'settings.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

void openSettings(BuildContext context) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage()));

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final input = TextEditingController();
  final focus = FocusNode();
  final atts = <Att>[];

  @override
  void initState() {
    super.initState();
    input.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    input.dispose();
    focus.dispose();
    super.dispose();
  }

  bool get ready => store.model.trim().isNotEmpty && store.baseUrl.trim().isNotEmpty;

  Future<void> send() async {
    final text = input.text.trim();
    if (store.busy || (text.isEmpty && atts.isEmpty)) return;
    if (!ready) {
      toast(context, 'أكمل إعداد الـ API واختر النموذج أولًا');
      openSettings(context);
      return;
    }
    final a = List<Att>.of(atts);
    input.clear();
    setState(atts.clear);
    await store.send(text, a);
  }

  Future<void> pick(bool imagesOnly) async {
    FilePickerResult? r;
    try {
      r = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        withData: true,
        type: imagesOnly ? FileType.image : FileType.any,
      );
    } catch (_) {
      if (mounted) toast(context, 'تعذر فتح الملفات');
      return;
    }
    if (r == null || !mounted) return;
    for (final f in r.files) {
      if (atts.length >= 6) {
        toast(context, 'الحد الأقصى 6 مرفقات');
        break;
      }
      final (att, error) = attFrom(f, store.provider);
      if (error != null) {
        toast(context, error);
      } else if (att != null) {
        atts.add(att);
      }
    }
    setState(() {});
  }

  void attachMenu() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (sheet) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: const Icon(Icons.image_outlined, color: Pal.accent),
              title: const Text('صورة من المعرض'),
              onTap: () {
                Navigator.pop(sheet);
                pick(true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.attach_file, color: Pal.accent),
              title: const Text('ملف (نص، كود، PDF)'),
              subtitle: const Text('الـ PDF مع Anthropic فقط'),
              onTap: () {
                Navigator.pop(sheet);
                pick(false);
              },
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final pal = Pal.of(context);
          final conv = store.current;
          final msgs = conv?.msgs ?? const <Msg>[];
          return Scaffold(
            drawer: const AppDrawer(),
            appBar: AppBar(
              backgroundColor: pal.bg,
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: 0,
              centerTitle: true,
              title: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(conv != null && conv.title.isNotEmpty ? conv.title : 'شات ستوديو',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                Text(store.model.isEmpty ? 'لم يتم اختيار نموذج' : store.model,
                    textDirection: TextDirection.ltr, style: TextStyle(fontSize: 11, color: pal.muted)),
              ]),
              actions: [
                IconButton(tooltip: 'محادثة جديدة', onPressed: store.newChat, icon: const Icon(Icons.add_comment_outlined)),
                IconButton(tooltip: 'الإعدادات', onPressed: () => openSettings(context), icon: const Icon(Icons.tune_rounded)),
              ],
            ),
            body: Stack(children: [
              Positioned.fill(child: _Decor(pal)),
              Column(children: [
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: msgs.isEmpty ? _welcome(pal) : _list(msgs),
                    ),
                  ),
                ),
                Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760), child: _composer(pal))),
              ]),
            ]),
          );
        },
      );

  Widget _list(List<Msg> msgs) => SelectionArea(
        child: ListView.builder(
          reverse: true,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          itemCount: msgs.length,
          itemBuilder: (_, i) {
            final idx = msgs.length - 1 - i;
            final m = msgs[idx];
            return Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Pop(
                key: ObjectKey(m),
                animate: i < 2,
                child: m.role == 'user'
                    ? UserBubble(m)
                    : AssistantView(
                        m,
                        showAvatar: idx == 0 || msgs[idx - 1].role != 'assistant',
                        isLast: i == 0,
                      ),
              ),
            );
          },
        ),
      );

  Widget _welcome(Pal pal) {
    const ideas = [
      'اشرحلي فكرة معقدة ببساطة',
      'لخّص لي النص أو الملف المرفق',
      'ساعدني أكتب رسالة مهنية',
      'اكتبلي كود لحل مشكلة',
    ];
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Pop(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Orb(size: 96, animate: true),
            const SizedBox(height: 24),
            Text('أهلًا بيك 👋', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: pal.text)),
            const SizedBox(height: 8),
            Text(
              ready ? 'أنا جاهز. اكتب سؤالك أو أرفق صورة أو ملف' : 'اربط مفتاح الـ API علشان نبدأ',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: pal.muted),
            ),
            const SizedBox(height: 22),
            if (!ready)
              FilledButton.icon(
                onPressed: () => openSettings(context),
                icon: const Icon(Icons.key_rounded),
                label: const Text('إعداد الـ API'),
              )
            else
              Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                for (final s in ideas)
                  ActionChip(
                    label: Text(s),
                    backgroundColor: pal.surface,
                    side: BorderSide(color: pal.border),
                    onPressed: () {
                      input.text = s;
                      input.selection = TextSelection.collapsed(offset: s.length);
                      focus.requestFocus();
                    },
                  ),
              ]),
            if (store.agent) ...[
              const SizedBox(height: 18),
              Text('وضع الوكيل شغّال: أقدر أفتح روابط وأحسب وأحفظ ملاحظات',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: Pal.accent2)),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _composer(Pal pal) {
    final can = store.busy || input.text.trim().isNotEmpty || atts.isNotEmpty;
    final on = store.agent;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: pal.surface.withValues(alpha: .82),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: pal.border),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (atts.isNotEmpty) ...[
                  SizedBox(
                    height: 68,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: atts.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) => AttTile(atts[i], onRemove: () => setState(() => atts.removeAt(i))),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  IconButton(onPressed: attachMenu, icon: const Icon(Icons.add_circle_outline), color: pal.muted, tooltip: 'إرفاق'),
                  Expanded(
                    child: TextField(
                      controller: input,
                      focusNode: focus,
                      minLines: 1,
                      maxLines: 6,
                      keyboardType: TextInputType.multiline,
                      style: TextStyle(color: pal.text, fontSize: 16),
                      decoration: InputDecoration(
                        hintText: on ? 'اطلب من الوكيل مهمة...' : 'اكتب رسالتك...',
                        hintStyle: TextStyle(color: pal.muted),
                        filled: false,
                        isDense: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: can ? 1 : .45,
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: Pal.gradient,
                        boxShadow: [BoxShadow(color: Pal.accent.withValues(alpha: .45), blurRadius: 14, offset: const Offset(0, 4))],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: store.busy ? store.stop : send,
                          child: Center(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                              child: Icon(
                                store.busy ? Icons.stop_rounded : Icons.arrow_upward_rounded,
                                key: ValueKey(store.busy),
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ]),
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8, top: 4),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => store.setAgent(!store.agent),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: on ? Pal.gradient : null,
                          color: on ? null : pal.surface2,
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.auto_awesome, size: 15, color: on ? Colors.white : pal.muted),
                          const SizedBox(width: 6),
                          Text('وضع الوكيل',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: on ? Colors.white : pal.muted)),
                        ]),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Decor extends StatelessWidget {
  const _Decor(this.pal);
  final Pal pal;

  Widget glow(Color c, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [c.withValues(alpha: pal.dark ? .22 : .14), c.withValues(alpha: 0)]),
        ),
      );

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Stack(children: [
          PositionedDirectional(top: -120, end: -100, child: glow(Pal.accent, 360)),
          PositionedDirectional(bottom: 40, start: -140, child: glow(Pal.accent2, 340)),
        ]),
      );
}

class UserBubble extends StatelessWidget {
  const UserBubble(this.m, {super.key});
  final Msg m;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width * .82),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (m.atts.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Wrap(spacing: 6, runSpacing: 6, children: [for (final a in m.atts) AttTile(a, size: 84)]),
            ),
          if (m.text.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                gradient: Pal.bubble,
                borderRadius: BorderRadiusDirectional.only(
                  topStart: Radius.circular(22),
                  topEnd: Radius.circular(22),
                  bottomEnd: Radius.circular(22),
                  bottomStart: Radius.circular(6),
                ),
              ),
              child: Text(m.text,
                  textDirection: dirOf(m.text),
                  style: const TextStyle(color: Colors.white, fontSize: 15.5, height: 1.6)),
            ),
        ]),
      ),
    );
  }
}

class AssistantView extends StatelessWidget {
  const AssistantView(this.m, {super.key, required this.showAvatar, required this.isLast});
  final Msg m;
  final bool showAvatar, isLast;

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    final canRetry = isLast && !store.busy;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 34, child: showAvatar ? const Orb(size: 30) : null),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (m.text.isNotEmpty) Md(m.text),
          for (final c in m.calls)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: ToolCard(c)),
          if (m.streaming && m.text.isEmpty && m.calls.isEmpty)
            const Align(alignment: AlignmentDirectional.centerStart, child: Dots()),
          if (m.error != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: pal.danger.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: pal.danger.withValues(alpha: .4)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.error_outline, color: pal.danger, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text(m.error!, style: TextStyle(color: pal.text, height: 1.5))),
                ]),
                if (canRetry)
                  TextButton.icon(
                    onPressed: store.regenerate,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('إعادة المحاولة'),
                  ),
              ]),
            ),
          if (!m.streaming && m.text.isNotEmpty && m.error == null)
            Row(children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                color: pal.muted,
                tooltip: 'نسخ',
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: m.text));
                  if (context.mounted) toast(context, 'تم النسخ');
                },
                icon: const Icon(Icons.copy_rounded),
              ),
              if (canRetry && m.calls.isEmpty)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  iconSize: 20,
                  color: pal.muted,
                  tooltip: 'إعادة الإنشاء',
                  onPressed: store.regenerate,
                  icon: const Icon(Icons.refresh_rounded),
                ),
            ]),
        ]),
      ),
    ]);
  }
}

(String, IconData, String) _toolMeta(Call c) {
  final a = c.args;
  return switch (c.name) {
    'fetch_url' => ('فتح رابط', Icons.language, '${a['url'] ?? ''}'),
    'calculator' => ('حساب', Icons.calculate_outlined, '${a['expression'] ?? ''}'),
    'current_datetime' => ('الوقت الحالي', Icons.schedule, ''),
    'save_note' => ('حفظ ملاحظة', Icons.bookmark_add_outlined, '${a['text'] ?? ''}'),
    'list_notes' => ('قراءة الملاحظات', Icons.bookmarks_outlined, ''),
    _ => (c.name, Icons.build_outlined, ''),
  };
}

class ToolCard extends StatefulWidget {
  const ToolCard(this.call, {super.key});
  final Call call;
  @override
  State<ToolCard> createState() => _ToolCardState();
}

class _ToolCardState extends State<ToolCard> {
  bool open = false;

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    final c = widget.call;
    final (label, icon, summary) = _toolMeta(c);
    final running = c.result == null && store.busy;
    return GestureDetector(
      onTap: c.result == null ? null : () => setState(() => open = !open),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        alignment: Alignment.topCenter,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: pal.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: pal.border),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(icon, size: 20, color: Pal.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: pal.text, fontSize: 14)),
                  if (summary.isNotEmpty)
                    Text(summary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: dirOf(summary),
                        style: TextStyle(color: pal.muted, fontSize: 12.5)),
                ]),
              ),
              if (running)
                const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
              else if (c.result != null)
                Icon(c.ok ? Icons.check_circle : Icons.error, size: 20, color: c.ok ? const Color(0xFF34C38F) : pal.danger),
            ]),
            if (open && c.result != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: pal.surface2, borderRadius: BorderRadius.circular(10)),
                constraints: const BoxConstraints(maxHeight: 180),
                child: SingleChildScrollView(
                  child: Text(c.result!, textDirection: dirOf(c.result!), style: TextStyle(color: pal.text, fontSize: 12.5, height: 1.5)),
                ),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    return Drawer(
      backgroundColor: pal.surface,
      child: SafeArea(
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) => Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
              child: Row(children: [
                const Orb(size: 42),
                const SizedBox(width: 12),
                Text('شات ستوديو', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: pal.text)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    store.newChat();
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('محادثة جديدة'),
                ),
              ),
            ),
            Expanded(
              child: store.convs.isEmpty
                  ? Center(child: Text('لا توجد محادثات بعد', style: TextStyle(color: pal.muted)))
                  : ListView(padding: const EdgeInsets.symmetric(horizontal: 8), children: [
                      for (final c in store.convs)
                        ListTile(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          selected: c == store.current,
                          selectedTileColor: Pal.accent.withValues(alpha: .14),
                          leading: const Icon(Icons.chat_bubble_outline, size: 20),
                          title: Text(c.title.isEmpty ? 'محادثة' : c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20),
                            onPressed: () async {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (d) => AlertDialog(
                                  content: const Text('حذف المحادثة؟'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
                                    FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('حذف')),
                                  ],
                                ),
                              );
                              if (ok == true) store.delete(c);
                            },
                          ),
                          onTap: () {
                            store.select(c);
                            Navigator.pop(context);
                          },
                        ),
                    ]),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.tune_rounded),
              title: const Text('الإعدادات'),
              onTap: () {
                Navigator.pop(context);
                openSettings(context);
              },
            ),
          ]),
        ),
      ),
    );
  }
}
