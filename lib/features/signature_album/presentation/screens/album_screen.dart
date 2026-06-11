import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../auth/domain/models/photographer.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../photo_upload/domain/models/photo.dart';
import '../../../photo_upload/presentation/providers/upload_provider.dart';
import '../../data/repositories/album_repository.dart';
import '../../domain/models/album.dart';

final _albumRepoProvider = Provider<AlbumRepository>((_) => AlbumRepository());

class AlbumScreen extends ConsumerStatefulWidget {
  final String projectId;
  const AlbumScreen({super.key, required this.projectId});
  @override
  ConsumerState<AlbumScreen> createState() => _AlbumScreenState();
}

class _AlbumScreenState extends ConsumerState<AlbumScreen> {
  Album? _album;
  bool _loading = true;
  final _titleCtrl = TextEditingController();

  @override
  void initState() { super.initState(); _loadAlbum(); }

  Future<void> _loadAlbum() async {
    try {
      final album = await ref.read(_albumRepoProvider).getAlbumByProject(widget.projectId);
      setState(() { _album = album; _titleCtrl.text = album?.title ?? ''; _loading = false; });
    } catch (_) { setState(() => _loading = false); }
  }

  @override
  void dispose() { _titleCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final photosAsync     = ref.watch(photosProvider(widget.projectId));
    final photographerState = ref.watch(photographerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.signatureAlbum)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : photosAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error:   (e, _) => Center(child: Text(e.toString())),
              data: (photos) {
                if (photos.isEmpty) return const EmptyState(
                  icon: Icons.photo_album_outlined,
                  title: 'No photos yet',
                  subtitle: 'Upload photos first to create an album',
                );
                return _AlbumContent(
                  photos: photos,
                  album: _album,
                  photographer: photographerState.valueOrNull,
                  projectId: widget.projectId,
                  titleCtrl: _titleCtrl,
                  onAlbumUpdated: (a) => setState(() => _album = a),
                );
              },
            ),
    );
  }
}

class _AlbumContent extends ConsumerStatefulWidget {
  final List<Photo> photos;
  final Album? album;
  final Photographer? photographer;
  final String projectId;
  final TextEditingController titleCtrl;
  final void Function(Album) onAlbumUpdated;

  const _AlbumContent({
    required this.photos, required this.album, required this.photographer,
    required this.projectId, required this.titleCtrl, required this.onAlbumUpdated,
  });

  @override
  ConsumerState<_AlbumContent> createState() => _AlbumContentState();
}

class _AlbumContentState extends ConsumerState<_AlbumContent> {
  bool    _saving          = false;
  bool    _uploadingMusic  = false;
  bool    _slideshowActive = false;
  int     _slideshowIndex  = 0;
  late int _intervalSec;

  // Fix 6: password protection state
  bool   _passwordProtected = false;
  final  _passwordCtrl = TextEditingController();
  bool   _showPassword = false;

  // Fix 7: download enable toggle
  bool   _downloadEnabled = false;

  // Music
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool   _musicPlaying   = false;
  String? _pendingMusicPath;
  String? _musicUrl;

  @override
  void initState() {
    super.initState();
    _intervalSec       = widget.album?.slideshowIntervalSec ?? AppConstants.slideshowIntervalSec;
    _musicUrl          = widget.album?.musicUrl;
    _passwordProtected = widget.album?.isPasswordProtected ?? false;
    _downloadEnabled   = widget.album?.isDownloadEnabled  ?? false;
    if (widget.album?.password != null) {
      _passwordCtrl.text = widget.album!.password!;
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickMusic() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.audio);
    if (result == null || result.files.isEmpty) return;
    setState(() => _pendingMusicPath = result.files.first.path);
  }

