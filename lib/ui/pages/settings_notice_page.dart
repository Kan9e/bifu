import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:provider/provider.dart';

import '../../data/notice_center.dart';
import '../../data/notice_notifier.dart';
import '../../data/settings.dart';
import '../../platform_support.dart';
import '../routes.dart';
import '../widgets/common.dart';

/// 通知与提醒：通知中心入口、分类开关、横幅、系统通知、自动检查与测试通知。
class SettingsNoticePage extends StatelessWidget {
  const SettingsNoticePage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<BifuSettings>();
    final notices = context.watch<NoticeCenter>();
    final scheme = context.colorScheme;
    return BifuPage(
      title: '通知与提醒',
      body: ListView(
        padding: EdgeInsets.only(
          top: pageTopInset(context) + 4,
          bottom: MediaQuery.paddingOf(context).bottom + 24,
        ),
        children: [
          const BifuSectionTitle('通知入口'),
          BifuSettingsGroup(
            children: [
              BifuListRow(
                leading: const GlyphIcon(SettingsGlyphs.notification, size: 20),
                title: const Text('通知中心'),
                subtitle: Text(
                  notices.unreadCount > 0
                      ? '${notices.unreadCount} 条未读 · 评论、赞同、关注、消息与收藏合成一屏'
                      : '评论、赞同、关注、消息与收藏合成一屏',
                ),
                trailing: notices.unreadCount > 0
                    ? BifuTag(
                        label: '${notices.unreadCount}',
                        color: scheme.error,
                      )
                    : const GlyphIcon(Glyphs.chevronForward, size: 16),
                onPressed: () => openNoticeCenter(context),
              ),
            ],
          ),
          const BifuSectionTitle('提醒类型'),
          BifuSettingsGroup(
            children: [
              ListRow(
                leading: const GlyphIcon(SettingsGlyphs.commentStyle, size: 20),
                title: const Text('评论'),
                subtitle: const Text('有人评论了你的回答、文章或想法'),
                trailing: Switch(
                  value: settings.notifyComments,
                  onChanged: settings.setNotifyComments,
                ),
              ),
              ListRow(
                leading: const GlyphIcon(SettingsGlyphs.support, size: 20),
                title: const Text('赞同'),
                subtitle: const Text('有人赞同了你的内容'),
                trailing: Switch(
                  value: settings.notifyLikes,
                  onChanged: settings.setNotifyLikes,
                ),
              ),
              ListRow(
                leading: const GlyphIcon(SettingsGlyphs.account, size: 20),
                title: const Text('关注'),
                subtitle: const Text('有人关注了你'),
                trailing: Switch(
                  value: settings.notifyFollows,
                  onChanged: settings.setNotifyFollows,
                ),
              ),
              ListRow(
                leading: const GlyphIcon(SettingsGlyphs.notification, size: 20),
                title: const Text('消息'),
                subtitle: const Text('私信与知乎站内消息'),
                trailing: Switch(
                  value: settings.notifyMessages,
                  onChanged: settings.setNotifyMessages,
                ),
              ),
              ListRow(
                leading: const GlyphIcon(SettingsGlyphs.storage, size: 20),
                title: const Text('收藏'),
                subtitle: const Text('有人收藏了你的回答或文章'),
                trailing: Switch(
                  value: settings.notifyFavorites,
                  onChanged: settings.setNotifyFavorites,
                ),
              ),
            ],
          ),
          const BifuSectionTitle('提醒方式'),
          BifuSettingsGroup(
            children: [
              ListRow(
                leading: const GlyphIcon(SettingsGlyphs.notification, size: 20),
                title: const Text('前台横幅'),
                subtitle: const Text('App 在前台时在顶部弹一条提示'),
                trailing: Switch(
                  value: settings.notifyBanner,
                  onChanged: settings.setNotifyBanner,
                ),
              ),
              if (bifuSupportsSystemNotifications)
                ListRow(
                  leading: const GlyphIcon(
                    SettingsGlyphs.notification,
                    size: 20,
                  ),
                  title: const Text('系统通知'),
                  subtitle: const Text('退到后台也由系统通知栏提醒，需要在系统里允许通知'),
                  trailing: Switch(
                    value: settings.notifySystem,
                    onChanged: (value) async {
                      await settings.setNotifySystem(value);
                      if (!context.mounted) return;
                      if (!value) {
                        await noticeNotifier.cancel();
                        return;
                      }
                      final granted = await noticeNotifier.requestPermission();
                      if (!context.mounted) return;
                      showBifuToast(
                        context,
                        granted ? '已允许系统通知' : '系统未授权通知，可在系统设置里手动打开',
                        level: granted ? BannerLevel.info : BannerLevel.error,
                      );
                    },
                  ),
                ),
              BifuListRow(
                leading: const GlyphIcon(SettingsGlyphs.update, size: 20),
                title: const Text('自动检查'),
                subtitle: Text(settings.notifyInterval.label),
                trailing: const GlyphIcon(Glyphs.chevronForward, size: 16),
                onPressed: () async {
                  final picked = await showBifuChoices<NotifyInterval>(
                    context,
                    title: '自动检查频率',
                    choices: [
                      for (final option in NotifyInterval.values)
                        BifuChoice(
                          value: option,
                          label: option.label,
                          selected: option == settings.notifyInterval,
                        ),
                    ],
                  );
                  if (picked != null) await settings.setNotifyInterval(picked);
                },
              ),
              if (bifuSupportsSystemNotifications)
                BifuListRow(
                  leading: const GlyphIcon(
                    SettingsGlyphs.notification,
                    size: 20,
                  ),
                  title: const Text('发一条测试通知'),
                  subtitle: const Text('确认通知权限、渠道与图标是否正常'),
                  onPressed: () async {
                    final granted = await noticeNotifier.requestPermission();
                    if (!granted) {
                      if (context.mounted) {
                        showBifuToast(
                          context,
                          '系统未授权通知，可在系统设置里手动打开',
                          level: BannerLevel.error,
                        );
                      }
                      return;
                    }
                    await noticeNotifier.showTest();
                    if (context.mounted) showBifuToast(context, '已发送测试通知');
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
