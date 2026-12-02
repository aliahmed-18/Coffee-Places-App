import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/app_theme.dart';
import 'common.dart';

/// Picks a photo from gallery or camera and returns its bytes.
/// Bytes are stored directly in Hive, so photos work on web & mobile.
Future<Uint8List?> pickPhoto(BuildContext context) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Add a photo', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          ListTile(
            leading: const Icon(Icons.photo_library_rounded, color: AppColors.coffee),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_rounded, color: AppColors.coffee),
            title: const Text('Take a photo'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
        ]),
      ),
    ),
  );
  if (source == null) return null;
  try {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1080,
      maxHeight: 1080,
      imageQuality: 75,
    );
    if (file == null) return null;
    return await file.readAsBytes();
  } catch (e) {
    if (context.mounted) {
      showSnack(context, 'Could not open the camera/gallery', icon: Icons.error_rounded, color: AppColors.berry);
    }
    return null;
  }
}

/// Opens a photo full-screen with pinch-to-zoom and a Hero animation.
void openPhoto(BuildContext context, Uint8List bytes, String heroTag) {
  Navigator.of(context).push(PageRouteBuilder(
    opaque: false,
    barrierColor: Colors.black87,
    pageBuilder: (_, _, _) => GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Hero(
            tag: heroTag,
            child: InteractiveViewer(child: Image.memory(bytes, fit: BoxFit.contain)),
          ),
        ),
      ),
    ),
    transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
  ));
}

/// Horizontal strip of photos. When [onAdd]/[onRemove] are given it
/// becomes an editor (used for cafe interior photos, favourite drinks,
/// review photos ...).
class PhotoStrip extends StatelessWidget {
  final List<Uint8List> photos;
  final VoidCallback? onAdd;
  final ValueChanged<int>? onRemove;
  final double size;
  final String heroPrefix;
  final String addLabel;

  const PhotoStrip({
    super.key,
    required this.photos,
    this.onAdd,
    this.onRemove,
    this.size = 96,
    required this.heroPrefix,
    this.addLabel = 'Add photo',
  });

  @override
  Widget build(BuildContext context) {
    final count = photos.length + (onAdd != null ? 1 : 0);
    return SizedBox(
      height: size,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: count,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          if (onAdd != null && i == photos.length) {
            return InkWell(
              onTap: onAdd,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: size,
                decoration: BoxDecoration(
                  color: AppColors.latte.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.caramel, width: 1.4),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.add_a_photo_rounded, color: AppColors.coffee),
                  const SizedBox(height: 6),
                  Text(addLabel,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.coffee)),
                ]),
              ),
            );
          }
          final tag = '$heroPrefix-$i';
          return FadeSlideIn(
            index: i,
            child: Stack(children: [
              GestureDetector(
                onTap: () => openPhoto(context, photos[i], tag),
                child: Hero(
                  tag: tag,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.memory(photos[i], width: size, height: size, fit: BoxFit.cover),
                  ),
                ),
              ),
              if (onRemove != null)
                Positioned(
                  top: 4,
                  right: 4,
                  child: InkWell(
                    onTap: () => onRemove!(i),
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                      child: const Icon(Icons.close_rounded, size: 16, color: Colors.white),
                    ),
                  ),
                ),
            ]),
          );
        },
      ),
    );
  }
}