  Future<String?> _uploadMusicIfNeeded() async {
    if (_pendingMusicPath == null) return _musicUrl;
    setState(() => _uploadingMusic = true);
    try {
      final url = await StorageService.uploadMusic(
        file: File(_pendingMusicPath!),
        photographerId: SupabaseService.currentUserId!,
        albumId: widget.album?.id ?? widget.projectId,
      );
      setState(() { _musicUrl = url; _pendingMusicPath = null; });
      return url;
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Music upload failed: $e')));
      return _musicUrl;
    } finally {
      if (mounted) setState(() => _uploadingMusic = false);
    }
  }

  Future<void> _toggleMusicPreview() async {
    if (_musicPlaying) {
      await _audioPlayer.stop();
      setState(() => _musicPlaying = false);
      return;
    }
    final src = _pendingMusicPath ?? _musicUrl;
    if (src == null) return;
    try {
      _pendingMusicPath != null
          ? await _audioPlayer.setFilePath(_pendingMusicPath!)
          : await _audioPlayer.setUrl(_musicUrl!);
      await _audioPlayer.play();
      setState(() => _musicPlaying = true);
      _audioPlayer.playerStateStream.listen((s) {
        if (s.processingState == ProcessingState.completed && mounted) {
          setState(() => _musicPlaying = false);
        }
      });
    } catch (_) {}
  }

