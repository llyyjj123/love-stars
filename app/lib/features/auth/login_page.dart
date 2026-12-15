import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../data/providers/providers.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/gradient_scaffold.dart';

/// 登录页
///
/// 对照设计稿「登录页效果图-场景版」：
///   顶部场景（月亮/星星/云朵/气球/熊兔沙发/欢迎回家气泡）
///   → 标题 + 副标题 → 白卡片（账号/密码/错误条/主按钮/脚注）
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref
          .read(sessionProvider.notifier)
          .login(_username.text.trim(), _password.text);
      if (mounted &&
          ref.read(sessionProvider).hasValue &&
          ref.read(sessionProvider).value!.isLoggedIn) {
        context.go('/');
      }
    } catch (e) {
      if (mounted) setState(() => _error = _messageFor(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// 按错误码给不同提示，不再一律显示「账号或密码不对」
  String _messageFor(Object e) {
    if (e is ApiException) {
      switch (e.code) {
        case 'AUTH_LOCKED':
          return '试错太多次啦，过 15 分钟再来吧';
        case 'AUTH_INVALID_CREDENTIALS':
          return '账号或密码不对哦，再试一次吧';
        case 'NETWORK_ERROR':
          return '网络开小差了，检查一下网络再试';
      }
    }
    return '登录没成功，稍后再试一次吧';
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    session.whenOrNull(error: (e, _) => _error = _messageFor(e));

    return GradientScaffold(
      safeTop: false,
      child: SingleChildScrollView(
        child: Column(
          children: [
            // ---------- 顶部场景 ----------
            const _LoginScene(),

            // ---------- 标题 ----------
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('我们的小家', style: AppText.display),
                const SizedBox(width: 8),
                SvgPicture.asset(
                  'assets/stickers/sticker-star.svg',
                  width: 22,
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              '一起攒星星，一起换点小开心',
              style: AppText.caption,
            ),
            const SizedBox(height: 20),

            // ---------- 白卡片 ----------
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border:
                      Border.all(color: AppColors.ink, width: AppStroke.strong),
                  boxShadow: AppShadow.cardList,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 账号
                    const Text('账号', style: AppText.labelBold),
                    const SizedBox(height: 6),
                    _LoginField(
                      controller: _username,
                      hint: '输入账号',
                      icon: AppIcons.person,
                      action: TextInputAction.next,
                    ),
                    const SizedBox(height: 16),

                    // 密码
                    const Text('密码', style: AppText.labelBold),
                    const SizedBox(height: 6),
                    _LoginField(
                      controller: _password,
                      hint: '输入密码',
                      icon: AppIcons.lock,
                      obscure: _obscure,
                      action: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      suffix: GestureDetector(
                        onTap: () => setState(() => _obscure = !_obscure),
                        child: AppIcon(
                          _obscure ? AppIcons.eye : AppIcons.eyeOff,
                          size: 18,
                          color: AppColors.text3,
                        ),
                      ),
                    ),

                    // 错误条
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDECE9),
                          borderRadius: BorderRadius.circular(AppRadius.tag),
                          border: Border.all(
                              color: AppColors.coral, width: AppStroke.thin),
                        ),
                        child: Row(
                          children: [
                            const AppIcon(AppIcons.info,
                                size: 15, color: AppColors.coral),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _error ?? '登录没成功，稍后再试一次吧',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.coral,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 18),

                    // 主按钮
                    _LoginButton(
                      loading: _loading,
                      onTap: _loading ? null : _submit,
                    ),

                    const SizedBox(height: 12),
                    const Center(
                      child: Text(
                        '登录即代表你们愿意一起好好经营',
                        style: TextStyle(fontSize: 11, color: AppColors.text3),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 顶部场景：月亮 / 星星 / 云朵 / 气球 / 熊兔沙发 / 欢迎气泡
// ============================================================
class _LoginScene extends StatelessWidget {
  const _LoginScene();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 290,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 月亮（左上）
          Positioned(
            left: 28,
            top: 20,
            child: SvgPicture.asset('assets/stickers/sticker-moon.svg',
                width: 44),
          ),
          // 云朵（右上）
          Positioned(
            right: 34,
            top: 26,
            child: SvgPicture.asset('assets/stickers/sticker-cloud.svg',
                width: 56),
          ),
          // 气球（右侧）
          Positioned(
            right: 22,
            top: 96,
            child: SvgPicture.asset('assets/stickers/sticker-balloon.svg',
                width: 40),
          ),
          // 星星点缀
          Positioned(
            left: 90,
            top: 34,
            child: SvgPicture.asset('assets/stickers/sticker-star.svg',
                width: 14),
          ),
          Positioned(
            right: 110,
            top: 58,
            child: SvgPicture.asset('assets/stickers/sticker-star.svg',
                width: 11),
          ),

          // 欢迎回家气泡
          Positioned(
            left: 52,
            top: 74,
            child: _SpeechBubble(text: '欢迎回家呀'),
          ),

          // 熊兔沙发
          Positioned(
            left: 0,
            right: 0,
            bottom: 8,
            child: Center(
              child: SvgPicture.asset(
                'assets/illustrations/mascot-pair-happy.svg',
                width: 210,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 对话气泡：白底 + ink 描边 + 左下小尾巴
class _SpeechBubble extends StatelessWidget {
  final String text;

  const _SpeechBubble({required this.text});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.tag),
            border: Border.all(color: AppColors.ink, width: AppStroke.base),
            boxShadow: AppShadow.tagList,
          ),
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ),
        // 小尾巴
        Padding(
          padding: const EdgeInsets.only(left: 22),
          child: CustomPaint(
            size: const Size(10, 7),
            painter: _TailPainter(),
          ),
        ),
      ],
    );
  }
}

class _TailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = AppStroke.base,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================
// 输入框：白底 + ink 描边 + 左图标 + 可选右图标
// ============================================================
class _LoginField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final String icon;
  final bool obscure;
  final TextInputAction action;
  final Widget? suffix;
  final ValueChanged<String>? onSubmitted;

  const _LoginField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.action = TextInputAction.next,
    this.suffix,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      textInputAction: action,
      onSubmitted: onSubmitted,
      style: const TextStyle(fontSize: 15, color: AppColors.ink),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 12, right: 8),
          child: AppIcon(icon, size: 19, color: AppColors.text3),
        ),
        prefixIconConstraints:
            const BoxConstraints(minWidth: 0, minHeight: 0),
        suffixIcon: suffix == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(right: 12),
                child: suffix,
              ),
        suffixIconConstraints:
            const BoxConstraints(minWidth: 0, minHeight: 0),
      ),
    );
  }
}

