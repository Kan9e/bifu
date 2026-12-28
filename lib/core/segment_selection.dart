import 'dart:convert';

import '../data/models.dart';
import 'html_ast.dart';

/// 划线评论的选区解析：把系统选区文本换算成知乎要求的
/// `{paragraph_id, start/end offset}`（与正文 HTML 的 `p[data-pid]` 对应）。
///
/// 知乎的 `segment_infos[].text` 是服务端段落文本，offsets 相对它计算；
/// 没有 `segment_infos` 时回退到客户端 AST 中带 `data-pid` 的段落。
ZhihuSegmentTarget? resolveSegmentTarget(
  String rawSelection, {
  required List<ZhihuSegmentInfo> serverSegments,
  required ParsedRichContent parsed,
}) {
  final selection = rawSelection.trim();
  if (selection.isEmpty) return null;

  // 选区可能跨段：优先整段匹配，再按行拆开，长的先试。
  final candidates = <String>{
    selection,
    ...selection.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty),
  }.toList()..sort((a, b) => b.length.compareTo(a.length));

  for (final candidate in candidates) {
    for (final info in serverSegments) {
      if (info.pid.isEmpty) continue;
      final range = locateInParagraph(info.text, candidate);
      if (range == null) continue;
      return ZhihuSegmentTarget(
        content: info.text.substring(range.start, range.end),
        paragraphId: info.pid,
        startOffset: range.start,
        endOffset: range.end,
      );
    }
    for (final block in parsed.blocks) {
      if (block is! ParagraphBlock || block.paragraphId.isEmpty) continue;
      final text = plainParagraph(block);
      final range = locateInParagraph(text, candidate);
      if (range == null) continue;
      return ZhihuSegmentTarget(
        content: text.substring(range.start, range.end),
        paragraphId: block.paragraphId,
        startOffset: range.start,
        endOffset: range.end,
      );
    }
  }
  return null;
}

/// 段落 AST 的纯文本（用于推算选区偏移）。
String plainParagraph(ParagraphBlock block) {
  final buf = StringBuffer();
  for (final node in block.inlines) {
    switch (node) {
      case TextInline():
        buf.write(node.text);
      case LinkInline():
        buf.write(node.text);
      case MathInline():
        buf.write(node.tex);
    }
  }
  return buf.toString();
}

/// 在段落文本中定位选区，返回基于原段落的 [start, end) 偏移。
/// 先精确匹配，再在折叠空白后的文本上匹配并映射回原索引。
({int start, int end})? locateInParagraph(String text, String selection) {
  final sel = selection.trim();
  if (sel.isEmpty || text.isEmpty) return null;
  final exact = text.indexOf(sel);
  if (exact >= 0) return (start: exact, end: exact + sel.length);

  final norm = StringBuffer();
  final indexMap = <int>[];
  var lastSpace = true;
  for (var i = 0; i < text.length; i++) {
    final ch = text[i];
    if (ch.trim().isEmpty) {
      if (!lastSpace) {
        norm.write(' ');
        indexMap.add(i);
        lastSpace = true;
      }
    } else {
      norm.write(ch);
      indexMap.add(i);
      lastSpace = false;
    }
  }
  final needle = sel.replaceAll(RegExp(r'\s+'), ' ');
  if (needle.isEmpty) return null;
  final idx = norm.toString().indexOf(needle);
  if (idx < 0) return null;
  return (
    start: indexMap[idx],
    end: indexMap[idx + needle.length - 1] + 1,
  );
}

/// 解析知乎 `segment_infos` 中的划线数据（同时兼容 `segment_infos` 字符串）。
List<ZhihuSegmentInfo> parseSegmentInfos(Object? raw) {
  Object? decoded = raw;
  if (decoded is String && decoded.trim().isNotEmpty) {
    try {
      decoded = jsonDecode(decoded);
    } on FormatException {
      return const [];
    }
  }
  if (decoded is! List) return const [];
  return [
    for (final item in decoded.whereType<Map>())
      ZhihuSegmentInfo.fromJson(Map<String, dynamic>.from(item)),
  ];
}
