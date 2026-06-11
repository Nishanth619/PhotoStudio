import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../projects/data/repositories/project_repository.dart';

class ClientPinScreen extends ConsumerStatefulWidget {
  final String shareLink;
  const ClientPinScreen({super.key, required this.shareLink});
  @override
  ConsumerState<ClientPinScreen> createState() => _ClientPinScreenState();
}

class _ClientPinScreenState extends ConsumerState<ClientPinScreen> {
  final _pinCtrl = TextEditingController();
  bool _loading  = false;
  String? _error;

  @override
  void dispose() { _pinCtrl.dispose(); super.dispose(); }

  Future<void> _verify() async {
    final pin = _pinCtrl.text.trim();
    if (pin.length != AppConstants.sharePinLength) {
      setState(() => _error = 'Please enter the full 6-digit PIN');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final repo = ProjectRepository();
      final projectId = await repo.verifyPin(shareLink: widget.shareLink, pin: pin);
      if (mounted) {
        context.go('/gallery/${widget.shareLink}/view?projectId=$projectId');
      }
    } catch (e) {
      if (mounted) setState(() {
        _loading = false;
        _error = AppStrings.invalidPin;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(children: [
          const SizedBox(height: 48),
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              color: AppColors.primarySurface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.photo_camera, size: 48, color: AppColors.primary),
          ),
          const SizedBox(height: 24),
          Text(AppStrings.clientGallery, style: AppTextStyles.displayMedium),
          const SizedBox(height: 8),
          Text(AppStrings.enterPin,
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Text(AppStrings.pinHint,
            style: AppTextStyles.bodySmall, textAlign: TextAlign.center),
          const SizedBox(height: 40),
          // PIN input
          TextField(
            controller: _pinCtrl,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 6,
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700,
              letterSpacing: 12, color: AppColors.primary),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() => _error = null),
            decoration: InputDecoration(
              counterText: '',
              hintText: '• • • • • •',
              hintStyle: const TextStyle(fontSize: 32, letterSpacing: 12,
                color: AppColors.textHint),
              errorText: _error,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppConstants.borderRadius),
                borderSide: BorderSide(
                  color: _error != null ? AppColors.error : AppColors.border,
                  width: 2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          AppButton(
            label: AppStrings.verifyPin,
            onPressed: _verify,
            isLoading: _loading,
            icon: Icons.arrow_forward,
          ),
        ]),
      ),
    ),
  );
}
