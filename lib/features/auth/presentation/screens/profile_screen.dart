import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../providers/auth_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey       = GlobalKey<FormState>();
  final _nameCtrl      = TextEditingController();
  final _studioCtrl    = TextEditingController();
  final _phoneCtrl     = TextEditingController();
  final _whatsappCtrl  = TextEditingController();
  final _subdomainCtrl = TextEditingController();
  bool _loading        = false;
  bool _editing        = false;
  bool _uploadingLogo  = false;
  File? _pendingLogo;

  @override
  void initState() {
    super.initState();
    final p = ref.read(photographerProvider).valueOrNull;
    if (p != null) {
      _nameCtrl.text      = p.fullName;
      _studioCtrl.text    = p.studioName;
      _phoneCtrl.text     = p.phone ?? '';
      _whatsappCtrl.text  = p.whatsappNumber ?? '';
      _subdomainCtrl.text = p.customSubdomain ?? '';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _studioCtrl.dispose(); _phoneCtrl.dispose();
    _whatsappCtrl.dispose(); _subdomainCtrl.dispose(); super.dispose();
  }

  // ── Fix #4: pick logo from gallery ───────────────────────────────────────
  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null) return;
    setState(() => _pendingLogo = File(picked.path));
  }

  Future<String?> _uploadLogoIfNeeded() async {
    if (_pendingLogo == null) return null;
    final photographerId = ref.read(photographerProvider).valueOrNull!.id;
    return StorageService.uploadLogo(file: _pendingLogo!, photographerId: photographerId);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      setState(() => _uploadingLogo = _pendingLogo != null);
      final logoUrl = await _uploadLogoIfNeeded();
      setState(() => _uploadingLogo = false);

      final current = ref.read(photographerProvider).valueOrNull!;
      await ref.read(photographerProvider.notifier).updateProfile(
        current.copyWith(
          fullName:        _nameCtrl.text.trim(),
          studioName:      _studioCtrl.text.trim(),
          phone:           _phoneCtrl.text.trim(),
          whatsappNumber:  _whatsappCtrl.text.trim(),
          customSubdomain: _subdomainCtrl.text.trim(),
          logoUrl:         logoUrl ?? current.logoUrl,
        ),
      );
      if (mounted) {
        setState(() { _editing = false; _pendingLogo = null; });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile saved!')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final photographer = ref.watch(photographerProvider).valueOrNull;
    final displayLogo  = _pendingLogo != null
        ? FileImage(_pendingLogo!) as ImageProvider
        : (photographer?.logoUrl != null ? NetworkImage(photographer!.logoUrl!) : null);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.profile),
        actions: [
          if (!_editing)
            TextButton(
              onPressed: () => setState(() => _editing = true),
              child: const Text(AppStrings.editProfile),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.pagePadding),
        child: Form(
          key: _formKey,
          child: Column(children: [
            // ── Logo avatar with edit overlay ──────────────────────────────
            Stack(alignment: Alignment.bottomRight, children: [
              CircleAvatar(
                radius: 52,
                backgroundColor: AppColors.primarySurface,
                backgroundImage: displayLogo,
                child: displayLogo == null
                    ? const Icon(Icons.person, size: 52, color: AppColors.primary) : null,
              ),
              if (_editing)
                GestureDetector(
                  onTap: _pickLogo,
                  child: Container(
                    width: 34, height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: _uploadingLogo
                        ? const Padding(
                            padding: EdgeInsets.all(6),
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.camera_alt, size: 18, color: Colors.white),
                  ),
                ),
            ]),
            const SizedBox(height: 8),
            Text(photographer?.studioName ?? '', style: AppTextStyles.headingMedium),
            Text(photographer?.fullName ?? '',
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary)),
            if (_editing && _pendingLogo != null) ...[
              const SizedBox(height: 4),
              Text('New logo selected — save to apply',
                style: AppTextStyles.caption.copyWith(color: AppColors.primary)),
            ],
            const SizedBox(height: 32),
            AppTextField(label: AppStrings.fullName, controller: _nameCtrl,
              validator: Validators.required, readOnly: !_editing,
              prefixIcon: const Icon(Icons.person_outline)),
            const SizedBox(height: 16),
            AppTextField(label: AppStrings.studioName, controller: _studioCtrl,
              validator: Validators.required, readOnly: !_editing,
              prefixIcon: const Icon(Icons.business_outlined)),
            const SizedBox(height: 16),
            AppTextField(label: AppStrings.phone, controller: _phoneCtrl,
              validator: Validators.phone, readOnly: !_editing,
              keyboardType: TextInputType.phone,
              prefixIcon: const Icon(Icons.phone_outlined)),
            const SizedBox(height: 16),
            AppTextField(label: AppStrings.whatsapp, controller: _whatsappCtrl,
              readOnly: !_editing, keyboardType: TextInputType.phone,
              prefixIcon: const Icon(Icons.chat_outlined)),
            const SizedBox(height: 16),
            AppTextField(label: AppStrings.subdomain, controller: _subdomainCtrl,
              readOnly: !_editing, prefixIcon: const Icon(Icons.link)),
            if (_editing) ...[
              const SizedBox(height: 24),
              AppButton(label: AppStrings.saveChanges, onPressed: _save, isLoading: _loading),
              const SizedBox(height: 8),
              AppButton(
                label: AppStrings.cancel,
                outlined: true,
                onPressed: () => setState(() { _editing = false; _pendingLogo = null; }),
              ),
            ],
            const SizedBox(height: 32),
            const Divider(),
            const SizedBox(height: 16),
            AppButton(
              label: AppStrings.logout,
              backgroundColor: AppColors.error,
              onPressed: () => ref.read(photographerProvider.notifier).signOut(),
            ),
          ]),
        ),
      ),
    );
  }
}
