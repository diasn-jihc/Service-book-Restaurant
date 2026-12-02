import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/photo_service.dart';
import '../utils/actions.dart';
import '../utils/localized_copy.dart';
import 'restaurant_image.dart';

const maxPhotos = 6;

/// Ряд фото с кнопкой «добавить» и удалением по крестику.
class PhotoPickerRow extends StatelessWidget {
  const PhotoPickerRow({
    super.key,
    required this.photos,
    required this.onChanged,
  });

  final List<String> photos;
  final void Function(List<String> photos) onChanged;

  Future<void> _add(BuildContext context) async {
    final service = context.read<PhotoService>();
    final path = await service.pickPhoto();
    if (!context.mounted) return;
    if (path == null) {
      showMessage(
        context,
        context.tr(
          'Фото не добавлено. Выбор фото доступен в мобильном приложении.',
          'Фото қосылмады. Фото таңдау мобильді қолданбада қолжетімді.',
        ),
      );
      return;
    }
    onChanged([...photos, path]);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 92,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (var i = 0; i < photos.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Stack(
                children: [
                  PhotoThumb(path: photos[i]),
                  Positioned(
                    top: 2,
                    right: 2,
                    child: IconButton(
                      tooltip: context.tr('Удалить фото', 'Фотосуретті жою'),
                      onPressed: () {
                        final copy = [...photos]..removeAt(i);
                        onChanged(copy);
                      },
                      style: IconButton.styleFrom(
                        minimumSize: const Size(28, 28),
                        maximumSize: const Size(28, 28),
                        padding: EdgeInsets.zero,
                        backgroundColor: Colors.black54,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.close, size: 16),
                    ),
                  ),
                ],
              ),
            ),
          if (photos.length < maxPhotos)
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _add(context),
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.black38),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.add_a_photo_outlined),
                    const SizedBox(height: 4),
                    Text(context.tr('Фото', 'Фото'),
                        style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
