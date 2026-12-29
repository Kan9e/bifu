import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:provider/provider.dart';

import '../../core/html_ast.dart';
import '../../core/latex_text.dart';
import '../../data/font_scale.dart';
import '../../data/models.dart';
import '../../data/settings.dart';
import '../font_tuning.dart';
import 'common.dart';
import 'glyphs.dart';
import 'image_origin.dart';
import 'remote_image.dart';

/// 知乎长文 HTML AST 原生渲染器（惰性 Sliver / Column 均支持）。
class RichContentView extends StatelessWidget {
  const RichContentView({
    super.key,
    required this.content,
    required this.onLinkTap,
    required this.onImageTap,
    this.onImageLongPress,
    this.onVideoTap,
    this.segmentInfos = const [],
    this.onSegmentTap,
    this.preferParagraphTap = false,
  });

  final ParsedRichContent content;
  final void Function(String url) onLinkTap;
  final void Function(List<String> allImages, int index) onImageTap;
  final void Function(String originalUrl)? onImageLongPress;

  /// 点击正文里的「知乎视频」卡片：交给原生播放页，未提供时退化为打开链接。
  final void Function(VideoBlock block)? onVideoTap;

  /// 知乎下发的正文划线（`segment_infos`）：按段落 `pid` 在正文里渲染高亮。
  final List<ZhihuSegmentInfo> segmentInfos;

  /// 点击已有划线（点赞 / 查看划线评论），为空时只展示不高亮交互。
  final void Function(ZhihuSegmentInfo info, ZhihuSegmentMark mark)?
  onSegmentTap;

  /// 在 SelectionArea 内推荐开启：选区手势会抢走 TextSpan 自身的
  /// `TapGestureRecognizer`，改由段落级手势 + RenderParagraph 命中来分派
  /// 划线点击与链接点击（长按选区不受影响）。
  final bool preferParagraphTap;

