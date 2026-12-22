import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/nav.dart';
import '../../core/theme/tokens.dart';
import '../../core/time_format.dart';
import '../../data/models/models.dart';
import '../../data/providers/providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/brutal_button.dart';
import '../../widgets/brutal_tag.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/nav_back.dart';
import '../../widgets/state_view.dart';

/// 兑现 —— TA 用星星换了东西，我来兑现
class FulfillPage extends ConsumerStatefulWidget {
  final String redemptionId;
  const FulfillPage({super.key, required this.redemptionId});

  @override
  ConsumerState<FulfillPage> createState() => _FulfillPageState();
}

class _FulfillPageState extends ConsumerState<FulfillPage> {
  final _note = TextEditingController();
  String? _localPath;
  bool _uploading = false;
  bool _submitting = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
          border: Border.all(color: AppColors.ink, width: AppStroke.base),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: SafeArea(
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
      ),
    );
    if (source == null) return;
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 1080,
      imageQuality: 80,
    );
    if (picked != null) {
      setState(() => _localPath = picked.path);
    }
  }

  Future<void> _submit(Redemption r) async {
    if (_localPath == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('拍一张兑现照片吧')));
      return;
    }
    setState(() => _submitting = true);
    try {
      setState(() => _uploading = true);
      final url = await ref.read(apiClientProvider).uploadPhoto(_localPath!);
      setState(() => _uploading = false);

      await ref.read(apiClientProvider).fulfill(
            redemptionId: r.id,
            photoUrl: url,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          );

      ref.invalidate(inboxRedemptionsProvider);
      ref.invalidate(myRedemptionsProvider);
      ref.invalidate(pagedRedemptionsProvider);
      ref.invalidate(fulfilledRedemptionsProvider);
      ref.invalidate(redemptionByIdProvider);
      ref.invalidate(weeklySummaryProvider);
      ref.invalidate(memoriesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('已兑现，TA 会收到通知')));
        popOrHome(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('${e}')));
        setState(() {
          _uploading = false;
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final inbox = ref.watch(inboxRedemptionsProvider);

    return GradientScaffold(
      child: inbox.when(
        data: (list) {
          final r = list.where((x) => x.id == widget.redemptionId).firstOrNull;
          if (r == null) {
            return const StateView.empty(
              title: '这笔兑换已兑现或不存在',
              message: '回到「待我兑现」看看还有哪些要处理的',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: NavBack(
                  icon: AppIcons.close,
                  onTap: () => popOrHome(context),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text('兑现「${r.itemName}」？',
                    style: AppText.title, textAlign: TextAlign.center),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text('TA 用了 ${r.totalStars} 颗星兑换，等你兑现',
                    style: AppText.label, textAlign: TextAlign.center),
              ),
              const SizedBox(height: 20),

              // 物品行
              AppCard(
                color: AppColors.soft,
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.btn),
                        border: Border.all(
                            color: AppColors.ink, width: AppStroke.thin),
                      ),
                      child: Center(
                        child: Text(r.itemEmoji ?? '★',
                            style: const TextStyle(fontSize: 22)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.itemName, style: AppText.headline),
                          Text(
                            '${formatMonthDay(r.createdAt)} · 已等待 ${_ago(r.createdAt)}',
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${r.totalStars} ★',
                      style: const TextStyle(
                        fontFamily: AppFont.display,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.sunnyDeep,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 照片上传（必填）
              GestureDetector(
                onTap: _pickPhoto,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(
                      color: _localPath == null
                          ? AppColors.primary
                          : AppColors.ink,
                      width: AppStroke.base,
                    ),
                    boxShadow: AppShadow.cardList,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.soft,
                          borderRadius: BorderRadius.circular(AppRadius.btn),
                          border: Border.all(
                              color: AppColors.ink, width: AppStroke.thin),
                          image: _localPath != null
                              ? DecorationImage(
                                  image: FileImage(File(_localPath!)),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: _localPath == null
                            ? const Center(
                                child: AppIcon(AppIcons.photoCamera,
                                    size: 20, color: AppColors.primary),
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _localPath == null ? '拍一张兑现照片' : '已选择照片，点此重拍',
                              style: AppText.labelBold,
                            ),
                            const Text('让 TA 看到你的兑现，留个小纪念',
                                style: AppText.caption),
                          ],
                        ),
                      ),
                      const BrutalTag(label: '必填', tone: BrutalTagTone.warn),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 留言
              const Text('给 TA 留句话（选填）', style: AppText.caption),
              const SizedBox(height: 6),
              TextField(
                controller: _note,
                maxLength: 100,
                decoration:
                    const InputDecoration(hintText: '三分糖，已经买好啦，等你下楼 ♥'),
              ),
              const SizedBox(height: 8),

              // 提示
              Row(
                children: [
                  const AppIcon(AppIcons.heart, size: 11, color: AppColors.primary),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      '兑换方已经扣星，不能拒绝；点「还没好」会继续留在待我兑现，已兑现不可撤回。',
                      style: AppText.caption,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: BrutalButton(
                      label: '还没好',
                      tone: BrutalButtonTone.secondary,
                      onPressed: () => popOrHome(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 4,
                    child: BrutalButton(
                      label: _submitting
                          ? (_uploading ? '上传中…' : '提交中…')
                          : '已兑现',
                      onPressed: _submitting ? null : () => _submit(r),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
        loading: () => const StateView.loading(),
        error: (e, _) => StateView.error(
          message: '没取到待兑现列表，点一下重试',
          onAction: () => ref.invalidate(inboxRedemptionsProvider),
        ),
      ),
    );
  }

  String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inHours < 1) return '${d.inMinutes} 分钟';
    if (d.inDays < 1) return '${d.inHours} 小时';
    return '${d.inDays} 天';
  }
}