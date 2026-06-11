import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../providers/auth_provider.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  bool _loading = false, _sent = false;

  @override
  void dispose() { _emailCtrl.dispose(); super.dispose(); }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(photographerProvider.notifier).sendPasswordReset(_emailCtrl.text.trim());
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(AppStrings.forgotPassword)),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.pagePadding),
        child: _sent
            ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.mark_email_read_outlined, size: 64, color: Color(0xFF0F6E56)),
                const SizedBox(height: 16),
                const Text('Reset link sent!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Text('Check your inbox at ${_emailCtrl.text}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF6B6B6B))),
              ]))
            : Form(
                key: _formKey,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const SizedBox(height: 16),
                  const Text('Enter your email and we\'ll send you a reset link.'),
                  const SizedBox(height: 24),
                  AppTextField(label: AppStrings.email, controller: _emailCtrl,
                    validator: Validators.email, keyboardType: TextInputType.emailAddress,
                    prefixIcon: const Icon(Icons.email_outlined)),
                  const SizedBox(height: 24),
                  AppButton(label: AppStrings.sendResetLink, onPressed: _submit, isLoading: _loading),
                ]),
              ),
      ),
    ),
  );
}
