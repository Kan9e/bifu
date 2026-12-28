import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:provider/provider.dart';

import '../../data/account_store.dart';
import '../../data/repo.dart';
import '../routes.dart';
import '../widgets/common.dart';
import '../widgets/remote_image.dart';

/// 多账号管理与移动端 RefreshToken 手动续期页。
class AccountsPage extends StatelessWidget {
  const AccountsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final accounts = context.watch<AccountStore>();
    final activeId = accounts.activeAccountId;

    return BifuPage(
      title: '账号管理',
      actions: [
        IconButton(
          onPressed: () => openLogin(context),
          tooltip: '添加账号',
          icon: const GlyphIcon(Glyphs.add, size: 22),
        ),
      ],
      body: ListView(
        padding: EdgeInsets.only(
          top: pageTopInset(context),
          bottom: MediaQuery.paddingOf(context).bottom + 32,
        ),
        children: [
          if (accounts.accounts.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 72),
              child: BifuEmpty(
                title: '还没有保存的账号',
                message: '支持手机验证码、扫码、网页和 Cookie 多种登录方式',
                icon: SettingsGlyphs.account,
                action: FilledButton(
                  onPressed: () => openLogin(context),
                  child: const Text('登录知乎'),
                ),
              ),
            )
          else ...[
            const BifuSectionTitle('已保存的账号（点击切换）'),
            BifuSettingsGroup(
              children: [
                for (final acc in accounts.accounts)
                  BifuListRow(
                    leading: Avatar(
                      url: acc.session.profile?.avatarUrl ?? '',
                      size: 36,
                    ),
                    title: Text(acc.session.displayName),
                    subtitle: Text(
                      acc.id == activeId
                          ? '当前活跃${acc.session.hasMobileRefreshCredential ? ' · 支持移动端续期' : ' · Cookie 会话'}'
                          : acc.id,
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (acc.id == activeId)
                          GlyphIcon(
                            Glyphs.check,
                            size: 18,
                            color: context.colorScheme.primary,
                          ),
                        IconButton(
                          onPressed: () async {
                            final ok = await showBifuConfirm(
                              context,
                              title: '移除账号「${acc.session.displayName}」？',
                              destructive: true,
                            );
                            if (ok == true) {
                              await accounts.removeAccount(acc.id);
                            }
                          },
                          tooltip: '删除账号',
                          icon: const GlyphIcon(ActionGlyphs.delete, size: 17),
                        ),
                      ],
                    ),
                    onPressed: () async {
                      await accounts.switchAccount(acc.id);
                      if (context.mounted) {
                        showBifuToast(
                          context,
                          '已切换到 ${acc.session.displayName}',
                        );
                      }
                    },
                  ),
              ],
            ),
            const BifuSectionTitle('会话操作'),
            BifuSettingsGroup(
              children: [
                BifuListRow(
                  title: const Text('立即刷新当前账号登录态（移动端续期）'),
                  subtitle: Text(
                    accounts.session.hasMobileRefreshCredential
                        ? '使用 refresh_token 轮换新凭据与 Cookie'
                        : '当前账号缺少移动端 refresh_token，需手机验证码登录获取',
                  ),
                  onPressed: () async {
                    if (!accounts.session.hasMobileRefreshCredential) {
                      showBifuToast(context, '当前账号未绑定移动端续期凭据，请使用手机验证码重新登录');
                      return;
                    }
                    final ok = await accounts.refreshCredentials(force: true);
                    if (!context.mounted) return;
                    if (ok) {
                      try {
                        await context.read<ZhihuRepo>().fetchSelfProfile();
                      } on Object {
                        // ignore
                      }
                      if (context.mounted) {
                        showBifuToast(context, '登录状态刷新成功');
                      }
                    } else {
                      showBifuToast(
                        context,
                        '刷新登录状态失败（或 60 秒冷却中），请稍后重试或重新登录',
                        level: BannerLevel.error,
                      );
                    }
                  },
                ),
                BifuListRow(
                  title: const Text('切换为游客模式'),
                  onPressed: () async {
                    await accounts.switchToGuest();
                    if (context.mounted) showBifuToast(context, '已切换为游客模式');
                  },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
