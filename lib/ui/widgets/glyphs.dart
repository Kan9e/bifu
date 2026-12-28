import 'package:prism_ui/icons/icons.dart';

/// Bifu 24 栅格单线居中矢量图标映射。
///
/// 全部符号统一指向 `prism_ui` 单线真源（[ActionGlyphs] / [SettingsGlyphs] / [Glyphs]），
/// 消除旧版实心外轮廓 SVG 经描边产生的双重线型与发虚问题，并保持既有公开名称完全兼容。
abstract final class BifuGlyphs {
  static const home = ActionGlyphs.home;
  static const follow = ActionGlyphs.people;
  static const explore = ActionGlyphs.explore;
  static const person = ActionGlyphs.person;
  static const search = Glyphs.search;
  static const upvote = ActionGlyphs.upvote;
  static const downvote = ActionGlyphs.downvote;
  static const like = ActionGlyphs.heart;
  static const comment = ActionGlyphs.comment;
  static const bookmark = ActionGlyphs.bookmark;
  static const share = ActionGlyphs.share;
  static const bell = ActionGlyphs.bell;
  static const wrench = ActionGlyphs.wrench;
  static const clock = ActionGlyphs.clock;
  static const shield = SettingsGlyphs.shield;
  static const flame = ActionGlyphs.flame;
  static const newspaper = ActionGlyphs.newspaper;
  static const refresh = ActionGlyphs.refresh;
  static const more = ActionGlyphs.moreHorizontal;
  static const add = Glyphs.add;
  static const send = ActionGlyphs.send;
  static const download = ActionGlyphs.download;
  static const openExternal = ActionGlyphs.openExternal;
  static const play = ActionGlyphs.play;
  static const pause = ActionGlyphs.pause;
  static const fullscreen = ActionGlyphs.fullscreen;
  static const fullscreenExit = ActionGlyphs.fullscreenExit;
  static const fastForward = ActionGlyphs.fastForward;
  static const list = ActionGlyphs.list;
  static const volumeUp = ActionGlyphs.volumeOn;
  static const volumeOff = ActionGlyphs.volumeOff;
  static const delete = ActionGlyphs.delete;
  static const qrCode = ActionGlyphs.qrCode;
  static const phone = ActionGlyphs.phone;
  static const key = ActionGlyphs.key;
  static const link = ActionGlyphs.link;
  static const nextArrow = ActionGlyphs.arrowForward;
  static const thumbUp = ActionGlyphs.thumbUp;
  static const paperPlane = ActionGlyphs.paperPlane;
  static const edit = Glyphs.edit;
  static const image = ActionGlyphs.image;
  static const palette = Glyphs.palette;
  static const eye = Glyphs.eye;
  static const tablet = SettingsGlyphs.tablet;
  static const lock = ActionGlyphs.lock;
  static const lockOpen = ActionGlyphs.lockOpen;
  static const repeat = ActionGlyphs.repeat;
  static const pip = ActionGlyphs.pip;
}
