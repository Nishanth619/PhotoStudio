import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class LoadingOverlay extends StatelessWidget {
  final bool isLoading;
  final Widget child;
  final String? message;

  const LoadingOverlay({
    super.key, required this.isLoading, required this.child, this.message,
  });

  @override
  Widget build(BuildContext context) => Stack(children: [
    child,
    if (isLoading) Positioned.fill(
      child: Container(
        color: AppColors.overlay,
        child: Center(child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.white),
            if (message != null) ...[
              const SizedBox(height: 16),
              Text(message!, style: const TextStyle(color: AppColors.white, fontSize: 14)),
            ]
          ],
        )),
      ),
    ),
  ]);
}
