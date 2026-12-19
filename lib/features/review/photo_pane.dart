import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/common.dart';

/// The pages of the copy: swipe between them, pinch to zoom, tap to enlarge.
class PhotoPane extends ConsumerStatefulWidget {
  const PhotoPane({super.key, required this.copyId});
  final String copyId;

  @override
  ConsumerState<PhotoPane> createState() => _PhotoPaneState();
}

class _PhotoPaneState extends ConsumerState<PhotoPane> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _enlarge(List<PagePhoto> photos) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _FullScreen(photos: photos, initial: _page),
    ),
  );

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.colors.surfaceContainerHighest,
    child: AsyncView(
      value: ref.watch(copyPagesProvider(widget.copyId)),
      onRetry: () => ref.invalidate(copyPagesProvider(widget.copyId)),
      builder: (photos) => photos.isEmpty
          ? Center(
              child: Text(
                'Copie enregistrée sans photo',
                style: context.text.bodySmall,
              ),
            )
          : Stack(
              fit: .expand,
              children: [
                PageView.builder(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemCount: photos.length,
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => _enlarge(photos),
                    child: SingleChildScrollView(
                      child: CopyPhoto(photos[i], number: i + 1),
                    ),
                  ),
                ),
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: Row(
                    spacing: 8,
                    children: [
                      if (photos.length > 1)
                        Pill('Page ${_page + 1} sur ${photos.length}'),
                      IconButton.filledTonal(
                        tooltip: 'Agrandir',
                        onPressed: () => _enlarge(photos),
                        icon: const Icon(Icons.zoom_out_map),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    ),
  );
}

class CopyPhoto extends ConsumerWidget {
  const CopyPhoto(this.photo, {super.key, required this.number});
  final PagePhoto photo;
  final int number;

  @override
  Widget build(BuildContext context, WidgetRef ref) => CachedNetworkImage(
    imageUrl: photo.url,
    // The link changes every time, the photo does not: no second download.
    cacheKey: photo.id,
    fit: .fitWidth,
    width: double.infinity,
    imageBuilder: (_, image) => Semantics(
      image: true,
      label: 'Photo de la page $number',
      child: Image(image: image, fit: .fitWidth, width: double.infinity),
    ),
    placeholder: (_, _) => const SizedBox(
      height: 220,
      child: Center(child: CircularProgressIndicator()),
    ),
    errorWidget: (_, _, _) => SizedBox(
      height: 180,
      child: Center(
        child: Text(
          'Photo indisponible sans réseau',
          style: context.text.bodySmall,
        ),
      ),
    ),
  );
}

class _FullScreen extends StatelessWidget {
  const _FullScreen({required this.photos, required this.initial});
  final List<PagePhoto> photos;
  final int initial;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
    ),
    // Pages one under the other: no conflict between swiping and zooming.
    body: InteractiveViewer(
      maxScale: 6,
      constrained: false,
      child: SizedBox(
        width: MediaQuery.sizeOf(context).width,
        child: Column(
          spacing: 8,
          children: [
            for (final (i, photo) in photos.indexed)
              CopyPhoto(photo, number: i + 1),
          ],
        ),
      ),
    ),
  );
}