// ============================================================
// 主按钮：莓红 + ink 描边 + (4,4) 硬阴影 + 按下位移
// ============================================================
class _LoginButton extends StatefulWidget {
  final bool loading;
  final VoidCallback? onTap;

  const _LoginButton({required this.loading, required this.onTap});

  @override
  State<_LoginButton> createState() => _LoginButtonState();
}

class _LoginButtonState extends State<_LoginButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onTap == null;
    return GestureDetector(
      onTapDown: disabled ? null : (_) => setState(() => _pressed = true),
      onTapUp: disabled ? null : (_) => setState(() => _pressed = false),
      onTapCancel: disabled ? null : () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        height: 52,
        transform: Matrix4.translationValues(
          _pressed ? 2 : 0,
          _pressed ? 2 : 0,
          0,
        ),
        decoration: BoxDecoration(
          color: disabled ? AppColors.soft : AppColors.primary,
          borderRadius: BorderRadius.circular(AppRadius.btn),
          border: Border.all(color: AppColors.ink, width: AppStroke.strong),
          boxShadow: disabled
              ? null
              : [
                  BoxShadow(
                    color: AppColors.ink,
                    offset: _pressed ? const Offset(1, 1) : const Offset(4, 4),
                    blurRadius: 0,
                  ),
                ],
        ),
        child: Center(
          child: widget.loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.surface,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(
                      'assets/stickers/sticker-heart.svg',
                      width: 16,
                      colorFilter: const ColorFilter.mode(
                        AppColors.surface,
                        BlendMode.srcIn,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      '进入我们的小家',
                      style: TextStyle(
                        fontFamily: AppFont.display,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.surface,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
