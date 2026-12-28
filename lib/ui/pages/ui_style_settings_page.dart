import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:provider/provider.dart';

import '../../data/settings.dart';
import '../../platform_support.dart';
import '../routes.dart';
import '../widgets/common.dart';
import 'onboarding_page.dart';

/// 主题与外观：双风格预览与切换、深浅色 / 强调色 / 配色 / 纯黑 / 对比度、
/// Prism 液态玻璃档位与顶栏玻璃开关、圆角与动效、M3 毛玻璃透明。
class UiStyleSettingsPage extends StatefulWidget {
  const UiStyleSettingsPage({super.key});

  @override
  State<UiStyleSettingsPage> createState() => _UiStyleSettingsPageState();
}

class _UiStyleSettingsPageState extends State<UiStyleSettingsPage> {
  bool _previewChip = true;
  bool _previewSwitch = true;

  String _colorStyleLabel(ColorStyle style) => switch (style) {
    ColorStyle.vivid => '鲜明 (Vivid)',
    ColorStyle.tinted => '微染 (Tinted)',
    ColorStyle.soft => '柔和 (Soft)',
    ColorStyle.monochrome => '单色 (Monochrome)',
    ColorStyle.expressive => '表现力 (Expressive)',
    ColorStyle.fidelity => '品牌保真 (Fidelity)',
  };

  String _colorStyleSubtitle(ColorStyle style) => switch (style) {
    ColorStyle.vivid => '高饱和强调色，界面底色保持中性',
    ColorStyle.tinted => '增强中性面主题色微染，氛围沉浸',
    ColorStyle.soft => '克制柔和色调，护眼耐看',
    ColorStyle.monochrome => '纯黑白灰极简单色',
    ColorStyle.expressive => 'M3 Expressive 默认：大胆互补色相搭配，层次更具张力',
    ColorStyle.fidelity => '忠实还原种子原色（知乎蓝等品牌色）',
  };

  String _liquidGlassLabel(LiquidGlassLevel level) => switch (level) {
    LiquidGlassLevel.off => '关闭',
    LiquidGlassLevel.standard => '标准',
    LiquidGlassLevel.ultra => '超高',
  };

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<BifuSettings>();
    final scheme = context.colorScheme;
    final isM3 = settings.isM3;
    final darkLabel = switch (settings.darkMode) {
      1 => '浅色',
      2 => '深色',
      _ => '跟随系统',
    };
    String accentPresetLabel(AccentPreset preset) =>
        preset.argb == 0 && bifuIsIOS ? '默认强调色（知乎蓝）' : preset.label;
    final accentLabel = accentPresetLabel(
      accentPresets.firstWhere(
        (e) => e.argb == settings.accentColor,
        orElse: () => const AccentPreset('自定义', 0),
      ),
    );
    final availableStyles = isM3
        ? ColorStyle.values
        : const [
            ColorStyle.vivid,
            ColorStyle.tinted,
            ColorStyle.soft,
            ColorStyle.monochrome,
          ];

