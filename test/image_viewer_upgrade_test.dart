import 'package:bifu/data/image_disk_cache.dart';
import 'package:bifu/ui/localizations.dart';
import 'package:bifu/ui/pages/image_viewer_page.dart';
import 'package:bifu/ui/theme.dart';
import 'package:bifu/ui/widgets/image_origin.dart';
import 'package:bifu/ui/widgets/press_scale.dart';
import 'package:bifu/ui/widgets/tiled_long_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';

final Uint8List _oneByOnePng = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x60, 0xB8, 0xE7, 0xFF,
  0x1F, 0x00, 0x04, 0x7F, 0x01, 0xD2, 0x8F, 0x16,
  0x2E, 0xE1, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45,
  0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const tilerChannel = MethodChannel('bifu/image_tiler');

  tearDown(() {
    ImageDiskCache.resetForTest();
    ImageOriginRegistry.debugReset();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(tilerChannel, null);
  });

  group('LongImageFit 几何', () {
    test('高宽比 >= 2 才判定为长图', () {
      expect(LongImageFit.isLong(1 / 2.0), isTrue);
      expect(LongImageFit.isLong(1 / 4.0), isTrue);
      expect(LongImageFit.isLong(3 / 4), isFalse);
      expect(LongImageFit.isLong(9 / 16), isFalse);
      expect(LongImageFit.isLong(0), isFalse);
    });

    test('长图按宽度铺满且顶部对齐，边界夹取不露空白', () {
      const vp = Size(400, 800);
      const aspect = 1 / 4; // contain 为 200x800
      final scale = LongImageFit.readableScale(aspect, vp);
      expect(scale, closeTo(2.0, 1e-6));
      final matrix = LongImageFit.topAligned(
        aspect: aspect,
        viewport: vp,
        scale: scale,
      );
      expect(matrix.getTranslation().y, closeTo(0.0, 1e-6));
      expect(
        LongImageFit.clampAxis(
          value: 200,
          viewport: 800,
          content: 800,
          scale: 2.0,
        ),
        closeTo(0.0, 1e-6),
      );
      expect(
        LongImageFit.clampAxis(
          value: -1000,
          viewport: 800,
          content: 800,
          scale: 2.0,
        ),
        closeTo(-800.0, 1e-6),
      );
    });
  });

  group('TiledLongImageView', () {
    test('visibleTilesForTransform 在未缩放时覆盖全部切片，铺宽顶部时只选顶部与缓冲', () {
      final tiles = computeImageTiles(width: 800, height: 6000, tileHeight: 1024);
      expect(
        visibleTilesForTransform(
          tiles: tiles,
          imageWidth: 800,
          imageHeight: 6000,
          viewportSize: const Size(400, 900),
          transform: Matrix4.identity(),
        ).length,
        tiles.length,
      );

      final longTiles = computeImageTiles(
        width: 1000,
        height: 8000,
        tileHeight: 1024,
      );
      final topSet = visibleTilesForTransform(
        tiles: longTiles,
        imageWidth: 1000,
        imageHeight: 8000,
        viewportSize: const Size(400, 800),
        transform: Matrix4.identity()..scaleByDouble(4.0, 4.0, 1.0, 1.0),
      );
      expect(topSet, containsAll([0, 1, 2]));
      expect(topSet, isNot(contains(7)));
    });

    testWidgets('通过 bifu/image_tiler 加载切片并始终保留 fallback', (tester) async {
      final calls = <int>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(tilerChannel, (call) async {
            if (call.method == 'decodeRegion') {
              final args = call.arguments as Map<dynamic, dynamic>;
              calls.add((args['top'] as num).toInt());
              return _oneByOnePng;
            }
            return null;
          });

      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 200,
            height: 800,
            child: TiledLongImageView(
              filePath: 'fake.jpg',
              width: 1000,
              height: 4500,
              viewportSize: Size(400, 800),
              maxConcurrentLoads: 5,
              fallback: ColoredBox(
                key: ValueKey('fallback'),
                color: Color(0xFF123456),
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump();

      expect(calls.toSet(), {0, 1024, 2048, 3072, 4096});
      expect(find.byKey(const ValueKey('fallback')), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsNothing);
    });
  });

  group('ImageOriginRegistry & ImageViewerPage', () {
    testWidgets('锚点注册 / 测量 / 隐藏 / 释放与 PressClaim 协同', (tester) async {
      const url = 'https://pic1.zhimg.com/v2-anchor.png';
      final tag = bifuImageHeroTag(url);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: PressScale(
                child: ImageOriginAnchor(
                  tag: tag,
                  cornerRadius: 12,
                  child: const ImagePressFeedback(
                    cornerRadius: 12,
                    child: ColoredBox(
                      color: Color(0xFF000000),
                      child: SizedBox(width: 120, height: 90),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      expect(ImageOriginRegistry.debugHasTag(tag), isTrue);
      final snap = ImageOriginRegistry.measure(tag);
      expect(snap, isNotNull);
      expect(snap!.cornerRadius, 12);
      expect(snap.rect.size, const Size(120, 90));

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(ImagePressFeedback)),
        pointer: 42,
      );
      expect(ImagePressClaim.isClaimed(42), isTrue);
      await gesture.up();
      expect(ImagePressClaim.isClaimed(42), isFalse);

      final token = ImageOriginRegistry.setHidden(tag);
      expect(ImageOriginRegistry.debugIsHidden(tag), isTrue);
      ImageOriginRegistry.clearHiddenIfMatches(token);
      expect(ImageOriginRegistry.debugIsHidden(tag), isFalse);
    });

    testWidgets('多图查看器展示胶囊页码与保存全部，更多菜单保留 Obsidian 入口', (tester) async {
      const urls = [
        'https://pic1.zhimg.com/v2-1.png',
        'https://pic1.zhimg.com/v2-2.png',
      ];
      for (final u in urls) {
        ImageDiskCache.seed(u, _oneByOnePng);
      }

      await tester.pumpWidget(
        PrismApp(
          theme: bifuTheme(brightness: Brightness.light, accentArgb: 0xFF0066FF),
          localizationsDelegates: BifuUiLocalizations.delegates,
          supportedLocales: const [Locale('zh', 'CN')],
          locale: const Locale('zh', 'CN'),
          builder: (context, inner) => ViewScope(
            size: MediaQuery.sizeOf(context),
            isMobile: true,
            child: inner ?? const SizedBox.shrink(),
          ),
          home: Builder(
            builder: (context) => GestureDetector(
              onTap: () => Navigator.of(context).push(
                ImageViewerRoute(urls: urls, initialIndex: 0),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.text('保存全部 (2)'), findsOneWidget);

      // 打开更多菜单，确认 Bifu 已有功能（含 Obsidian）均保留。
      await tester.tap(find.byTooltip('更多选项'));
      await tester.pumpAndSettle();

      expect(find.text('保存无水印原图到相册'), findsOneWidget);
      expect(find.text('保存全部（2 张）'), findsOneWidget);
      expect(find.text('系统分享图片'), findsOneWidget);
      expect(find.text('分享到 Obsidian（当前图片）'), findsOneWidget);
      expect(find.text('分享到 Obsidian（全部 2 张）'), findsOneWidget);
      expect(find.text('复制图片链接'), findsOneWidget);

      // 关闭弹窗并退出看图页，确保无异常残留。
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('关闭'));
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
