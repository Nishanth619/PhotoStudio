import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../domain/models/project.dart';
import '../providers/project_provider.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';

class CreateProjectScreen extends ConsumerStatefulWidget {
  const CreateProjectScreen({super.key});
  @override
  ConsumerState<CreateProjectScreen> createState() => _CreateProjectScreenState();
}

class _CreateProjectScreenState extends ConsumerState<CreateProjectScreen> {
  final _formKey       = GlobalKey<FormState>();
  final _nameCtrl      = TextEditingController();
  final _clientCtrl    = TextEditingController();
  final _phoneCtrl     = TextEditingController();
  final _emailCtrl     = TextEditingController();
  final _limitCtrl     = TextEditingController(text: '0');
  DateTime? _shootDate;
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose(); _clientCtrl.dispose();
    _phoneCtrl.dispose(); _emailCtrl.dispose(); _limitCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _shootDate = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final photographerId = ref.read(photographerProvider).valueOrNull!.id;
      final project = Project(
        id: const Uuid().v4(),
        photographerId: photographerId,
        name: _nameCtrl.text.trim(),
        shootDate: _shootDate,
        status: ProjectStatus.active,
        clientName: _clientCtrl.text.trim().isEmpty ? null : _clientCtrl.text.trim(),
        clientPhone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
        clientEmail: _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
        selectionLimit: int.tryParse(_limitCtrl.text) ?? 0,
        isDownloadDisabled: false, isBlocked: false,
        photoCount: 0, selectedCount: 0,
        createdAt: DateTime.now(), updatedAt: DateTime.now(),
      );
      await ref.read(projectsProvider.notifier).create(project);
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(AppStrings.newProject)),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.pagePadding),
      child: Form(
        key: _formKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const _SectionLabel('Project Details'),
          const SizedBox(height: 12),
          AppTextField(label: AppStrings.projectName, controller: _nameCtrl,
            validator: Validators.required),
          const SizedBox(height: 16),
          // Date picker
          AppTextField(
            label: AppStrings.shootDate,
            controller: TextEditingController(
              text: _shootDate != null ? Formatters.date(_shootDate) : ''),
            readOnly: true, onTap: _pickDate,
            suffixIcon: const Icon(Icons.calendar_today_outlined),
          ),
          const SizedBox(height: 24),
          const _SectionLabel('Client Details'),
          const SizedBox(height: 12),
          AppTextField(label: AppStrings.clientName, controller: _clientCtrl),
          const SizedBox(height: 16),
          AppTextField(label: AppStrings.clientPhone, controller: _phoneCtrl,
            keyboardType: TextInputType.phone, validator: Validators.phone),
          const SizedBox(height: 16),
          AppTextField(label: AppStrings.clientEmail, controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress, validator: (v) {
              if (v == null || v.trim().isEmpty) return null;
              return Validators.email(v);
            }),
          const SizedBox(height: 24),
          const _SectionLabel('Selection Settings'),
          const SizedBox(height: 12),
          AppTextField(
            label: AppStrings.selectionLimit,
            controller: _limitCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
          const SizedBox(height: 8),
          const Text('Set to 0 for no limit. Clients see a warning if they exceed the limit.',
            style: TextStyle(fontSize: 12, color: Color(0xFF6B6B6B))),
          const SizedBox(height: 32),
          AppButton(label: AppStrings.createProject, onPressed: _submit, isLoading: _loading),
        ]),
      ),
    ),
  );
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
      color: Color(0xFF6B6B6B), letterSpacing: 0.5));
}
