import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';

/// Shows a photo from this phone (a file path) or from the server (a link).
class AppPhoto extends StatelessWidget {
  const AppPhoto(this.path, {super.key, required this.size});
  final String path;
  final double size;

  @override
  Widget build(BuildContext context) {
    Widget onError(BuildContext _, Object _, StackTrace? _) => Container(
          width: size,
          height: size,
          color: AppColors.background,
          child: const Icon(Icons.broken_image_outlined,
              color: AppColors.textMuted),
        );
    return path.startsWith('https://') || path.startsWith('http://')
        ? Image.network(path,
            width: size, height: size, fit: BoxFit.cover, errorBuilder: onError)
        : Image.file(File(path),
            width: size, height: size, fit: BoxFit.cover, errorBuilder: onError);
  }
}