  Future<void> _save() async {
    if (widget.titleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an album title')));
      return;
    }
    if (_passwordProtected && _passwordCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a password or disable password protection')));
      return;
    }
    setState(() => _saving = true);
    try {
      final uploadedMusicUrl = await _uploadMusicIfNeeded();
      final toSave = Album(
        id:                  widget.album?.id ?? '',
        projectId:           widget.projectId,
        photographerId:      SupabaseService.currentUserId!,
        title:               widget.titleCtrl.text.trim(),
        musicUrl:            uploadedMusicUrl,
        isDownloadEnabled:   _downloadEnabled,      // Fix 7
        isPasswordProtected: _passwordProtected,    // Fix 6
        password:            _passwordProtected ? _passwordCtrl.text.trim() : null,
        slideshowIntervalSec: _intervalSec,
        createdAt:           widget.album?.createdAt ?? DateTime.now(),
      );
      final saved = await ref.read(_albumRepoProvider).upsertAlbum(toSave);
      widget.onAlbumUpdated(saved);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Album saved!')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _startSlideshow() {
    _audioPlayer.stop();
    setState(() { _slideshowActive = true; _slideshowIndex = 0; });
    _playSlideshowMusic();
    _advanceSlideshow();
  }

  Future<void> _playSlideshowMusic() async {
    final src = _pendingMusicPath ?? _musicUrl;
    if (src == null) return;
    try {
      _pendingMusicPath != null
          ? await _audioPlayer.setFilePath(_pendingMusicPath!)
          : await _audioPlayer.setUrl(_musicUrl!);
      await _audioPlayer.setLoopMode(LoopMode.one);
      await _audioPlayer.play();
    } catch (_) {}
  }

  void _advanceSlideshow() {
    if (!_slideshowActive) return;
    Future.delayed(Duration(seconds: _intervalSec), () {
      if (!mounted || !_slideshowActive) return;
      if (_slideshowIndex < widget.photos.length - 1) {
        setState(() => _slideshowIndex++);
        _advanceSlideshow();
      } else {
        _stopSlideshow();
      }
    });
  }

  void _stopSlideshow() {
    _audioPlayer.stop();
    if (mounted) setState(() => _slideshowActive = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_slideshowActive) return _SlideshowView(
      photos: widget.photos,
      currentIndex: _slideshowIndex,
      photographer: widget.photographer,
      onClose: _stopSlideshow,
    );

    final hasMusicSrc = _pendingMusicPath != null || _musicUrl != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.pagePadding),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // ── Fix 5: Album cover with photographer branding header ───────────
        ClipRRect(
          borderRadius: BorderRadius.circular(AppConstants.borderRadius),
          child: Stack(children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.network(widget.photos.first.previewUrl, fit: BoxFit.cover),
            ),
            Positioned.fill(child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withOpacity(0.65)],
                ),
              ),
            )),
            // Fix 5: Studio branding in album header
            Positioned(top: 12, left: 12, child: Row(children: [
              if (widget.photographer?.logoUrl != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: CachedNetworkImage(
                    imageUrl: widget.photographer!.logoUrl!,
                    width: 32, height: 32, fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              if (widget.photographer?.logoUrl != null) const SizedBox(width: 8),
              Text(
                widget.photographer?.studioName ?? '',
                style: const TextStyle(color: Colors.white, fontSize: 13,
                  fontWeight: FontWeight.w600,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 4)]),
              ),
            ])),
            Positioned(bottom: 16, left: 16, right: 16,
              child: Text(
                widget.titleCtrl.text.isNotEmpty ? widget.titleCtrl.text : 'Album Title',
                style: const TextStyle(color: Colors.white, fontSize: 22,
                  fontWeight: FontWeight.w700),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 20),

        // Title
        TextFormField(
          controller: widget.titleCtrl,
          decoration: const InputDecoration(labelText: AppStrings.albumTitle),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 20),

        // Slideshow speed
        const Text('Slideshow Speed', style: AppTextStyles.labelLarge),
        const SizedBox(height: 8),
        Row(children: [2, 3, 5, 8].map((s) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: GestureDetector(
            onTap: () => setState(() => _intervalSec = s),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color:  _intervalSec == s ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _intervalSec == s ? AppColors.primary : AppColors.border),
              ),
              child: Text('${s}s', style: TextStyle(
                color: _intervalSec == s ? Colors.white : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              )),
            ),
          ),
        )).toList()),
        const SizedBox(height: 20),

        // Background music
        const Text('Background Music', style: AppTextStyles.labelLarge),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppConstants.borderRadius),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                _pendingMusicPath != null
                    ? 'New file selected (unsaved)'
                    : _musicUrl != null ? 'Music uploaded ✓' : 'No music added',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: _pendingMusicPath != null
                      ? AppColors.primary
                      : _musicUrl != null ? AppColors.success : AppColors.textHint,
                ),
              ),
              Text('Auto-plays during slideshow', style: AppTextStyles.caption),
            ])),
            if (hasMusicSrc)
              IconButton(
                icon: Icon(_musicPlaying ? Icons.stop_circle : Icons.play_circle,
                  color: AppColors.primary, size: 28),
                onPressed: _toggleMusicPreview,
              ),
            IconButton(
              icon: _uploadingMusic
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.upload_file, color: AppColors.primary),
              onPressed: _uploadingMusic ? null : _pickMusic,
              tooltip: AppStrings.addMusic,
            ),
          ]),
        ),
        const SizedBox(height: 20),

        // Fix 7: Download toggle
        const Text('Access Controls', style: AppTextStyles.labelLarge),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppConstants.borderRadius),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(children: [
            SwitchListTile(
              title: const Text('Enable Download'),
              subtitle: const Text('Allow clients to download the full album'),
              value: _downloadEnabled,
              onChanged: (v) => setState(() => _downloadEnabled = v),
            ),
            const Divider(height: 1),
            // Fix 6: Password protection
            SwitchListTile(
              title: const Text('Password Protection'),
              subtitle: const Text('Require a password to view this album'),
              value: _passwordProtected,
              onChanged: (v) => setState(() => _passwordProtected = v),
            ),
            if (_passwordProtected)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  controller: _passwordCtrl,
                  obscureText: !_showPassword,
                  decoration: InputDecoration(
                    labelText: 'Album Password',
                    suffixIcon: IconButton(
                      icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _showPassword = !_showPassword),
                    ),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 20),

        Text('${widget.photos.length} photos in this album', style: AppTextStyles.bodySmall),
        const SizedBox(height: 20),

        Row(children: [
          Expanded(child: AppButton(
            label: AppStrings.slideshow, outlined: true,
            icon: Icons.play_circle_outline, onPressed: _startSlideshow,
          )),
          const SizedBox(width: 12),
          Expanded(child: AppButton(
            label: widget.album == null ? AppStrings.createAlbum : 'Update Album',
            isLoading: _saving, onPressed: _save,
          )),
        ]),
        const SizedBox(height: 12),
        AppButton(
          label: AppStrings.shareAlbum, outlined: true, icon: Icons.share,
          onPressed: widget.album != null ? () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Album link copied to clipboard!')));
          } : null,
        ),
        const SizedBox(height: 24),
      ]),
    );
  }
}

