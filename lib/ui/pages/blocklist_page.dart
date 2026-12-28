import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:provider/provider.dart';

import '../../data/filter_engine.dart';
import '../../data/local_db.dart';
import '../../data/models.dart';
import '../../data/settings.dart';
import '../routes.dart';
import '../widgets/common.dart';

/// 屏蔽与净化页：顶部净化过滤，下方关键词 / 正则、屏蔽用户、屏蔽记录三栏。
class BlocklistPage extends StatefulWidget {
  const BlocklistPage({super.key});

  @override
  State<BlocklistPage> createState() => _BlocklistPageState();
}

class _BlocklistPageState extends State<BlocklistPage> {
  int _tab = 0; // 0 关键词 / 1 用户 / 2 记录
  List<BlockedFeedLog> _logs = [];

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    final logs = await context.read<LocalDb>().getBlockedFeedLogs();
    if (mounted) setState(() => _logs = logs);
  }

  Future<void> _addKeyword({required bool isRegex}) async {
    final raw = await showBifuInputDialog(
      context,
      title: isRegex ? '添加正则表达式屏蔽词' : '添加屏蔽关键词',
      hint: isRegex ? r'例如：^.*推广.*$' : '输入要屏蔽的词语',
    );
    if (raw == null || raw.isEmpty || !mounted) return;
    try {
      await context.read<FilterEngine>().addKeyword(raw, isRegex: isRegex);
      if (mounted) showBifuToast(context, '已添加屏蔽规则');
    } on Object catch (e) {
      if (mounted) showBifuToast(context, '规则无效：$e', level: BannerLevel.error);
    }
  }

  Future<void> _exportRules() async {
    final json = context.read<FilterEngine>().exportRulesJson();
    await Clipboard.setData(ClipboardData(text: json));
    if (mounted) showBifuToast(context, '屏蔽规则 JSON 已复制到剪贴板');
  }

  Future<void> _importRules() async {
    final raw = await showBifuInputDialog(
      context,
      title: '导入屏蔽规则 JSON',
      hint: '粘贴导出的 JSON 内容…',
      multiline: true,
      confirmText: '导入',
    );
    if (raw == null || raw.isEmpty || !mounted) return;
    try {
      final n = await context.read<FilterEngine>().importRulesJson(raw);
      if (mounted) showBifuToast(context, '已成功导入 $n 条屏蔽规则');
    } on Object catch (e) {
      if (mounted) showBifuToast(context, '导入失败：$e', level: BannerLevel.error);
    }
  }

  Widget _buildKeywordTab(FilterEngine filter) {
    if (filter.keywords.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 42),
        child: BifuEmpty(
          title: '暂无屏蔽词',
          message: '支持普通关键词与正则表达式，可一键导入导出',
          icon: SettingsGlyphs.shield,
        ),
      );
    }
    return BifuSettingsGroup(
      children: [
        for (final k in filter.keywords)
          ListRow(
            title: Text(k.keyword),
            subtitle: Text(k.isRegex ? '正则表达式' : '关键词'),
            trailing: IconButton(
              onPressed: () => filter.removeKeyword(k.keyword),
              tooltip: '删除',
              icon: const GlyphIcon(ActionGlyphs.delete, size: 18),
            ),
          ),
      ],
    );
  }

  Widget _buildUserTab(FilterEngine filter) {
    if (filter.users.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 42),
        child: BifuEmpty(title: '暂无屏蔽用户', icon: SettingsGlyphs.account),
      );
    }
    return BifuSettingsGroup(
      children: [
        for (final u in filter.users)
          ListRow(
            title: Text(u.name),
            subtitle: Text(u.id),
            trailing: IconButton(
              onPressed: () => filter.unblockUser(u.id),
              tooltip: '解除屏蔽',
              icon: const GlyphIcon(ActionGlyphs.delete, size: 18),
            ),
          ),
      ],
    );
  }

  Widget _buildLogTab() {
    if (_logs.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 42),
        child: BifuEmpty(title: '暂无屏蔽记录', icon: SettingsGlyphs.shield),
      );
    }
    return Column(
      children: [
        for (final l in _logs)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: BifuCard(
              onPressed: l.url.isNotEmpty
                  ? () => openZhihuUrl(context, l.url)
                  : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.title.isEmpty ? '(无标题内容)' : l.title,
                    style: AppTextStyle.subheadline.of(
                      context,
                      emphasized: true,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${l.reason} · ${formatZhihuTime(l.createdAt ~/ 1000)}',
                    style: AppTextStyle.caption1
                        .of(context)
                        .copyWith(color: context.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final filter = context.watch<FilterEngine>();
    final settings = context.watch<BifuSettings>();

    return BifuPage(
      title: '屏蔽与净化',
      actions: [
        TextButton(onPressed: _exportRules, child: const Text('导出')),
        TextButton(onPressed: _importRules, child: const Text('导入')),
      ],
      body: ListView(
        padding: EdgeInsets.only(
          top: pageTopInset(context),
          bottom: MediaQuery.paddingOf(context).bottom + 32,
        ),
        children: [
          const BifuSectionTitle('净化过滤'),
          BifuSettingsGroup(
            children: [
              ListRow(
                leading: const GlyphIcon(SettingsGlyphs.shield, size: 20),
                title: const Text('屏蔽知乎盐选付费内容'),
                trailing: Switch(
                  value: settings.hidePaidContent,
                  onChanged: settings.setHidePaidContent,
                ),
              ),
              BifuListRow(
                leading: const GlyphIcon(SettingsGlyphs.contrast, size: 20),
                title: const Text('最低赞同数过滤'),
                subtitle: Text(
                  settings.minVoteupCount == 0
                      ? '不限制'
                      : '过滤赞同少于 ${settings.minVoteupCount} 的回答/文章',
                ),
                trailing: const GlyphIcon(Glyphs.chevronForward, size: 16),
                onPressed: () async {
                  final raw = await showBifuInputDialog(
                    context,
                    title: '最低赞同数阈值',
                    initial: '${settings.minVoteupCount}',
                    hint: '输入整数，0 表示不限制',
                  );
                  if (raw == null) return;
                  final v = int.tryParse(raw);
                  if (v != null) await settings.setMinVoteupCount(v);
                },
              ),
              ListRow(
                leading: const GlyphIcon(SettingsGlyphs.incognito, size: 20),
                title: const Text('反向屏蔽模式（仅看被过滤项）'),
                trailing: Switch(
                  value: settings.reverseBlock,
                  onChanged: settings.setReverseBlock,
                ),
              ),
            ],
          ),
          const BifuSectionTitle('屏蔽规则'),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: BifuSegmentedControl<int>(
              value: _tab,
              onChanged: (v) {
                setState(() => _tab = v);
                if (v == 2) _loadLogs();
              },
              segments: [
                (0, '关键词 (${filter.keywords.length})'),
                (1, '用户 (${filter.users.length})'),
                (2, '屏蔽记录 (${_logs.length})'),
              ],
            ),
          ),
          if (filter.sessionFilteredCount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: BifuCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '本次会话已过滤 ${filter.sessionFilteredCount} 条（白名单 ${filter.whitelistKeywords.length + filter.whitelistUsers.length} 项）',
                        style: AppTextStyle.footnote.of(context),
                      ),
                    ),
                    TextButton(
                      onPressed: filter.resetHitCounts,
                      child: const Text('清零统计'),
                    ),
                  ],
                ),
              ),
            ),
          if (_tab == 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () => _addKeyword(isRegex: false),
                      child: const Text('+ 普通关键词'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextButton(
                      onPressed: () => _addKeyword(isRegex: true),
                      child: const Text('+ 正则表达式'),
                    ),
                  ),
                ],
              ),
            ),
          switch (_tab) {
            0 => _buildKeywordTab(filter),
            1 => _buildUserTab(filter),
            _ => _buildLogTab(),
          },
        ],
      ),
    );
  }
}