    return BifuPage(
      title: '主题与外观',
      leading: const BifuBackButton(),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          0,
          pageTopInset(context),
          0,
          MediaQuery.paddingOf(context).bottom + 32,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: _LivePreviewSandbox(
              previewChip: _previewChip,
              previewSwitch: _previewSwitch,
              onChipChanged: (v) => setState(() => _previewChip = v),
              onSwitchChanged: (v) => setState(() => _previewSwitch = v),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: BifuCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _StyleOptionTile(
                          selected: !isM3,
                          title: 'Prism 液态玻璃',
                          subtitle: '默认 · 磨砂折射',
                          icon: Glyphs.palette,
                          onTap: () => settings.applyUiStyle(UiStyle.prism),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StyleOptionTile(
                          selected: isM3,
                          title: 'M3 Expressive',
                          subtitle: '2.0 · 色调毛玻璃',
                          icon: Glyphs.sparkles,
                          onTap: () => settings.applyUiStyle(UiStyle.material3),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '配色方案按风格各自独立存档，来回切换互不串味，全部液态玻璃参数无损保留。',
                    style: AppTextStyle.caption1
                        .of(context)
                        .copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
          BifuSectionTitle(isM3 ? 'M3 配色与视觉' : 'Prism 配色与材质'),
          BifuSettingsGroup(
            children: [
              BifuListRow(
                leading: const GlyphIcon(SettingsGlyphs.darkMode, size: 20),
                title: const Text('深色模式'),
                trailing: Text(darkLabel),
                onPressed: () async {
                  final picked = await showBifuChoices<int>(
                    context,
                    title: '深色模式',
                    choices: [
                      BifuChoice(
                        value: 0,
                        label: '跟随系统',
                        selected: settings.darkMode == 0,
                      ),
                      BifuChoice(
                        value: 1,
                        label: '浅色',
                        selected: settings.darkMode == 1,
                      ),
                      BifuChoice(
                        value: 2,
                        label: '深色',
                        selected: settings.darkMode == 2,
                      ),
                    ],
                  );
                  if (picked != null) await settings.setDarkMode(picked);
                },
              ),
              BifuListRow(
                leading: const GlyphIcon(SettingsGlyphs.colorSwatch, size: 20),
                title: const Text('主题强调色'),
                trailing: Text(accentLabel),
                onPressed: () async {
                  final picked = await showBifuChoices<int>(
                    context,
                    title: '主题强调色',
                    choices: [
                      for (final p in accentPresets)
                        BifuChoice(
                          value: p.argb,
                          label: accentPresetLabel(p),
                          selected: settings.accentColor == p.argb,
                        ),
                    ],
                  );
                  if (picked != null) await settings.setAccentColor(picked);
                },
              ),
              BifuListRow(
                leading: const GlyphIcon(SettingsGlyphs.colorSwatch, size: 20),
                title: const Text('自定义调色盘'),
                subtitle: Text(
                  settings.accentPalette.isEmpty
                      ? '自己调任意强调色，收藏成常用色板'
                      : '已收藏 ${settings.accentPalette.length} 色 · 点按即可换回',
                ),
                trailing: const GlyphIcon(Glyphs.chevronForward, size: 16),
                onPressed: () => openSettingsPalette(context),
              ),
              BifuListRow(
                leading: const GlyphIcon(SettingsGlyphs.colorSwatch, size: 20),
                title: Text(isM3 ? '配色风格（M3 独立存档）' : '配色风格（Prism 独立存档）'),
                subtitle: Text(_colorStyleLabel(settings.activeColorStyle)),
                trailing: const GlyphIcon(Glyphs.chevronForward, size: 16),
                onPressed: () async {
                  final picked = await showBifuChoices<ColorStyle>(
                    context,
                    title: '配色风格',
                    choices: [
                      for (final style in availableStyles)
                        BifuChoice(
                          value: style,
                          label: _colorStyleLabel(style),
                          subtitle: _colorStyleSubtitle(style),
                          selected: style == settings.activeColorStyle,
                        ),
                    ],
                  );
                  if (picked != null) settings.applyActiveColorStyle(picked);
                },
              ),
              ListRow(
                leading: const GlyphIcon(SettingsGlyphs.darkMode, size: 20),
                title: const Text('AMOLED 纯黑深色'),
                subtitle: const Text('深色模式下启用纯黑背景与分层容器（双风格共享）'),
                trailing: Switch(
                  value: settings.pureBlack,
                  onChanged: settings.applyPureBlack,
                ),
              ),
              BifuListRow(
                leading: const GlyphIcon(SettingsGlyphs.contrast, size: 20),
                title: const Text('对比度档位'),
                subtitle: Text('当前：${settings.contrastLevel.label}（双风格共享）'),
                trailing: const GlyphIcon(Glyphs.chevronForward, size: 16),
                onPressed: () async {
                  final picked = await showBifuChoices<M3ContrastLevel>(
                    context,
                    title: '选择对比度档位',
                    choices: [
                      for (final level in M3ContrastLevel.values)
                        BifuChoice(
                          value: level,
                          label: level.label,
                          subtitle: switch (level) {
                            M3ContrastLevel.standard => '默认均衡对比度',
                            M3ContrastLevel.medium => '适度提高前景与背景层次差异',
                            M3ContrastLevel.high => '最大化可读性与无障碍对比度',
                          },
                          selected: settings.contrastLevel == level,
                        ),
                    ],
                  );
                  if (picked != null) settings.applyContrastLevel(picked);
                },
              ),
              if (!isM3) ...[
                BifuListRow(
                  leading: const GlyphIcon(SettingsGlyphs.glass, size: 20),
                  title: const Text('液态玻璃档位'),
                  subtitle: Text(
                    '当前：${_liquidGlassLabel(settings.liquidGlass)}（顶栏与底栏共用）',
                  ),
                  trailing: const GlyphIcon(Glyphs.chevronForward, size: 16),
                  onPressed: () async {
                    final picked = await showBifuChoices<LiquidGlassLevel>(
                      context,
                      title: '液态玻璃档位',
                      choices: [
                        for (final level in LiquidGlassLevel.values)
                          BifuChoice(
                            value: level,
                            label: switch (level) {
                              LiquidGlassLevel.off => '关闭',
                              LiquidGlassLevel.standard => '标准（推荐）',
                              LiquidGlassLevel.ultra => '超高',
                            },
                            subtitle: switch (level) {
                              LiquidGlassLevel.off => '最低开销，适合低端设备',
                              LiquidGlassLevel.standard => '兼顾液态玻璃质感与流畅帧率',
                              LiquidGlassLevel.ultra => '完整实时折射与层次模糊细节',
                            },
                            selected: level == settings.liquidGlass,
                          ),
                      ],
                    );
                    if (picked != null) settings.applyLiquidGlass(picked);
                  },
                ),
                ListRow(
                  leading: const GlyphIcon(SettingsGlyphs.glass, size: 20),
                  title: const Text('顶栏毛玻璃模糊'),
                  subtitle: const Text('顶栏与玻璃面的实时模糊'),
                  trailing: Switch(
                    value: settings.blurEffects,
                    onChanged: settings.setBlurEffects,
                  ),
                ),
                ListRow(
                  leading: const GlyphIcon(SettingsGlyphs.glass, size: 20),
                  title: const Text('顶栏玻璃描边'),
                  subtitle: const Text('暗色模式下顶栏下沿的一圈亮边；关掉更干净，底栏胶囊不受影响'),
                  trailing: Switch(
                    value: settings.topBarGlassEdge,
                    onChanged: settings.applyTopBarGlassEdge,
                  ),
                ),
              ],
            ],
          ),
          const BifuSectionTitle('界面形状与动效'),
          BifuSettingsGroup(
            children: [
              ListRow(
                leading: const GlyphIcon(SettingsGlyphs.corners, size: 20),
                title: const Text('界面圆角'),
                subtitle: Text(
                  settings.cornerScale <= 0.005
                      ? '直角'
                      : '${(settings.cornerScale * 100).round()}%',
                ),
                trailing: SizedBox(
                  width: 150,
                  child: Slider(
                    value: settings.cornerScale,
                    min: AppCorners.minScale,
                    max: AppCorners.maxScale,
                    divisions: 30,
                    label: '${(settings.cornerScale * 100).round()}%',
                    onChanged: settings.applyCornerScale,
                  ),
                ),
              ),
              ListRow(
                leading: const GlyphIcon(SettingsGlyphs.motion, size: 20),
                title: const Text('减少界面动效'),
                subtitle: const Text(
                  '页面转场、底栏弹簧、刷新、横幅与液态玻璃过渡改为即时切换；'
                  '系统「移除动画」开启时同样生效',
                ),
                trailing: Switch(
                  value: settings.reduceMotion,
                  onChanged: settings.applyReduceMotion,
                ),
              ),
            ],
          ),
          if (isM3) ...[
            const BifuSectionTitle('M3 毛玻璃透明'),
            BifuSettingsGroup(children: [_M3GlassControls(settings: settings)]),
          ],
        ],
      ),
    );
  }
}

