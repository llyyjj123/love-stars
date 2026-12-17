import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/nav.dart';
import '../../core/theme/tokens.dart';
import '../../widgets/app_icon.dart';
import '../../data/models/models.dart';
import '../../data/providers/providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/brutal_button.dart';
import '../../widgets/brutal_tag.dart';
import '../../widgets/state_view.dart';
import '../../widgets/gradient_scaffold.dart';

class TaskDetailPage extends ConsumerStatefulWidget {
  final String taskId;
  const TaskDetailPage({super.key, required this.taskId});

  @override
  ConsumerState<TaskDetailPage> createState() => _TaskDetailPageState();
}

class _TaskDetailPageState extends ConsumerState<TaskDetailPage> {
  bool _busy = false;

  Future<void> _act(String action, {String? photoUrl, String? note}) async {
    setState(() => _busy = true);
    try {
      await ref.read(apiClientProvider).taskAction(widget.taskId, action, photoUrl: photoUrl, note: note);
      ref.invalidate(tasksProvider);
      ref.invalidate(doneTasksProvider);
      ref.invalidate(taskByIdProvider(widget.taskId));
      ref.invalidate(pendingConfirmProvider);
      ref.invalidate(walletProvider);
      ref.invalidate(bothWalletsProvider);
      ref.invalidate(weeklySummaryProvider);
      ref.invalidate(memoriesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_actionLabel(action))));
        // 直接深链进来时没有上一页，pop 会抛 "There is nothing to pop"
        if ((action == 'confirm' || action == 'decline' || action == 'cancel') && context.canPop()) {
          popOrHome(context);
        }
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }


  /// 确认给星前的二次确认
  ///
  /// 对照原型图「05a-确认给星-确认弹层」。
  /// 确认是不可撤回操作（星星立刻到账），加一层确认降低误触风险。
  Future<void> _confirmGiveStars(Task t) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
          border: Border.all(color: AppColors.ink, width: AppStroke.base),
        ),
        padding: EdgeInsets.fromLTRB(
            20, 14, 20, 24 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.soft,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              '确认给 TA ${t.reward} 颗星？',
              textAlign: TextAlign.center,
              style: AppText.title,
            ),
            const SizedBox(height: 6),
            Text(
              '「${t.title}」已完成，星星会从托管转给 TA。',
              textAlign: TextAlign.center,
              style: AppText.caption,
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.ink, width: AppStroke.thin),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.tag),
                      border: Border.all(
                          color: AppColors.ink, width: AppStroke.thin),
                    ),
                    child: Center(
                      child: AppIcon(AppIcons.check,
                          size: 18, color: AppColors.mint),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.title,
                            style: AppText.labelBold,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 2),
                        Text('TA 已完成 · 托管中', style: AppText.caption),
                      ],
                    ),
                  ),
                  Text(
                    '+${t.reward} ★',
                    style: const TextStyle(
                      fontFamily: AppFont.display,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.sunnyDeep,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Center(
              child: Text(
                '确认后不能撤回',
                style: TextStyle(fontSize: 11, color: AppColors.text3),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: BrutalButton(
                    label: '再想想',
                    tone: BrutalButtonTone.secondary,
                    onPressed: () => Navigator.pop(ctx, false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 4,
                  child: BrutalButton(
                    label: '确认给星',
                    onPressed: () => Navigator.pop(ctx, true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (ok == true) await _act('confirm');
  }

  /// 拒绝前确认一次：拒绝后任务从列表消失，自定义任务的星星会退回对方
  Future<void> _confirmDecline(Task t) async {
    final isSystem = t.origin == 'system';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('拒绝这个任务？'),
        content: Text(
          isSystem
              ? '拒绝后它不会出现在你的任务列表里，之后还有机会再抽到。'
              : '拒绝后 ${t.reward} 颗星会退回给 TA，任务从列表消失。',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('再想想')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('确定拒绝')),
        ],
      ),
    );
    if (ok == true) await _act('decline');
  }

  /// 提交弹层：可附照片和文案，而不是一个按钮就完事
  Future<void> _showSubmitSheet(Task t) async {
    final note = TextEditingController();
    String? photoUrl;
    bool uploading = false;

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final bottom = MediaQuery.of(ctx).viewInsets.bottom;
          return Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.sheet)),
              border: Border.all(color: AppColors.ink, width: AppStroke.base),
            ),
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.9 - bottom),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 14, 20, 28 + bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40, height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.soft,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text('提交「${t.title}」', style: AppText.title),
                  const SizedBox(height: 4),
                  const Text('提交后计时停止，等 TA 确认就能拿到星星。', style: AppText.caption),
                  const SizedBox(height: 18),

                  // 照片（可选）
                  GestureDetector(
                    onTap: uploading
                        ? null
                        : () async {
                            final source = await _pickSource(ctx);
                            if (source == null) return;
                            final picker = ImagePicker();
                            final picked = await picker.pickImage(
                              source: source,
                              maxWidth: 1080,
                              imageQuality: 80,
                            );
                            if (picked == null) return;
                            setSheet(() => uploading = true);
                            try {
                              final url = await ref.read(apiClientProvider).uploadPhoto(picked.path);
                              setSheet(() {
                                photoUrl = url;
                                uploading = false;
                              });
                            } catch (e) {
                              setSheet(() => uploading = false);
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('上传失败：$e')));
                              }
                            }
                          },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: photoUrl == null
                            ? AppColors.surface
                            : AppColors.soft,
                        borderRadius:
                            BorderRadius.circular(AppRadius.card),
                        border: Border.all(
                          color: photoUrl == null
                              ? AppColors.primary
                              : AppColors.ink,
                          width: AppStroke.base,
                        ),
                      ),
                      child: Row(
                        children: [
                          AppIcon(
                            photoUrl == null
                                ? AppIcons.photoCamera
                                : AppIcons.checkCircle,
                            size: 18,
                            color: photoUrl == null
                                ? AppColors.primary
                                : AppColors.mint,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              uploading
                                  ? '上传中…'
                                  : photoUrl == null
                                      ? '添加照片（选填）'
                                      : '照片已添加，点此重选',
                              style: AppText.labelBold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 文案（可选）
                  const Text('说点什么（选填）', style: AppText.caption),
                  const SizedBox(height: 6),
                  TextField(
                    controller: note,
                    maxLines: 3,
                    maxLength: 200,
                    decoration: const InputDecoration(hintText: '比如：今天扫得很干净，角落也擦了'),
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: BrutalButton(
                          label: '取消',
                          tone: BrutalButtonTone.secondary,
                          onPressed: () => Navigator.pop(ctx, false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 4,
                        child: BrutalButton(
                          label: '提交',
                          onPressed: () => Navigator.pop(ctx, true),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (result == true) {
      await _act('submit', photoUrl: photoUrl, note: note.text.trim().isEmpty ? null : note.text.trim());
    }
    note.dispose();
  }

  /// 让用户选拍照还是从相册选
  Future<ImageSource?> _pickSource(BuildContext context) {
    return showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const AppIcon(AppIcons.photoCamera),
              title: const Text('拍一张'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const AppIcon(AppIcons.photoLibrary),
              title: const Text('从相册选'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  /// 时限进度条：显示还剩多少时间，超时变红
  Widget _deadlineBar(Task t) {
    final now = DateTime.now();
    final deadline = t.deadlineAt!;
    final start = t.acceptedAt ?? now;
    final total = deadline.difference(start).inSeconds;
    if (total <= 0) return const SizedBox.shrink();

    final left = deadline.difference(now).inSeconds;
    final pct = ((total - left) / total).clamp(0.0, 1.0);
    final overdue = left <= 0;
    final urgent = !overdue && pct >= 0.75;

    final text = overdue
        ? '已超时'
        : left >= 3600
            ? '还剩 ${(left / 3600).floor()} 小时 ${(left % 3600) ~/ 60} 分钟'
            : '还剩 ${(left / 60).ceil()} 分钟';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: overdue ? const Color(0xFFFDECE9) : AppColors.soft,
        borderRadius: BorderRadius.circular(AppRadius.btn),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon(overdue ? AppIcons.errorOutline : AppIcons.schedule, size: 16,
                  color: overdue
                      ? AppColors.coral
                      : (urgent ? AppColors.sunnyDeep : AppColors.text2)),
              const SizedBox(width: 6),
              Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                  color: overdue ? Colors.redAccent : AppColors.text)),
              const Spacer(),
              Text('${(pct * 100).round()}%', style: AppText.caption),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 6,
              backgroundColor: AppColors.surface,
              valueColor: AlwaysStoppedAnimation(
                  overdue ? AppColors.coral : AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  String _actionLabel(String a) => switch (a) {
        'accept' => '已接受任务',
        'decline' => '已拒绝',
        'submit' => '已提交，等 TA 确认',
        'confirm' => '已确认，星星到账',
        'cancel' => '已取消，星星已退回',
        _ => '操作成功',
      };

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider).valueOrNull;
    final myId = session?.user?.id;
    final taskAsync = ref.watch(taskByIdProvider(widget.taskId));

    return GradientScaffold(
      child: taskAsync.when(
        data: (t) {
          if (t == null) {
            return const Center(child: Text('任务不存在或无权查看', style: AppText.label));
          }
          final isAssignee = t.assigneeId == myId;
          final isPublisher = t.publisherId == myId;
          // 系统任务没有 publisherId，确认方固定是「另一位」。
          // 之前只判断 isPublisher，导致系统任务被对方完成后永远没有确认按钮。
          // 「TA 的提交」这种文案也必须按角色算，不能写死。
          final submitterName = isAssignee ? '我的提交' : 'TA 的提交';

          return Column(
            children: [
              // 导航
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => popOrHome(context),
                      icon: const AppIcon(AppIcons.arrowBack),
                      style: IconButton.styleFrom(backgroundColor: AppColors.surface),
                    ),
                    const Expanded(
                      child: Center(
                        child: Text('任务详情', style: AppText.navTitle),
                      ),
                    ),
                    const SizedBox(width: 40),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(taskByIdProvider(widget.taskId));
                    ref.invalidate(tasksProvider);
                    ref.invalidate(doneTasksProvider);
      ref.invalidate(doneTasksProvider);
                    await ref.read(taskByIdProvider(widget.taskId).future);
                  },
                  child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    // 主卡
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              BrutalTag(
                                label: t.origin == 'system'
                                    ? '系统任务'
                                    : (isPublisher
                                        ? '一起做 · 我发起'
                                        : '一起做 · TA 发起'),
                                tone: BrutalTagTone.soft,
                              ),
                              const Spacer(),
                              BrutalTag(
                                label: t.statusLabel,
                                tone: _statusTone(t.status),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(t.title, style: AppText.pageTitle),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  t.origin == 'system'
                                      ? '系统派发'
                                      : (isPublisher ? '我发布' : 'TA 发布'),
                                  style: AppText.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              BrutalTag(
                                label: '完成 +${t.reward} ★',
                                tone: BrutalTagTone.warn,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Divider(height: 1, color: AppColors.soft),
                          const SizedBox(height: 14),
                          _progressRow(t.status),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 托管说明（已完成就不再显示「正在托管中」）
                    if (t.origin == 'custom' && t.status != 'confirmed')
                      AppCard(
                        color: AppColors.soft,
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: AppColors.sunny,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.tag),
                                border: Border.all(
                                    color: AppColors.ink,
                                    width: AppStroke.thin),
                              ),
                              child: Center(
                                child: AppIcon(AppIcons.lock,
                                    size: 16, color: AppColors.ink),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${t.reward} 星正在托管中',
                                      style: AppText.labelBold),
                                  const Text('确认后转给 TA，不会重复扣',
                                      style: AppText.caption),
                                ],
                              ),
                            ),
                            Text(
                              '+${t.reward} ★',
                              style: const TextStyle(
                                fontFamily: AppFont.display,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.sunnyDeep,
                              ),
                            ),
                          ],
                        ),
                      ),
                    // 时限进度
                    if (t.deadlineAt != null && t.status != 'confirmed') ...[
                      const SizedBox(height: 12),
                      _deadlineBar(t),
                    ],

                    // 提交内容（谁提交就显示谁的）
                    if (t.status == 'submitted' || t.status == 'confirmed') ...[
                      if (t.submitNote != null || t.submitPhotoUrl != null) ...[
                        const SizedBox(height: 12),
                        AppCard(
                          color: AppColors.soft,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(submitterName, style: AppText.caption),
                              const SizedBox(height: 8),
                              if (t.submitNote != null)
                                Text(t.submitNote!, style: const TextStyle(fontSize: 14, height: 1.6, color: AppColors.text)),
                              if (t.submitPhotoUrl != null) ...[
                                const SizedBox(height: 10),
                                GestureDetector(
                                  onTap: () => _openPhoto(t.submitPhotoUrl!),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(AppRadius.btn),
                                    child: Image.network(
                                      t.submitPhotoUrl!,
                                      width: double.infinity,
                                      height: 180,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const SizedBox(
                                        height: 60,
                                        child: Center(child: Text('照片加载失败', style: AppText.caption)),
                                      ),
                                    ),
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.only(top: 6),
                                  child: Text('点图片可以看大图', style: AppText.caption),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],

                    // 完成详情：归档任务点进来也能看清整件事的来龙去脉
                    if (t.status == 'confirmed') ...[
                      const SizedBox(height: 12),
                      _completionCard(t, isAssignee, isPublisher),
                    ],

                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        t.status == 'confirmed'
                            ? '这件事已经完成，星星已到账'
                            : (t.status == 'submitted' && !isAssignee
                                ? '确认后星星立刻到账，不能撤回'
                                : (t.status == 'submitted'
                                    ? '等 TA 确认后星星就到账'
                                    : '')),
                        style: t.status == 'submitted' && !isAssignee
                            ? const TextStyle(
                                fontSize: 11, color: AppColors.coral)
                            : AppText.caption,
                      ),
                    ),
                  ],
                  ),
                ),
              ),

              // 底部按钮
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                decoration: const BoxDecoration(
                  color: AppColors.paper,
                  border: Border(
                      top: BorderSide(color: AppColors.ink, width: 2)),
                ),
                child: SafeArea(
                  top: false,
                  child: _bottomBar(t, isAssignee, isPublisher),
                ),
              ),
            ],
          );
        },
        loading: () => const StateView.loading(),
        error: (e, _) => StateView.error(
          message: '任务没取到，点一下重试',
          onAction: () => ref.invalidate(taskByIdProvider(widget.taskId)),
        ),
      ),
    );
  }

  /// 照片看大图
  void _openPhoto(String url) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Center(child: Image.network(url, fit: BoxFit.contain)),
            ),
            Positioned(
              right: 4,
              top: 4,
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const AppIcon(AppIcons.close, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 完成详情：谁提交的、什么时候提交、谁确认的、星星去哪了
  Widget _completionCard(Task t, bool isAssignee, bool isPublisher) {
    String fmt(DateTime? d) {
      if (d == null) return '—';
      final l = d.toLocal();
      String two(int v) => v.toString().padLeft(2, '0');
      return '${l.month} 月 ${l.day} 日 ${two(l.hour)}:${two(l.minute)}';
    }

    final confirmer = t.confirmedBy == null
        ? '—'
        : t.confirmedBy == 'system'
            ? '系统自动确认'
            : (t.confirmedBy == (isAssignee ? t.assigneeId : t.publisherId)
                ? '我确认的'
                : 'TA 确认的');

    return AppCard(
      color: AppColors.soft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppIcon(AppIcons.trophy, size: 18, color: AppColors.mint),
              const SizedBox(width: 8),
              const Text('完成详情', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text)),
              const Spacer(),
              Row(
                children: [
                  Text(
                    '+${t.reward} ★',
                    style: const TextStyle(
                      fontFamily: AppFont.display,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.sunnyDeep,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          _kv('提交人', isAssignee ? '我' : 'TA'),
          _kv('提交时间', fmt(t.submittedAt)),
          _kv('确认人', confirmer),
          _kv('确认时间', fmt(t.confirmedAt)),
          if (t.acceptedAt != null) _kv('接受时间', fmt(t.acceptedAt)),
          const SizedBox(height: 6),
          Text(
            t.origin == 'system'
                ? '系统任务：星星由系统发放给执行人。'
                : '托管任务：${t.reward} 星从托管账户转给执行人，发布方不再额外扣星。',
            style: AppText.caption,
          ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(width: 72, child: Text(k, style: AppText.caption)),
          Expanded(child: Text(v, style: const TextStyle(fontSize: 13, color: AppColors.text))),
        ],
      ),
    );
  }

  Widget _bottomBar(Task t, bool isAssignee, bool isPublisher) {
    if (_busy) {
      // 忙碌态：禁用按钮 + 文案，比转圈更能说明在做什么
      return const BrutalButton(label: '处理中…', onPressed: null);
    }

    // 待接受（执行人）
    if (t.status == 'assigned' && isAssignee) {
      return Row(
        children: [
          Expanded(
            flex: 2,
            child: BrutalButton(
              label: '拒绝',
              tone: BrutalButtonTone.secondary,
              onPressed: () => _confirmDecline(t),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 4,
            child: BrutalButton(
              label: '接受邀请',
              onPressed: () => _act('accept'),
            ),
          ),
        ],
      );
    }

    // 进行中（执行人）
    if (t.status == 'accepted' && isAssignee) {
      return Row(
        children: [
          Expanded(
            flex: 2,
            child: BrutalButton(
              label: '放弃',
              tone: BrutalButtonTone.secondary,
              onPressed: () => _act('cancel'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 4,
            child: BrutalButton(
              label: '提交完成',
              onPressed: () => _showSubmitSheet(t),
            ),
          ),
        ],
      );
    }

    // 待确认（确认方）：自定义任务=发布人，系统任务=另一位
    // 对方已经提交就不能再取消（服务端也会拒绝），所以这里只留确认按钮。
    if (t.status == 'submitted' && !isAssignee) {
      return BrutalButton(
        label: '确认完成，给 ${t.reward} 星',
        onPressed: () => _confirmGiveStars(t),
      );
    }

    // 待确认（执行人等待）
    if (t.status == 'submitted' && isAssignee) {
      return const Center(child: Text('已提交，等 TA 确认', style: AppText.label));
    }

    // 已完成
    if (t.status == 'confirmed') {
      return const Center(
        child: BrutalTag(label: '✓ 已完成', tone: BrutalTagTone.done),
      );
    }

    // 已拒绝 / 取消 / 放弃
    return Center(child: Text(t.statusLabel, style: AppText.label));
  }

  Widget _progressRow(String status) {
    final steps = [
      ('发布', ['assigned', 'accepted', 'submitted', 'confirmed'].contains(status)),
      ('接受', ['accepted', 'submitted', 'confirmed'].contains(status)),
      ('提交', ['submitted', 'confirmed'].contains(status)),
      ('完成', status == 'confirmed'),
    ];
    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 2,
                color: steps[i].$2 ? AppColors.primary : AppColors.soft,
              ),
            ),
          Column(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: steps[i].$2 ? AppColors.primary : AppColors.surface,
                  border: Border.all(
                    color: steps[i].$2 ? AppColors.ink : AppColors.text3,
                    width: AppStroke.thin,
                  ),
                ),
                child: Center(
                  child: steps[i].$2
                      ? const AppIcon(AppIcons.check,
                          size: 12, color: AppColors.surface)
                      : Text('${i + 1}',
                          style: const TextStyle(
                              fontSize: 10, color: AppColors.text3)),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                steps[i].$1,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight:
                      steps[i].$2 ? FontWeight.w700 : FontWeight.w400,
                  color: steps[i].$2 ? AppColors.ink : AppColors.text3,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// 任务状态 → 标签色调
  ///
  /// 硬约束：submitted（待我确认）必须最醒目，用实心莓红。
  BrutalTagTone _statusTone(String s) => switch (s) {
        'assigned' => BrutalTagTone.soft,
        'accepted' => BrutalTagTone.info,
        'submitted' => BrutalTagTone.primary,
        'confirmed' => BrutalTagTone.done,
        'rejected' || 'declined' || 'abandoned' || 'cancelled' || 'expired' =>
          BrutalTagTone.soft,
        _ => BrutalTagTone.soft,
      };
}
