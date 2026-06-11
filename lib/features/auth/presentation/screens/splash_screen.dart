import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';

class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    backgroundColor: AppColors.primary,
    body: Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
            color: AppColors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(Icons.photo_camera, size: 48, color: AppColors.white),
        ),
        const SizedBox(height: 24),
        Text(AppStrings.appName,
          style: AppTextStyles.displayMedium.copyWith(color: AppColors.white)),
        const SizedBox(height: 8),
        Text(AppStrings.appTagline,
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.white.withOpacity(0.8))),
        const SizedBox(height: 48),
        const CircularProgressIndicator(color: AppColors.white),
      ]),
    ),
  );
}
