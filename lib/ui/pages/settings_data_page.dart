import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:provider/provider.dart';

import '../../data/backup_service.dart';
import '../../data/filter_engine.dart';
import '../../data/image_disk_cache.dart';
import '../../data/native_channels.dart';
import '../../data/network_trace.dart';
import '../../data/settings.dart';
import '../../platform_support.dart';
import '../widgets/common.dart';
import '../widgets/copy_dialog.dart';

/// 数据、缓存与网络：配置备份与恢复、图片缓存清理和网络诊断。
class SettingsDataPage extends StatelessWidget {
  const SettingsDataPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<BifuSettings>();
    return BifuPage(
      title: '数据、缓存与网络',
      body: ListView(
        padding: EdgeInsets.only(
          top: pageTopInset(context) + 4,
          bottom: MediaQuery.paddingOf(context).bottom + 24,
        ),
        children: [
          const BifuSectionTitle('备份与恢复'),
          BifuSettingsGroup(
            children: [
              BifuListRow(
                leading: const GlyphIcon(SettingsGlyphs.backup, size: 20),
                title: const Text('导出配置备份（JSON）'),
                subtitle: const Text('备份偏好设置、屏蔽规则与白名单（不含账号与 Cookie）'),
                trailing: const GlyphIcon(Glyphs.chevronForward, size: 16),
                onPressed: () async {
                  final filter = context.read<FilterEngine>();
                  final jsonText = BackupService.buildBackupJson(
                    settings: settings,
                    filter: filter,
                  );
                  try {
                    final saved = await NativeChannels.exportJsonViaSaf(
                      jsonText,
                      fileName:
                          'bifu_backup_${DateTime.now().millisecondsSinceEpoch}.json',
                    );
                    if (saved != null && context.mounted) {
                      showBifuToast(context, '配置备份已导出');
                    } else if (!bifuRuntimeIsAndroid && context.mounted) {
                      await showBifuCopyDialog(context, jsonText);
                    }
                  } on Object catch (e) {
                    if (context.mounted) {
                      showBifuToast(
                        context,
                        '导出失败：$e',
                        level: BannerLevel.error,
                      );
                    }
                  }
                },
              ),
              BifuListRow(
                leading: const GlyphIcon(SettingsGlyphs.backup, size: 20),
                title: const Text('从 JSON 恢复配置备份'),
                subtitle: const Text('导入前可预览备份摘要，不会覆盖登录状态'),
                trailing: const GlyphIcon(Glyphs.chevronForward, size: 16),
                onPressed: () async {
                  final filter = context.read<FilterEngine>();
                  try {
                    final text = await NativeChannels.importJsonViaSaf();
                    if (text == null ||
                        text.trim().isEmpty ||
                        !context.mounted) {
                      return;
                    }
                    final parsed = BackupService.parseBackup(text);
                    if (parsed == null) {
                      showBifuToast(
                        context,
                        '备份文件格式无效',
                        level: BannerLevel.error,
                      );
                      return;
                    }
                    final s = parsed.summary;
                    final ok = await showBifuConfirm(
                      context,
                      title: '确认恢复配置备份',
                      message:
                          '版本 v${s.appVersion} · 偏好设置 ${s.prefsCount} 项 · 屏蔽规则 ${s.blockRulesCount} 条 · 白名单 ${s.whitelistCount} 条',
                      confirmText: '恢复',
                    );
                    if (ok != true || !context.mounted) return;
                    final res = await BackupService.restoreFromRaw(
                      raw: parsed.raw,
                      settings: settings,
                      filter: filter,
                    );
                    if (context.mounted) {
                      showBifuToast(
                        context,
                        '已恢复偏好 ${res.prefsRestored} 项、规则 ${res.rulesRestored} 条',
                      );
                    }
                  } on Object catch (e) {
                    if (context.mounted) {
                      showBifuToast(
                        context,
                        '恢复失败：$e',
                        level: BannerLevel.error,
                      );
                    }
                  }
                },
              ),
            ],
          ),
          const BifuSectionTitle('缓存'),
          BifuSettingsGroup(
            children: [
              BifuListRow(
                leading: const GlyphIcon(SettingsGlyphs.storage, size: 20),
                title: const Text('清除图片缓存'),
                subtitle: const Text('清理磁盘与内存中的图片缓存，不影响登录状态与历史记录'),
                onPressed: () {
                  ImageDiskCache.clear();
                  PaintingBinding.instance.imageCache.clear();
                  PaintingBinding.instance.imageCache.clearLiveImages();
                  showBifuToast(context, '图片缓存已清除');
                },
              ),
            ],
          ),
          const BifuSectionTitle('网络诊断'),
          BifuSettingsGroup(
            children: [
              BifuListRow(
                leading: const GlyphIcon(SettingsGlyphs.network, size: 20),
                title: const Text('复制网络诊断'),
                subtitle: const Text('把最近几十条请求的地址、状态码与响应开头复制到剪贴板，排查接口问题时发给开发者'),
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: NetworkTrace.instance.dump()),
                  );
                  if (context.mounted) {
                    showBifuToast(context, '网络诊断已复制到剪贴板');
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
