import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../providers/auth_provider.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey     = GlobalKey<FormState>();
  final _nameCtrl    = TextEditingController();
  final _studioCtrl  = TextEditingController();
  final _emailCtrl   = TextEditingController();
  final _passCtrl    = TextEditingController();
  bool _obscure = true, _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose(); _studioCtrl.dispose();
    _emailCtrl.dispose(); _passCtrl.dispose(); super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(photographerProvider.notifier).signUp(
        email: _emailCtrl.text.trim(), password: _passCtrl.text,
        fullName: _nameCtrl.text.trim(), studioName: _studioCtrl.text.trim(),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(AppStrings.register)),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.pagePadding),
        child: Form(
          key: _formKey,
          child: Column(children: [
            const SizedBox(height: 16),
            Text('Create your studio account', style: AppTextStyles.headingMedium),
            const SizedBox(height: 8),
            Text('Set up your photography workflow in minutes',
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center),
            const SizedBox(height: 32),
            AppTextField(label: AppStrings.fullName, controller: _nameCtrl,
              validator: Validators.required, prefixIcon: const Icon(Icons.person_outline)),
            const SizedBox(height: 16),
            AppTextField(label: AppStrings.studioName, controller: _studioCtrl,
              validator: Validators.required, prefixIcon: const Icon(Icons.business_outlined)),
            const SizedBox(height: 16),
            AppTextField(label: AppStrings.email, controller: _emailCtrl,
              validator: Validators.email, keyboardType: TextInputType.emailAddress,
              prefixIcon: const Icon(Icons.email_outlined)),
            const SizedBox(height: 16),
            AppTextField(
              label: AppStrings.password, controller: _passCtrl,
              validator: Validators.password, obscureText: _obscure,
              textInputAction: TextInputAction.done, onEditingComplete: _submit,
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            const SizedBox(height: 24),
            AppButton(label: AppStrings.register, onPressed: _submit, isLoading: _loading),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => context.go('/login'),
              child: const Text(AppStrings.alreadyHaveAccount),
            ),
          ]),
        ),
      ),
    ),
  );
}
