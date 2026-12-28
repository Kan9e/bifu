import 'package:bifu/core/html_ast.dart';
import 'package:bifu/core/segment_selection.dart';
import 'package:bifu/data/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('知乎划线数据（segment_infos）解析', () {
    test('解析段落 pid、文本与多条 marks', () {
      final infos = parseSegmentInfos([
        {
          'pid': 'KFR9BNtv',
          'text': '都不能称为 Rust 的杀手级项目，但它很稳。',
          'marks': [
            {
              'start_index': 0,
              'end_index': 17,
              'seg_info': {
                'seg_ids': ['seg-a'],
                'is_like': 1,
                'like_count': 5,
                'comment_count': 2,
                'my_comment_count': 1,
                'is_span': 0,
              },
            },
            {
              'start_index': 18,
              'end_index': 23,
              'seg_info': {
                'seg_ids': 'seg-b,seg-c',
                'is_like': false,
                'like_count': 0,
                'comment_count': 0,
              },
            },
          ],
        },
      ]);
      expect(infos, hasLength(1));
      final info = infos.single;
      expect(info.pid, 'KFR9BNtv');
      expect(info.text, '都不能称为 Rust 的杀手级项目，但它很稳。');
      expect(info.marks, hasLength(2));
      final first = info.marks.first;
      expect(first.startIndex, 0);
      expect(first.endIndex, 17);
      expect(first.segIds, ['seg-a']);
      expect(first.segmentId, 'seg-a');
      expect(first.isLike, isTrue);
      expect(first.likeCount, 5);
      expect(first.commentCount, 2);
      expect(first.myCommentCount, 1);
      final second = info.marks.last;
      expect(second.segIds, ['seg-b', 'seg-c']);
      expect(second.segmentId, 'seg-b,seg-c');
      expect(second.isLike, isFalse);
    });

    test('错误/空数据返回空列表，不抛异常', () {
      expect(parseSegmentInfos(null), isEmpty);
      expect(parseSegmentInfos('not json'), isEmpty);
      expect(parseSegmentInfos([]), isEmpty);
    });

    test('allow_segment_interaction 兼容 0/1 与 bool', () {
      final detail = ZhihuContentDetail(
        type: ZhihuItemType.answer,
        id: 1,
        title: 't',
        segmentInfos: const [],
        allowSegmentInteraction: false,
      );
      expect(detail.allowSegmentInteraction, isFalse);
      final copy = detail.copyWith(commentCount: 3);
      expect(copy.allowSegmentInteraction, isFalse);
      expect(copy.segmentInfos, isEmpty);
    });
  });

  group('选区 → 段落偏移', () {
    const paragraph = 'hello   world\nsecond line';
    test('精确匹配', () {
      expect(locateInParagraph(paragraph, 'world'), (
        start: 8,
        end: 13,
      ));
    });

    test('折叠空白后映射回原索引', () {
      final r = locateInParagraph('a  b   c', 'b c');
      expect(r, isNotNull);
      expect('a  b   c'.substring(r!.start, r.end), 'b   c');
    });

    test('空白折叠映射到 hello world', () {
      const text = '你好   世界，欢迎阅读';
      final r = locateInParagraph(text, '你好 世界');
      expect(r, isNotNull);
      expect(text.substring(r!.start, r.end), '你好   世界');
    });

    test('找不到返回 null', () {
      expect(locateInParagraph('abc', 'zzz'), isNull);
      expect(locateInParagraph('', 'a'), isNull);
    });

    test('不在段落中的选区不生成划线目标', () {
      const parsed = ParsedRichContent(
        blocks: [
          ParagraphBlock(
            [TextInline('第一段正文')],
            paragraphId: 'p1',
          ),
          ParagraphBlock(
            [TextInline('第二段正文')],
            paragraphId: 'p2',
          ),
        ],
        imageUrls: [],
      );
      final target = resolveSegmentTarget(
        '第二段正文',
        serverSegments: const [],
        parsed: parsed,
      );
      expect(target, isNotNull);
      expect(target!.paragraphId, 'p2');
      expect(target.startOffset, 0);
      expect(target.endOffset, 5);
      expect(target.content, '第二段正文');
      expect(target.hasSegmentId, isFalse);
      expect(
        resolveSegmentTarget(
          '不存在的内容',
          serverSegments: const [],
          parsed: parsed,
        ),
        isNull,
      );
    });

    test('优先使用服务端 segment_infos 的段落文本作为偏移基准', () {
      final infos = [
        ZhihuSegmentInfo(
          pid: 'server-pid',
          text: '这是一段   被服务端下发的段落文本',
        ),
      ];
      final parsed = parseZhihuHtml(
        '<p data-pid="server-pid">这是一段 被服务端下发的段落文本</p>',
      );
      final target = resolveSegmentTarget(
        '被服务端下发的段落',
        serverSegments: infos,
        parsed: parsed,
      );
      expect(target, isNotNull);
      expect(target!.paragraphId, 'server-pid');
      final text = infos.single.text;
      expect(text.substring(target.startOffset, target.endOffset), '被服务端下发的段落');
    });

    test('跨段选区取落在单个段落里的最长一行', () {
      const parsed = ParsedRichContent(
        blocks: [
          ParagraphBlock([TextInline('第一段的结尾句子')], paragraphId: 'p1'),
          ParagraphBlock([TextInline('第二段的开头句子')], paragraphId: 'p2'),
        ],
        imageUrls: [],
      );
      final target = resolveSegmentTarget(
        '第一段的结尾句子\n第二段的开头句子',
        serverSegments: const [],
        parsed: parsed,
      );
      expect(target, isNotNull);
      expect(target!.paragraphId, 'p1');
      expect(target.content, '第一段的结尾句子');
    });

    test('没有 pid 的段落不参与划线', () {
      final parsed = parseZhihuHtml('<p>没有 pid 的段落</p>');
      expect(
        resolveSegmentTarget(
          '没有 pid 的段落',
          serverSegments: const [],
          parsed: parsed,
        ),
        isNull,
      );
    });

    test('表单里的 data-pid 会被解析进段落', () {
      final parsed = parseZhihuHtml('<p data-pid="abc">带 pid 的段落</p>');
      final block = parsed.blocks.single as ParagraphBlock;
      expect(block.paragraphId, 'abc');
      expect(plainParagraph(block), '带 pid 的段落');
    });
  });
}