class _LivePreviewSandbox extends StatelessWidget {
  const _LivePreviewSandbox({
    required this.previewChip,
    required this.previewSwitch,
    required this.onChipChanged,
    required this.onSwitchChanged,
  });

  final bool previewChip;
  final bool previewSwitch;
  final ValueChanged<bool> onChipChanged;
  final ValueChanged<bool> onSwitchChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final isM3 = context.isM3;
    final settings = context.watch<BifuSettings>();
    if (isM3) {
      final barRadius = settings.m3DockLayout == M3DockLayout.floating
          ? BorderRadius.circular(M3Corner.full)
          : BorderRadius.zero;
      return ClipRRect(
        borderRadius: BorderRadius.circular(context.corner(M3Corner.xl)),
        child: Stack(
          children: [
            const Positioned.fill(child: M3GlassPreviewBackdrop()),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                M3GlassSurface(
                  tier: M3GlassTier.chrome,
                  baseAlpha: 0.74,
                  baseSigma: 16.0,
                  borderEdges: M3GlassBorderEdges.bottom,
                  grouped: false,
                  enableSheen: false,
                  animate: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Material 3 Expressive 实时预览',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyle.footnote
                                .of(context, emphasized: true)
                                .copyWith(color: scheme.onSurface),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          settings.m3GlassMode == M3GlassMode.off
                              ? '纯色实底'
                              : '${(settings.m3GlassOpacity * 100).round()}% · 模糊 ${(settings.m3GlassBlur * 100).round()}%',
                          style: AppTextStyle.caption1
                              .of(context, emphasized: true)
                              .copyWith(color: scheme.primary),
                        ),
                        const SizedBox(width: 8),
                        Switch(
                          value: previewSwitch,
                          onChanged: onSwitchChanged,
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const BifuSampleFeedCard(),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          FilterChip(
                            label: '实时筛选',
                            selected: previewChip,
                            onSelected: onChipChanged,
                          ),
                          FilledButton(
                            onPressed: () {},
                            child: const Text('主按钮'),
                          ),
                          FilledTonalButton(
                            onPressed: () {},
                            child: const Text('次按钮'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: settings.m3DockLayout == M3DockLayout.floating
                      ? const EdgeInsets.fromLTRB(16, 0, 16, 12)
                      : EdgeInsets.zero,
                  child: M3GlassSurface(
                    tier: M3GlassTier.chrome,
                    baseAlpha: settings.m3DockLayout == M3DockLayout.floating
                        ? 0.72
                        : 0.76,
                    baseSigma: settings.m3DockLayout == M3DockLayout.floating
                        ? 20.0
                        : 18.0,
                    borderRadius: barRadius,
                    borderEdges: settings.m3DockLayout == M3DockLayout.floating
                        ? M3GlassBorderEdges.all
                        : M3GlassBorderEdges.top,
                    grouped: false,
                    enableSheen: settings.m3DockLayout == M3DockLayout.floating,
                    animate: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          for (final (i, label) in const [
                            '首页',
                            '关注',
                            '发现',
                            '我的',
                          ].indexed)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: ShapeDecoration(
                                color: i == 0
                                    ? scheme.secondaryContainer.withValues(
                                        alpha: 0.90,
                                      )
                                    : const Color(0x00000000),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    M3Corner.full,
                                  ),
                                ),
                              ),
                              child: Text(
                                label,
                                style: AppTextStyle.caption2
                                    .of(context, emphasized: i == 0)
                                    .copyWith(
                                      color: i == 0
                                          ? scheme.onSecondaryContainer
                                          : scheme.onSurfaceVariant,
                                    ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: SurfaceLevel.page.colorOf(scheme),
        shape: styleShape(
          context,
          AppCorner.xl,
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.35),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Prism 液态玻璃 实时预览',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.footnote
                        .of(context, emphasized: true)
                        .copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
                const SizedBox(width: 8),
                Switch(value: previewSwitch, onChanged: onSwitchChanged),
              ],
            ),
            const SizedBox(height: 8),
            const BifuSampleFeedCard(),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilterChip(
                  label: '实时筛选',
                  selected: previewChip,
                  onSelected: onChipChanged,
                ),
                FilledButton(onPressed: () {}, child: const Text('主按钮')),
                FilledTonalButton(onPressed: () {}, child: const Text('次按钮')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _M3GlassControls extends StatelessWidget {
  const _M3GlassControls({required this.settings});

  final BifuSettings settings;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final caption = AppTextStyle.caption1
        .of(context)
        .copyWith(color: scheme.onSurfaceVariant);
    final config = settings.m3GlassConfig;
    final opacityPct = (settings.m3GlassOpacity * 100).round();
    final blurPct = (settings.m3GlassBlur * 100).round();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedControl<M3GlassMode>(
            value: settings.m3GlassMode,
            onChanged: settings.applyM3GlassMode,
            segments: const [
              (M3GlassMode.off, '关闭'),
              (M3GlassMode.subtle, '轻雾通透'),
              (M3GlassMode.full, '沉浸毛玻璃'),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('一键预设', style: caption),
              for (final preset in M3GlassPreset.values)
                FilterChip(
                  label: preset.label,
                  selected: preset.matches(config),
                  onSelected: (_) => settings.applyM3GlassPreset(preset),
                ),
            ],
          ),
          if (settings.m3GlassMode != M3GlassMode.off) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  '表面不透明度',
                  style: AppTextStyle.subheadline
                      .of(context)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                Text(
                  '$opacityPct%',
                  style: AppTextStyle.subheadline
                      .of(context)
                      .copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
            Slider(
              value: settings.m3GlassOpacity,
              min: M3GlassConfig.minOpacity,
              max: M3GlassConfig.maxOpacity,
              divisions: 55,
              label: '$opacityPct%',
              onChanged: settings.applyM3GlassOpacity,
            ),
            if (settings.m3GlassOpacity < 0.62)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '极低透明度在复杂背景图下可能降低文字清晰度',
                  style: caption.copyWith(color: scheme.error),
                ),
              ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  '磨砂模糊度',
                  style: AppTextStyle.subheadline
                      .of(context)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                Text(
                  '$blurPct%',
                  style: AppTextStyle.subheadline
                      .of(context)
                      .copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
            Slider(
              value: settings.m3GlassBlur,
              min: M3GlassConfig.minBlurScale,
              max: M3GlassConfig.maxBlurScale,
              divisions: 15,
              label: '$blurPct%',
              onChanged: settings.applyM3GlassBlur,
            ),
            Text('仅作用于顶栏、底栏、弹窗与弹层；滚动列表卡片永不挂独立模糊。', style: caption),
          ],
        ],
      ),
    );
  }
}

class _StyleOptionTile extends StatelessWidget {
  const _StyleOptionTile({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final bool selected;
  final String title;
  final String subtitle;
  final Glyph icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final bg = selected ? scheme.primaryContainer : scheme.surfaceContainerHigh;
    final fg = selected ? scheme.onPrimaryContainer : scheme.onSurface;
    final subFg = selected
        ? scheme.onPrimaryContainer.withValues(alpha: 0.8)
        : scheme.onSurfaceVariant;
    final shape = styleShape(
      context,
      context.isM3 ? M3Corner.md : AppCorner.md,
      side: selected
          ? BorderSide(color: scheme.primary, width: 1.5)
          : BorderSide.none,
    );
    return PressSurface(
      onPressed: onTap,
      shape: shape,
      fill: bg,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GlyphIcon(icon, size: 17, color: selected ? scheme.primary : fg),
              const Spacer(),
              if (selected)
                GlyphIcon(Glyphs.check, size: 16, color: scheme.primary),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.footnote
                .of(context, emphasized: true)
                .copyWith(color: fg),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.caption2.of(context).copyWith(color: subFg),
          ),
        ],
      ),
    );
  }
}