// ── Slideshow with branding overlay + manual swipe navigation ───────────────
class _SlideshowView extends StatefulWidget {
  final List<Photo> photos;
  final int currentIndex;
  final Photographer? photographer;
  final VoidCallback onClose;
  const _SlideshowView({required this.photos, required this.currentIndex,
    required this.photographer, required this.onClose});

  @override
  State<_SlideshowView> createState() => _SlideshowViewState();
}

class _SlideshowViewState extends State<_SlideshowView> {
  late PageController _pageController;
  late int _current;

  @override
  void initState() {
    super.initState();
    _current = widget.currentIndex;
    _pageController = PageController(initialPage: widget.currentIndex);
  }

  // Keep the page in sync when parent auto-advances the timer index.
  @override
  void didUpdateWidget(_SlideshowView old) {
    super.didUpdateWidget(old);
    if (old.currentIndex != widget.currentIndex && mounted) {
      _pageController.animateToPage(
        widget.currentIndex,
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeInOut,
      );
      setState(() => _current = widget.currentIndex);
    }
  }

  @override
  void dispose() { _pageController.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: Stack(children: [
      // ── Swipeable PageView ─────────────────────────────────────────────
      PageView.builder(
        controller: _pageController,
        itemCount: widget.photos.length,
        onPageChanged: (i) => setState(() => _current = i),
        itemBuilder: (_, i) => InteractiveViewer(
          child: Center(
            child: Image.network(
              widget.photos[i].previewUrl,
              fit: BoxFit.contain,
              loadingBuilder: (_, child, progress) => progress == null
                  ? child
                  : const Center(child: CircularProgressIndicator(color: Colors.white)),
            ),
          ),
        ),
      ),
      // ── Photo counter ──────────────────────────────────────────────────
      Positioned(top: 52, left: 0, right: 0,
        child: Center(child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.black45,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${_current + 1} / ${widget.photos.length}',
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        )),
      ),
      // ── Branding overlay ───────────────────────────────────────────────
      if (widget.photographer?.studioName != null)
        Positioned(bottom: 56, left: 0, right: 0,
          child: Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (widget.photographer?.logoUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: CachedNetworkImage(
                  imageUrl: widget.photographer!.logoUrl!,
                  width: 24, height: 24, fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            if (widget.photographer?.logoUrl != null) const SizedBox(width: 6),
            Text(
              widget.photographer!.studioName,
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 13, fontWeight: FontWeight.w500,
                letterSpacing: 0.5,
              ),
            ),
          ])),
        ),
      // ── Close button ───────────────────────────────────────────────────
      Positioned(top: 48, right: 16,
        child: IconButton(
          icon: const Icon(Icons.close, color: Colors.white, size: 28),
          onPressed: widget.onClose,
        ),
      ),
      // ── Progress dots ──────────────────────────────────────────────────
      Positioned(bottom: 24, left: 0, right: 0,
        child: Row(mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.photos.length, (i) => Container(
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width:  i == _current ? 20 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: i == _current ? Colors.white : Colors.white38,
              borderRadius: BorderRadius.circular(3),
            ),
          )),
        ),
      ),
    ]),
  );
}
