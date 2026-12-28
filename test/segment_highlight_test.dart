import 'package:bifu/core/html_ast.dart';
import 'package:bifu/data/models.dart';
import 'package:bifu/data/settings.dart';
import 'package:bifu/ui/theme.dart';
import 'package:bifu/ui/widgets/rich_content.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('正文划线高亮渲染', () {
    late BifuSettings settings;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      settings = BifuSettings(prefs);
    });

    Widget host({
      required ParsedRichContent content,
      required List<ZhihuSegmentInfo> segments,
      void Function(ZhihuSegmentInfo info, ZhihuSegmentMark mark)? onTap,
      void Function(String url)? onLinkTap,
      bool preferParagraphTap = false,
      bool selectionArea = false,
    }) {
      Widget body = RichContentView(
        content: content,
        onLinkTap: onLinkTap ?? (_) {},
        onImageTap: (_, _) {},
        segmentInfos: segments,
        onSegmentTap: onTap,
        preferParagraphTap: preferParagraphTap,
      );
      if (selectionArea) body = SelectionArea(child: body);
      return ChangeNotifierProvider<BifuSettings>.value(
        value: settings,
        child: PrismApp(
          theme: bifuTheme(brightness: Brightness.light, accentArgb: 0xFF0066FF),
          home: PrismScaffold(
            bar: const PreferredSize(
              preferredSize: Size.zero,
              child: SizedBox.shrink(),
            ),
            body: SingleChildScrollView(
              child: body,
            ),
          ),
        ),
      );
    }

    const text = '这是被划线的重点句子，后面是普通文字。';
    const mark = ZhihuSegmentMark(
      startIndex: 2,
      endIndex: 10,
      segIds: ['seg-1'],
      likeCount: 3,
      commentCount: 1,
    );
    final segments = [
      const ZhihuSegmentInfo(pid: 'p1', text: text, marks: [mark]),
    ];

    List<TextSpan> flatten(InlineSpan? span) {
      final out = <TextSpan>[];
      if (span is TextSpan) {
        out.add(span);
        for (final child in span.children ?? const <InlineSpan>[]) {
          out.addAll(flatten(child));
        }
      }
      return out;
    }

    testWidgets('段落按 marks 切片显示高亮并绑定点击回调', (tester) async {
      ZhihuSegmentMark? tapped;
      await tester.pumpWidget(
        host(
          content: parseZhihuHtml('<p data-pid="p1">$text</p>'),
          segments: segments,
          onTap: (info, m) {
            tapped = m;
            expect(info.pid, 'p1');
          },
        ),
      );
      await tester.pump();

      final rich = tester.widget<Text>(find.byType(Text).first);
      final spans = flatten(rich.textSpan);
      final highlighted = spans.where(
        (s) => s.style?.decorationStyle == TextDecorationStyle.dotted,
      );
      expect(highlighted, isNotEmpty);
      for (final s in highlighted) {
        expect(s.style?.decoration, TextDecoration.underline);
        expect(s.style?.decorationStyle, TextDecorationStyle.dotted);
        // 用户要求：划线只要线，不要底色。
        expect(s.style?.backgroundColor, isNull);
      }
      final joined = highlighted.map((s) => s.text).join();
      expect(joined, '被划线的重点句子');
      expect(find.textContaining('后面是普通文字', findRichText: true), findsOneWidget);

      final target = highlighted.firstWhere((s) => s.recognizer != null);
      (target.recognizer! as TapGestureRecognizer).onTap!();
      expect(tapped, isNotNull);
      expect(tapped!.segIds, ['seg-1']);
      expect(tapped!.likeCount, 3);
    });

    testWidgets('没有 onSegmentTap 时只展示高亮不响应点击', (tester) async {
      await tester.pumpWidget(
        host(
          content: parseZhihuHtml('<p data-pid="p1">$text</p>'),
          segments: segments,
        ),
      );
      await tester.pump();
      final rich = tester.widget<Text>(find.byType(Text).first);
      final highlighted = flatten(
        rich.textSpan,
      ).where(
        (s) => s.style?.decorationStyle == TextDecorationStyle.dotted,
      ).toList();
      expect(highlighted, isNotEmpty);
      expect(highlighted.every((s) => s.style?.backgroundColor == null), isTrue);
      expect(highlighted.every((s) => s.recognizer == null), isTrue);
    });

    testWidgets('SelectionArea 内段落级点击分派：划线进评论、链接照常打开', (tester) async {
      ZhihuSegmentMark? tapped;
      String? openedLink;
      await tester.pumpWidget(
        host(
          content: parseZhihuHtml(
            '<p data-pid="p1">$text <a href="https://example.com/x">链接文字</a></p>',
          ),
          segments: segments,
          preferParagraphTap: true,
          selectionArea: true,
          onTap: (info, m) => tapped = m,
          onLinkTap: (url) => openedLink = url,
        ),
      );
      await tester.pump();
      final richFinder = find
          .descendant(
            of: find.byType(RichContentView),
            matching: find.byType(RichText),
          )
          .first;
      final paragraph = tester.renderObject<RenderParagraph>(richFinder);

      // 点划线中段（第 4 个字符）
      final markBoxes = paragraph.getBoxesForSelection(
        const TextSelection(baseOffset: 2, extentOffset: 10),
      );
      expect(markBoxes, isNotEmpty);
      await tester.tapAt(
        paragraph.localToGlobal(markBoxes.first.toRect().center),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(tapped, isNotNull);
      expect(tapped!.segIds, ['seg-1']);

      // 点后面的链接（纯文本 21 字符 + 空格 = 22，链接从 22 开始）
      tapped = null;
      final linkBoxes = paragraph.getBoxesForSelection(
        const TextSelection(baseOffset: 22, extentOffset: 26),
      );
      expect(linkBoxes, isNotEmpty);
      await tester.tapAt(
        paragraph.localToGlobal(linkBoxes.first.toRect().center),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(openedLink, 'https://example.com/x');
    });
  });
}