  @override
  Widget build(BuildContext context) {
    final (:lineHeight, :blockSpacing, :fontScale) = context
        .select<
          BifuSettings,
          ({double lineHeight, double blockSpacing, double fontScale})
        >(
          (s) => (
            lineHeight: s.lineHeight,
            blockSpacing: s.blockSpacing,
            fontScale: s.fontScale,
          ),
        );
    if (content.blocks.isEmpty) return const SizedBox.shrink();
    final segments = <String, ZhihuSegmentInfo>{
      for (final info in segmentInfos)
        if (info.pid.isNotEmpty) info.pid: info,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < content.blocks.length; i++)
          Padding(
            padding: EdgeInsets.only(
              bottom: i == content.blocks.length - 1 ? 0 : blockSpacing,
            ),
            child: _buildBlock(
              context,
              content.blocks[i],
              lineHeight: lineHeight,
              fontScale: fontScale,
              segments: segments,
            ),
          ),
      ],
    );
  }

  Widget _buildBlock(
    BuildContext context,
    ContentBlock block, {
    required double lineHeight,
    required double fontScale,
    required Map<String, ZhihuSegmentInfo> segments,
  }) {
    final scheme = context.colorScheme;
    final baseStyle = context.tuneText(
      AppTextStyle.body,
      FontCategory.body,
      height: lineHeight,
      color: scheme.onSurface,
    );

    return switch (block) {
      ParagraphBlock(:final inlines, :final paragraphId) => _RichInlineText(
        inlines: inlines,
        baseStyle: baseStyle,
        onLinkTap: onLinkTap,
        segment: paragraphId.isEmpty ? null : segments[paragraphId],
        onSegmentTap: onSegmentTap,
        preferParagraphTap: preferParagraphTap,
      ),
      HeadingBlock(:final level, :final text) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          text,
          style: baseStyle.copyWith(
            fontSize: switch (level) {
              1 => (baseStyle.fontSize ?? 16) * 1.35,
              2 => (baseStyle.fontSize ?? 16) * 1.22,
              3 => (baseStyle.fontSize ?? 16) * 1.12,
              _ => (baseStyle.fontSize ?? 16) * 1.05,
            },
            fontWeight: FontWeightScope.resolve(context, FontWeight.w700),
            height: 1.35,
          ),
        ),
      ),
      QuoteBlock(:final inlines, :final cite) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(10),
          border: Border(
            left: BorderSide(color: scheme.primary, width: 3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _RichInlineText(
              inlines: inlines,
              baseStyle: baseStyle.copyWith(color: scheme.onSurfaceVariant),
              onLinkTap: onLinkTap,
            ),
            if (cite.isNotEmpty)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onLinkTap(cite),
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GlyphIcon(BifuGlyphs.link, size: 13, color: scheme.primary),
                      const SizedBox(width: 4),
                      Text(
                        '查看引用内容',
                        style: AppTextStyle.caption1
                            .of(context)
                            .copyWith(color: scheme.primary),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
      CodeBlock(:final code, :final language) => Container(
        width: double.infinity,
        decoration: ShapeDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.7),
          shape: AppShape.all(context.corner(12)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 4),
              child: Row(
                children: [
                  Text(
                    language.isEmpty ? 'CODE' : language.toUpperCase(),
                    style: AppTextStyle.caption2
                        .of(context, emphasized: true)
                        .copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const Spacer(),
                  BifuTapSurface(
                    radius: 6,
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: code));
                      showBifuToast(context, '代码已复制');
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      child: Text(
                        '复制',
                        style: AppTextStyle.caption1
                            .of(context)
                            .copyWith(color: scheme.primary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Text(
                code,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13 * fontScale,
                  height: 1.5,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
      ListBlock(:final ordered, :final items) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    child: Text(
                      ordered ? '${i + 1}.' : '•',
                      style: baseStyle.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeightScope.resolve(
                          context,
                          FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _RichInlineText(
                      inlines: items[i],
                      baseStyle: baseStyle,
                      onLinkTap: onLinkTap,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      ImageBlock() => _buildImageBlock(context, block),
      VideoBlock() => _VideoCard(
        block: block,
        onTap: () {
          final handler = onVideoTap;
          if (handler != null) {
            handler(block);
          } else {
            onLinkTap(block.url);
          }
        },
      ),
      LinkCardBlock(:final title, :final href) => BifuCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        onPressed: () => onLinkTap(href),
        child: Row(
          children: [
            GlyphIcon(BifuGlyphs.link, size: 18, color: scheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.subheadline.of(context).copyWith(
                      fontWeight: FontWeightScope.resolve(
                        context,
                        FontWeight.w500,
                      ),
                    ),
                  ),
                  Text(
                    href,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.caption2
                        .of(context)
                        .copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      MathBlock(:final tex) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: ShapeDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
          shape: AppShape.all(context.corner(12)),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Text(
            latexToReadableText(tex),
            style: TextStyle(
              fontFamily: 'serif',
              fontSize: 16 * fontScale,
              fontStyle: FontStyle.italic,
              color: scheme.onSurface,
            ),
          ),
        ),
      ),
      DividerBlock() => Container(
        height: 1,
        margin: const EdgeInsets.symmetric(vertical: 6),
        color: scheme.outlineVariant.withValues(alpha: 0.4),
      ),
      TableBlock(:final rows) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var r = 0; r < rows.length; r++)
                Container(
                  color: r == 0
                      ? scheme.surfaceContainerHighest.withValues(alpha: 0.6)
                      : null,
                  child: Row(
                    children: [
                      for (final cell in rows[r])
                        Container(
                          width: 120,
                          padding: const EdgeInsets.all(8),
                          child: Text(
                            cell,
                            style: AppTextStyle.footnote.of(
                              context,
                              emphasized: r == 0,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    };
  }

  Widget _buildImageBlock(BuildContext context, ImageBlock img) {
    final idx = content.imageUrls.indexOf(img.originalUrl);
    if (img.width != null &&
        img.height != null &&
        img.width! > 0 &&
        img.height! > 0) {
      ImageDimensionHint.record(img.originalUrl, img.width!, img.height!);
      ImageDimensionHint.record(img.url, img.width!, img.height!);
    }
    final aspect = img.aspectRatio?.clamp(0.45, 3.0);
    // 超长截屏（高 > 宽 * 3）收窄解码宽度至 480，防止单张 RGBA 位图冲垮 ImageCache。
    final isLongImage =
        img.width != null &&
        img.height != null &&
        img.width! > 0 &&
        img.height! > img.width! * 3;
    final maxDecodeWidth = isLongImage ? 480 : 1080;
    return LayoutBuilder(
      builder: (context, constraints) {
        // 平板的内容列能到 840：正文图片停在 mediaMaxWidth（720），
        // 手机上一张 4:3 图不至于占掉半屏以外还继续长高。
        final available = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : mediaMaxWidth;
        final width = mediaMaxWidthFor(available);
        final child = ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: aspect != null
              ? AspectRatio(
                  aspectRatio: aspect,
                  child: RemoteImage(
                    url: img.url,
                    width: double.infinity,
                    maxCacheWidth: maxDecodeWidth,
                    fit: BoxFit.cover,
                  ),
                )
              : RemoteImage(
                  url: img.url,
                  width: double.infinity,
                  maxCacheWidth: maxDecodeWidth,
                  fit: BoxFit.cover,
                ),
        );
        return Align(
          alignment: Alignment.center,
          child: SizedBox(
            width: width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GestureDetector(
                  onTap: () => onImageTap(
                    content.imageUrls.isNotEmpty
                        ? content.imageUrls
                        : [img.originalUrl],
                    idx >= 0 ? idx : 0,
                  ),
                  onLongPress: onImageLongPress == null
                      ? null
                      : () => onImageLongPress!(img.originalUrl),
                  child: ImageOriginAnchor(
                    tag: bifuImageHeroTag(img.originalUrl),
                    cornerRadius: 12,
                    fit: BoxFit.cover,
                    child: ImagePressFeedback(
                      cornerRadius: 12,
                      child: child,
                    ),
                  ),
                ),
                if (img.caption.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    img.caption,
                    textAlign: TextAlign.center,
                    style: AppTextStyle.caption1.of(
                      context,
                    ).copyWith(color: context.colorScheme.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _VideoCard extends StatelessWidget {
  const _VideoCard({required this.block, required this.onTap});

  final VideoBlock block;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return BifuCard(
      padding: EdgeInsets.zero,
      radius: AppCorner.lg,
      onPressed: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppCorner.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (block.coverUrl.isNotEmpty)
                    RemoteImage(
                      url: block.coverUrl,
                      fit: BoxFit.cover,
                      maxCacheWidth: 1080,
                    )
                  else
                    ColoredBox(color: scheme.surfaceContainerHighest),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00000000), Color(0x66000000)],
                      ),
                    ),
                  ),
                  Center(
                    child: Container(
                      width: 54,
                      height: 54,
                      decoration: const ShapeDecoration(
                        color: Color(0x73000000),
                        shape: CircleBorder(),
                      ),
                      alignment: Alignment.center,
                      child: const GlyphIcon(
                        BifuGlyphs.play,
                        size: 26,
                        color: Color(0xFFFFFFFF),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: const ShapeDecoration(
                        color: Color(0x73000000),
                        shape: AppShape.full,
                      ),
                      child: const Text(
                        '知乎视频',
                        style: TextStyle(
                          color: Color(0xFFFFFFFF),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          block.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyle.subheadline.of(
                            context,
                            emphasized: true,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '点击在 Bifu 内播放',
                          style: AppTextStyle.caption1
                              .of(context)
                              .copyWith(color: scheme.primary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GlyphIcon(BifuGlyphs.play, size: 18, color: scheme.primary),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RichInlineText extends StatefulWidget {
  const _RichInlineText({
    required this.inlines,
    required this.baseStyle,
    required this.onLinkTap,
    this.segment,
    this.onSegmentTap,
    this.preferParagraphTap = false,
  });

  final List<InlineNode> inlines;
  final TextStyle baseStyle;
  final void Function(String url) onLinkTap;
  final ZhihuSegmentInfo? segment;
  final void Function(ZhihuSegmentInfo info, ZhihuSegmentMark mark)?
  onSegmentTap;
  final bool preferParagraphTap;

  @override
  State<_RichInlineText> createState() => _RichInlineTextState();
}

class _RichInlineTextState extends State<_RichInlineText> {
  final List<TapGestureRecognizer> _recognizers = [];
  final GlobalKey _textKey = GlobalKey();
  final List<int> _renderedToPlain = [];
  final List<({int start, int end, String href})> _linkRanges = [];

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
    final scheme = context.colorScheme;

    final spans = <InlineSpan>[];
    var plainOffset = 0;
    _renderedToPlain.clear();
    _linkRanges.clear();
    final paragraphTap = widget.preferParagraphTap;
    for (final node in widget.inlines) {
      switch (node) {
        case TextInline():
          final text = node.sup ? '[${node.text}]' : node.text;
          for (var i = 0; i < text.length; i++) {
            _renderedToPlain.add(plainOffset + i);
          }
          _appendStyledText(
            spans,
            text,
            widget.baseStyle.copyWith(
              fontWeight: node.bold
                  ? FontWeightScope.resolve(context, FontWeight.w700)
                  : null,
              fontStyle: node.italic ? FontStyle.italic : null,
              fontFamily: node.code ? 'monospace' : null,
              fontSize: node.sup
                  ? (widget.baseStyle.fontSize ?? 16) * 0.78
                  : null,
              decoration: node.strike ? TextDecoration.lineThrough : null,
              backgroundColor: node.code
                  ? scheme.surfaceContainerHighest
                  : node.highlight
                  ? scheme.primary.withValues(alpha: 0.16)
                  : null,
            ),
            plainOffset,
            scheme,
          );
          plainOffset += text.length;
        case LinkInline():
          for (var i = 0; i < node.text.length; i++) {
            _renderedToPlain.add(plainOffset + i);
          }
          _linkRanges.add((
            start: plainOffset,
            end: plainOffset + node.text.length,
            href: node.href,
          ));
          TapGestureRecognizer? rec;
          if (!paragraphTap) {
            rec = TapGestureRecognizer()..onTap = () => widget.onLinkTap(node.href);
            _recognizers.add(rec);
          }
          spans.add(
            TextSpan(
              text: node.text,
              recognizer: rec,
              style: widget.baseStyle.copyWith(
                color: scheme.primary,
                fontWeight: node.bold
                    ? FontWeightScope.resolve(context, FontWeight.w600)
                    : null,
                fontStyle: node.italic ? FontStyle.italic : null,
                decoration: TextDecoration.underline,
                decorationColor: scheme.primary.withValues(alpha: 0.45),
              ),
            ),
          );
          plainOffset += node.text.length;
        case MathInline(:final tex):
          final readable = latexToReadableText(tex);
          // WidgetSpan 在 RenderParagraph 里占一个占位字符。
          _renderedToPlain.add(plainOffset);
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  readable,
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontStyle: FontStyle.italic,
                    fontSize: (widget.baseStyle.fontSize ?? 16) * 0.94,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ),
          );
          plainOffset += readable.length;
      }
    }

    final rich = Text.rich(TextSpan(children: spans), key: _textKey);
    if (!paragraphTap) return rich;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: _handleParagraphTap,
      child: rich,
    );
  }

  /// 段落级点击分派：先看是否落在划线上，再看是否落在链接上。
  void _handleParagraphTap(TapUpDetails details) {
    if (_renderedToPlain.isEmpty) return;
    final ctx = _textKey.currentContext;
    if (ctx == null) return;
    final render = _findParagraph(ctx as Element);
    if (render == null) return;
    final position = render.getPositionForOffset(details.localPosition);
    final index = position.offset.clamp(0, _renderedToPlain.length - 1);
    final plain = _renderedToPlain[index];
    final info = widget.segment;
    if (info != null) {
      for (final mark in info.marks) {
        if (plain >= mark.startIndex && plain < mark.endIndex) {
          widget.onSegmentTap?.call(info, mark);
          return;
        }
      }
    }
    for (final link in _linkRanges) {
      if (plain >= link.start && plain < link.end) {
        widget.onLinkTap(link.href);
        return;
      }
    }
  }

  /// Text 在 SelectionArea 下会在外层再包一层 MouseRegion 等渲染对象，
  /// `findRenderObject()` 拿到的未必是 RenderParagraph；沿 element 树找到真正的段落。
  RenderParagraph? _findParagraph(Element element) {
    final renderObject = element.renderObject;
    if (renderObject is RenderParagraph) return renderObject;
    RenderParagraph? found;
    element.visitChildElements((child) {
      found ??= _findParagraph(child);
    });
    return found;
  }

  /// 按划线区间切分一段文本：有划线的子串加高亮底色与虚线，并可点击打开划线评论。
  void _appendStyledText(
    List<InlineSpan> spans,
    String text,
    TextStyle style,
    int offset,
    ColorScheme scheme,
  ) {
    final marks = widget.segment?.marks ?? const <ZhihuSegmentMark>[];
    if (marks.isEmpty || text.isEmpty) {
      spans.add(TextSpan(text: text, style: style));
      return;
    }
    final localBounds = <int>{0, text.length};
    for (final mark in marks) {
      final start = (mark.startIndex - offset).clamp(0, text.length);
      final end = (mark.endIndex - offset).clamp(0, text.length);
      if (end > start) {
        localBounds
          ..add(start)
          ..add(end);
      }
    }
    final points = localBounds.toList()..sort();
    for (var i = 0; i < points.length - 1; i++) {
      final a = points[i];
      final b = points[i + 1];
      if (b <= a) continue;
      ZhihuSegmentMark? active;
      for (final mark in marks) {
        if (mark.startIndex <= offset + a && mark.endIndex >= offset + b) {
          active = mark;
          break;
        }
      }
      final part = text.substring(a, b);
      final mark = active;
      if (mark == null) {
        spans.add(TextSpan(text: part, style: style));
        continue;
      }
      TapGestureRecognizer? rec;
      final info = widget.segment;
      if (widget.onSegmentTap != null &&
          info != null &&
          !widget.preferParagraphTap) {
        rec = TapGestureRecognizer()
          ..onTap = () => widget.onSegmentTap!(info, mark);
        _recognizers.add(rec);
      }
      spans.add(
        TextSpan(
          text: part,
          recognizer: rec,
          style: style.copyWith(
            // 划线样式：只画线不加底色，避免与正文选中底色 / 图片阅读混淆。
            decoration: TextDecoration.underline,
            decorationColor: scheme.primary.withValues(alpha: 0.6),
            decorationStyle: TextDecorationStyle.dotted,
            decorationThickness: 1.4,
          ),
        ),
      );
    }
  }
}
