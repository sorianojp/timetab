import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart' show ImageSource;

import 'line_icon.dart';
import 'row_icon.dart';

/// Asks where the photo of the schedule comes from.
Future<ImageSource?> showPhotoSheet(BuildContext context) =>
    showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        final theme = Theme.of(context);
        Widget row(Glyph icon, String title, ImageSource source) => ListTile(
          leading: SoftIcon(icon, size: 44),
          title: Text(title),
          trailing: const LineIcon(Glyph.chevronRight, size: 20),
          onTap: () => Navigator.of(context).pop(source),
        );
        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Column(
                  spacing: 6,
                  children: [
                    Text('Scan a schedule', style: theme.textTheme.titleLarge),
                    Text(
                      'Use a clear photo of your class schedule or '
                      'registration form.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              row(Glyph.camera, 'Take a photo', ImageSource.camera),
              row(Glyph.image, 'Choose from gallery', ImageSource.gallery),
            ],
          ),
        );
      },
    );
