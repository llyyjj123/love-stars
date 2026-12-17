import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/mascot.dart';
import '../core/theme/tokens.dart';
import '../data/providers/providers.dart';

/// 五态视图 —— 对应 Figma `StateTemplate`
///
/// 每个列表 / 详情页在 `AsyncValue` 的 loading / error 分支、
/// 以及 `isEmpty` 分支里用它，保证全站五态长相统一。
///
/// 用法：
/// ```dart
/// listAsync.when(
///   data: (list) => list.isEmpty
///       ? const StateView.empty(message: '还没有小任务')
///       : _buildList(list),
///   loading: () => const StateView.loading(),
///   error: (e, _) => StateView.error(onRetry: () => ref.invalidate(...)),
/// )
/// ```
enum StateViewKind { loading, empty, error, offline, forbidden }

class StateView extends ConsumerWidget {
  final StateViewKind kind;

  /// 主标题，不传则用各状态的默认文案
  final String? title;

  /// 说明文字，不传则用各状态的默认文案
  final String? message;

  /// 主按钮文案，不传则不显示按钮
  final String? actionLabel;

  final VoidCallback? onAction;

  /// 空状态的插画，默认用睡觉小熊
  final String? illustration;

  const StateView({
    super.key,
    required this.kind,
    this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.illustration,
  });

  /// 加载中：骨架块
  const StateView.loading({super.key, this.title, this.message})
      : kind = StateViewKind.loading,
        actionLabel = null,
        onAction = null,
        illustration = null;

  /// 空：睡觉小熊 + 引导
  const StateView.empty({
    super.key,
    this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.illustration,
  }) : kind = StateViewKind.empty;

  /// 错误：委屈小兔 + 重试
  const StateView.error({
    super.key,
    this.title,
    this.message,
    this.actionLabel = '重试',
    this.onAction,
    this.illustration,
  }) : kind = StateViewKind.error;

  /// 离线
  const StateView.offline({
    super.key,
    this.title,
    this.message,
    this.actionLabel = '重新连接',
    this.onAction,
    this.illustration,
  }) : kind = StateViewKind.offline;

  /// 权限不足
  const StateView.forbidden({
    super.key,
    this.title,
    this.message,
    this.actionLabel = '回到首页',
    this.onAction,
    this.illustration,
  }) : kind = StateViewKind.forbidden;

  String get _defaultTitle {
    switch (kind) {
      case StateViewKind.loading:
        return '加载中…';
      case StateViewKind.empty:
        return '这里还是空的';
      case StateViewKind.error:
        return '没取到数据';
      case StateViewKind.offline:
        return '现在离线';
      case StateViewKind.forbidden:
        return '没有权限查看';
    }
  }

  String get _defaultMessage {
    switch (kind) {
      case StateViewKind.loading:
        return '正在把你们的小事取回来';
      case StateViewKind.empty:
        return '做点什么，让它热闹起来';
      case StateViewKind.error:
        return '网络开小差了，点一下重试';
      case StateViewKind.offline:
        return '连上网再试，数据还在';
      case StateViewKind.forbidden:
        return '换回自己的账号就能看';
    }
  }

  /// 按当前登录账号选吉祥物（lyj 小熊 / 另一位小兔），不再写死某一种。
  String? _defaultIllustration(String? username) {
    switch (kind) {
      case StateViewKind.empty:
      case StateViewKind.offline:
        return myMascotAsset(username, pose: 'rest');
      case StateViewKind.error:
        return myMascotAsset(username, pose: 'sad');
      case StateViewKind.forbidden:
        return myMascotAsset(username, pose: 'hopeful');
      case StateViewKind.loading:
        return null;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (kind == StateViewKind.loading) return _buildLoading();

    final username = ref.watch(sessionProvider).valueOrNull?.user?.username;
    final art = illustration ?? _defaultIllustration(username);

    // 用 SingleChildScrollView 兜底：当父容器高度不足（例如嵌在小卡片里）时
    // 内容可以滚动，而不是抛 RenderFlex overflow 黄黑条。
    return SingleChildScrollView(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
            if (art != null) ...[
              SvgPicture.asset(art, width: 96),
              const SizedBox(height: 16),
            ],
            Text(
              title ?? _defaultTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppFont.display,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message ?? _defaultMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.text2),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              _MiniButton(label: actionLabel!, onTap: onAction!),
            ],
            ],
          ),
        ),
      ),
    );
  }

  /// 加载态：三个骨架条，不做转圈（转圈在慢网下更焦虑）
  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _skeleton(width: 140, height: 18, radius: 9),
          const SizedBox(height: 12),
          _skeleton(width: 200, height: 12, radius: 6),
          const SizedBox(height: 8),
          _skeleton(width: 96, height: 12, radius: 6),
          const SizedBox(height: 16),
          Text(
            message ?? _defaultMessage,
            style: const TextStyle(fontSize: 13, color: AppColors.text3),
          ),
        ],
      ),
    );
  }

  Widget _skeleton({
    required double width,
    required double height,
    required double radius,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// 状态页里的小按钮（不复用 BrutalButton，避免 expand 影响布局）
class _MiniButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _MiniButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(AppRadius.btn),
          border: Border.all(color: AppColors.ink, width: AppStroke.strong),
          boxShadow: AppShadow.tagList,
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: AppFont.display,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.surface,
          ),
        ),
      ),
    );
  }
}
