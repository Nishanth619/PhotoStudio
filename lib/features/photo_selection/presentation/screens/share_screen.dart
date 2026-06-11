import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../projects/domain/models/project.dart';
import '../../../projects/presentation/providers/project_provider.dart';

class ShareScreen extends ConsumerStatefulWidget {
  final String projectId;
  const ShareScreen({super.key, required this.projectId});
  @override
  ConsumerState<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends ConsumerState<ShareScreen> {
  bool _generating = false, _sending = false;

  Project? get _project => ref.read(projectsProvider).valueOrNull
      ?.firstWhere((p) => p.id == widget.projectId, orElse: () => _empty);

  Future<void> _generateAndShare() async {
    setState(() => _generating = true);
    try {
      final project = await ref.read(projectsProvider.notifier).generateShareLink(widget.projectId);
      await _sendNotifications(project);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gallery shared with client!')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() { _generating = false; _sending = false; });
    }
  }

  Future<void> _sendNotifications(Project project) async {
    final photographer = ref.read(photographerProvider).valueOrNull;
    if (project.clientName == null) return;
    setState(() => _sending = true);
    try {
      // 1. Define your LIVE web gallery base URL here
      const String webBaseUrl = "https://premagic-48564.web.app/gallery";
      
      // 2. Generate the full clickable URL
      final String fullGalleryUrl = project.shareLink != null 
          ? "$webBaseUrl/${project.shareLink}" 
          : "";

      // 3. Send the full URL to the notification service
      await NotificationService.sendGallerySharedNotification(
        clientName: project.clientName!,
        clientPhone: project.clientPhone ?? '',
        clientEmail: project.clientEmail?.trim() ?? '',
        projectName: project.name,
        shareLink: fullGalleryUrl,
        sharePin:  project.sharePin ?? '',
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Notification sent successfully!'),
          backgroundColor: Colors.green,
        ));
      }
    } catch (e) { 
      print('🚨 NOTIFICATION ERROR: $e'); 
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to send: $e', style: const TextStyle(color: Colors.white)),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(projectsProvider);
    final project = projectsAsync.valueOrNull
        ?.firstWhere((p) => p.id == widget.projectId, orElse: () => _empty);

    final isShared = project?.isShared ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.shareWithClient)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.pagePadding),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (!isShared) ...[
            Center(
              child: Column(children: [
                const SizedBox(height: 24),
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: const Icon(Icons.send, size: 40, color: AppColors.primary),
                ),
                const SizedBox(height: 16),
                Text(AppStrings.shareWithClient, style: AppTextStyles.headingMedium),
                const SizedBox(height: 8),
                const Text(
                  'We\'ll generate a secure link + 6-digit PIN and send it to your client via WhatsApp and email.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ]),
            ),
            const SizedBox(height: 32),
            _ClientInfoRow(label: 'Name', value: project?.clientName ?? '—'),
            _ClientInfoRow(label: 'Phone', value: project?.clientPhone ?? '—'),
            _ClientInfoRow(label: 'Email', value: project?.clientEmail ?? '—'),
            const SizedBox(height: 32),
            AppButton(
              label: _sending ? 'Sending...' : AppStrings.shareWithClient,
              isLoading: _generating,
              onPressed: _generateAndShare,
              icon: Icons.send,
            ),
          ] else ...[
            // Already shared — show details
            _SharedDetailCard(project: project!),
            const SizedBox(height: 20),
            AppButton(
              label: 'Resend Notification',
              outlined: true,
              isLoading: _sending,
              onPressed: () => _sendNotifications(project),
              icon: Icons.refresh,
            ),
          ],
        ]),
      ),
    );
  }

  static final _empty = Project(
    id: '', photographerId: '', name: '', status: ProjectStatus.active,
    selectionLimit: 0, isDownloadDisabled: false, isBlocked: false,
    photoCount: 0, selectedCount: 0, createdAt: DateTime.now(), updatedAt: DateTime.now(),
  );
}

class _ClientInfoRow extends StatelessWidget {
  final String label, value;
  const _ClientInfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(children: [
      SizedBox(width: 60, child: Text(label, style: AppTextStyles.labelMedium)),
      const SizedBox(width: 12),
      Text(value, style: AppTextStyles.bodyMedium),
    ]),
  );
}

class _SharedDetailCard extends StatelessWidget {
  final Project project;
  const _SharedDetailCard({required this.project});

  @override
  Widget build(BuildContext context) {
    // Generate the full URL for the UI display
    final String fullGalleryUrl = project.shareLink != null 
        ? "https://premagic-48564.web.app/gallery/${project.shareLink}" 
        : "";

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.circular(AppConstants.borderRadius),
        border: Border.all(color: AppColors.primary.withOpacity(0.3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.check_circle, color: AppColors.primary),
          const SizedBox(width: 8),
          Text('Gallery Shared', style: AppTextStyles.headingSmall.copyWith(color: AppColors.primary)),
        ]),
        const SizedBox(height: 16),
        _CopyRow(label: 'Link', value: fullGalleryUrl), // <-- Show full URL
        const SizedBox(height: 8),
        _CopyRow(label: 'PIN', value: project.sharePin ?? ''),
      ]),
    );
  }
}

class _CopyRow extends StatelessWidget {
  final String label, value;
  const _CopyRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Row(children: [
    Text('$label: ', style: AppTextStyles.labelLarge),
    Expanded(child: Text(value, style: AppTextStyles.bodyMedium,
      overflow: TextOverflow.ellipsis)),
    IconButton(
      icon: const Icon(Icons.copy, size: 18),
      onPressed: () {
        Clipboard.setData(ClipboardData(text: value));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Copied!')));
      },
    ),
  ]);
}