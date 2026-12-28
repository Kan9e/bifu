import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../data/settings.dart';
import '../widgets/comment_tile.dart';
import '../widgets/common.dart';

/// 评论区样式：卡片 / 融合切换，附与评论区同款渲染的实时预览。
class SettingsCommentPage extends StatelessWidget {
  const SettingsCommentPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<BifuSettings>();
    final scheme = context.colorScheme;
    return BifuPage(
      title: '评论区样式',
      body: ListView(
        padding: EdgeInsets.only(
          top: pageTopInset(context) + 4,
          bottom: MediaQuery.paddingOf(context).bottom + 24,
        ),
        children: [
          const BifuSectionTitle('样式'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: BifuCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BifuSegmentedControl<CommentStyle>(
                    value: settings.commentStyle,
                    onChanged: settings.setCommentStyle,
                    segments: const [
                      (CommentStyle.card, '卡片'),
                      (CommentStyle.merged, '融合'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    settings.commentStyle.summary,
                    style: AppTextStyle.caption1
                        .of(context)
                        .copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
          _CommentStylePreview(style: settings.commentStyle),
        ],
      ),
    );
  }
}

/// 评论区样式预览：渲染的就是评论区那个 [CommentTile]，切换后两种排法的差别立刻可见。
class _CommentStylePreview extends StatelessWidget {
  const _CommentStylePreview({required this.style});

  final CommentStyle style;

  static const _author = ZhihuAuthor(id: 'preview-author', name: '知乎用户');
  static const _comment = ZhihuComment(
    id: 'preview-comment',
    contentHtml: '生命、宇宙以及一切问题的答案。',
    plainText: '生命、宇宙以及一切问题的答案。',
    author: _author,
    voteCount: 42,
    childCount: 3,
  );

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Row(
              children: [
                Text(
                  '预览',
                  style: AppTextStyle.footnote
                      .of(context, emphasized: true)
                      .copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(width: 8),
                Text(
                  style.label,
                  style: AppTextStyle.caption1
                      .of(context)
                      .copyWith(color: scheme.primary),
                ),
              ],
            ),
          ),
          CommentTile(
            comment: _comment,
            onLike: () {},
            onReply: () {},
            onAuthorTap: () {},
          ),
        ],
      ),
    );
  }
}
