import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:provider/provider.dart';

import '../../data/settings.dart';
import '../widgets/common.dart';

/// 互动与习惯：正文双击操作、评论默认排序、无痕阅读与剪贴板链接检测。
class SettingsInteractionPage extends StatelessWidget {
  const SettingsInteractionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<BifuSettings>();
    return BifuPage(
      title: '互动与习惯',
      body: ListView(
        padding: EdgeInsets.only(
          top: pageTopInset(context) + 4,
          bottom: MediaQuery.paddingOf(context).bottom + 24,
        ),
        children: [
          const BifuSectionTitle('阅读与评论'),
          BifuSettingsGroup(
            children: [
              BifuListRow(
                leading: const GlyphIcon(SettingsGlyphs.interaction, size: 20),
                title: const Text('正文双击操作'),
                trailing: Text(_doubleTapLabel(settings.doubleTapAction)),
                onPressed: () async {
                  final picked = await showBifuChoices<DoubleTapAction>(
                    context,
                    title: '正文双击操作',
                    choices: [
                      BifuChoice(
                        value: DoubleTapAction.none,
                        label: '无操作',
                        selected:
                            settings.doubleTapAction == DoubleTapAction.none,
                      ),
                      BifuChoice(
                        value: DoubleTapAction.voteUp,
                        label: '赞同当前内容',
                        selected:
                            settings.doubleTapAction == DoubleTapAction.voteUp,
                      ),
                      BifuChoice(
                        value: DoubleTapAction.openComments,
                        label: '打开评论区',
                        selected:
                            settings.doubleTapAction ==
                            DoubleTapAction.openComments,
                      ),
                    ],
                  );
                  if (picked != null) await settings.setDoubleTapAction(picked);
                },
              ),
              BifuListRow(
                leading: const GlyphIcon(SettingsGlyphs.commentStyle, size: 20),
                title: const Text('评论默认排序'),
                subtitle: Text(
                  settings.commentSortDefault == 'ts' ? '最新时间' : '默认热度',
                ),
                trailing: const GlyphIcon(Glyphs.chevronForward, size: 16),
                onPressed: () async {
                  final picked = await showBifuChoices<String>(
                    context,
                    title: '评论默认排序',
                    choices: [
                      BifuChoice(
                        value: 'score',
                        label: '默认热度',
                        selected: settings.commentSortDefault != 'ts',
                      ),
                      BifuChoice(
                        value: 'ts',
                        label: '最新时间',
                        selected: settings.commentSortDefault == 'ts',
                      ),
                    ],
                  );
                  if (picked != null) {
                    await settings.setCommentSortDefault(picked);
                  }
                },
              ),
            ],
          ),
          const BifuSectionTitle('隐私与快捷操作'),
          BifuSettingsGroup(
            children: [
              ListRow(
                leading: const GlyphIcon(SettingsGlyphs.incognito, size: 20),
                title: const Text('无痕阅读'),
                subtitle: const Text('开启后浏览内容不写入本地与云端历史记录'),
                trailing: Switch(
                  value: settings.incognitoReading,
                  onChanged: (v) => settings.setIncognitoReading(v),
                ),
              ),
              ListRow(
                leading: const GlyphIcon(SettingsGlyphs.network, size: 20),
                title: const Text('剪贴板知乎链接检测'),
                subtitle: const Text('返回前台时检测剪贴板中的知乎链接并询问是否打开（默认关闭）'),
                trailing: Switch(
                  value: settings.clipboardLinkDetect,
                  onChanged: (v) => settings.setClipboardLinkDetect(v),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _doubleTapLabel(DoubleTapAction action) => switch (action) {
  DoubleTapAction.none => '无操作',
  DoubleTapAction.voteUp => '赞同当前内容',
  DoubleTapAction.openComments => '打开评论区',
};
