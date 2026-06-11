import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photographer = ref.watch(photographerProvider).valueOrNull;
    final firstName = (photographer?.fullName ?? 'Photographer').split(' ').first;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Compact header ─────────────────────────────────────────
            _CompactHeader(firstName: firstName,
                studioName: photographer?.studioName ?? ''),
            // ── Module grid ────────────────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(children: [
                  _ModuleCard(
                    icon: Icons.photo_library_rounded,
                    title: 'Photo Upload & Selection',
                    subtitle: 'Upload, organise & let clients choose favourites.',
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0F6E56), Color(0xFF1A8F70)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                    badge: 'CORE',
                    badgeColor: Colors.white24,
                    onTap: () => context.go('/projects'),
                  ),
                  const SizedBox(height: 12),
                  _ModuleCard(
                    icon: Icons.request_quote_rounded,
                    title: 'Quotation',
                    subtitle: 'Build & send professional shoot quotes to clients.',
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1565C0), Color(0xFF1976D2)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                    badge: 'NEW',
                    badgeColor: Colors.orangeAccent,
                    onTap: () => context.push('/quotation'),
                  ),
                  // Future modules go here
                  const SizedBox(height: 12),
                  _ComingSoonCard(),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Compact header ───────────────────────────────────────────────────────────
class _CompactHeader extends StatelessWidget {
  final String firstName;
  final String studioName;
  const _CompactHeader({required this.firstName, required this.studioName});

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFF0A4F3E), Color(0xFF0F6E56)],
        begin: Alignment.topLeft, end: Alignment.bottomRight,
      ),
    ),
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
    child: Row(children: [
      Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 22),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(studioName.isNotEmpty ? studioName : 'Studio Dashboard',
          style: const TextStyle(color: Colors.white, fontSize: 15,
              fontWeight: FontWeight.w700)),
        Text('Welcome back, $firstName',
          style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 12)),
      ])),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Text('Modules', style: TextStyle(color: Colors.white, fontSize: 11)),
      ),
    ]),
  );
}

// ─── Module card ──────────────────────────────────────────────────────────────
class _ModuleCard extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final LinearGradient gradient;
  final String badge;
  final Color badgeColor;
  final VoidCallback onTap;
  const _ModuleCard({required this.icon, required this.title, required this.subtitle,
    required this.gradient, required this.badge, required this.badgeColor, required this.onTap});
  @override
  State<_ModuleCard> createState() => _ModuleCardState();
}

class _ModuleCardState extends State<_ModuleCard> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 100), lowerBound: 0, upperBound: 0.03);
    _scale = Tween<double>(begin: 1.0, end: 0.97).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }
  @override void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTapDown:   (_) => _ctrl.forward(),
    onTapUp:     (_) { _ctrl.reverse(); widget.onTap(); },
    onTapCancel: ()  => _ctrl.reverse(),
    child: ScaleTransition(scale: _scale, child: Container(
      decoration: BoxDecoration(
        gradient: widget.gradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(
          color: widget.gradient.colors.first.withOpacity(0.30),
          blurRadius: 12, offset: const Offset(0, 5),
        )],
      ),
      padding: const EdgeInsets.all(16),
      child: Row(children: [
        Container(
          width: 48, height: 48,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.18),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(widget.icon, color: Colors.white, size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(widget.title,
              style: const TextStyle(color: Colors.white, fontSize: 15,
                  fontWeight: FontWeight.w700))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: widget.badgeColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(widget.badge,
                style: const TextStyle(color: Colors.white, fontSize: 9,
                    fontWeight: FontWeight.w700, letterSpacing: 1)),
            ),
          ]),
          const SizedBox(height: 4),
          Text(widget.subtitle,
            style: TextStyle(color: Colors.white.withOpacity(0.80), fontSize: 12)),
        ])),
        const SizedBox(width: 8),
        Icon(Icons.arrow_forward_ios_rounded,
            color: Colors.white.withOpacity(0.7), size: 16),
      ]),
    )),
  );
}

// ─── Coming soon placeholder ──────────────────────────────────────────────────
class _ComingSoonCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    padding: const EdgeInsets.all(16),
    child: Row(children: [
      Container(
        width: 48, height: 48,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.add_rounded, color: AppColors.textHint, size: 24),
      ),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('More Coming Soon',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
        const SizedBox(height: 3),
        Text('More modules will be added here.',
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.textHint)),
      ])),
    ]),
  );
}
