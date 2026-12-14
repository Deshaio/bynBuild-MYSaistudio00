import 'dart:convert';

import 'package:file_picker/file_picker.dart';

import 'models.dart';

const _mb = 1024 * 1024;

/// Turns a picked file into an attachment, or returns an error message.
(Att?, String?) attFrom(PlatformFile f, String provider) {
  final bytes = f.bytes;
  if (bytes == null) return (null, 'تعذر قراءة «${f.name}»');
  final ext = (f.extension ?? '').toLowerCase();
  const images = {
    'png': 'image/png',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'gif': 'image/gif',
    'webp': 'image/webp',
  };
  if (images.containsKey(ext)) {
    if (bytes.length > 5 * _mb) return (null, 'الصورة «${f.name}» أكبر من 5 ميجا');
    return (Att(f.name, images[ext]!, bytes: bytes), null);
  }
  if (ext == 'pdf') {
    if (provider != 'anthropic') return (null, 'ملفات PDF مدعومة مع Anthropic فقط');
    if (bytes.length > 10 * _mb) return (null, 'الملف «${f.name}» أكبر من 10 ميجا');
    return (Att(f.name, 'application/pdf', bytes: bytes), null);
  }
  if (bytes.length > _mb) return (null, 'الملف «${f.name}» أكبر من 1 ميجا');
  try {
    var t = utf8.decode(bytes);
    if (t.contains('\u0000')) throw const FormatException('binary');
    if (t.length > 60000) t = '${t.substring(0, 60000)}\n...[تم اقتطاع باقي الملف]';
    return (Att(f.name, 'text/plain', text: t), null);
  } catch (_) {
    return (null, 'نوع «${f.name}» غير مدعوم. المدعوم: صور، ملفات نصية وكود، وPDF');
  }
}
