class AppConstants {
  AppConstants._();

  // Dimensions
  static const double buttonHeight      = 48.0;
  static const double inputHeight       = 56.0;
  static const double borderRadius      = 12.0;
  static const double borderRadiusSm    = 8.0;
  static const double borderRadiusLg    = 16.0;
  static const double cardElevation     = 2.0;
  static const double pagePadding       = 16.0;
  static const double sectionSpacing    = 24.0;

  // Photo grid
  static const int gridCrossAxisCount   = 3;
  static const double gridSpacing       = 2.0;
  static const double thumbnailSize     = 400.0;
  static const double previewMaxWidth   = 1200.0;
  static const int thumbQuality         = 70;
  static const int previewQuality       = 80;

  // Slideshow
  static const int slideshowIntervalSec = 3;

  // Share
  static const int sharePinLength       = 6;
  static const int shareLinkExpiryMonths = 6;

  // Upload
  static const int maxConcurrentUploads  = 3;
  static const int uploadRetryAttempts   = 3;
  /// Max frequency at which upload progress is forwarded to the UI.
  /// Keeps the progress bar smooth without overwhelming the render thread.
  static const int progressThrottleMs    = 200;

  // Gallery pagination
  /// Number of photos fetched per page in the client gallery.
  static const int galleryPageSize      = 50;
  /// How many items from the bottom of the current page triggers the next fetch.
  static const int galleryPrefetchLeadPx = 600; // pixels before end
  /// Decoded bitmap size for grid thumbnails (bitmap downsampling).
  static const int thumbDecodeSizePx    = 220;

  // Storage paths (shared between Supabase and B2 to keep URL structure consistent)
  static const String originalsPath     = 'originals';
  static const String previewsPath      = 'previews';
  static const String thumbsPath        = 'thumbs';

  /// @deprecated Photos now stored in Backblaze B2 — this bucket is no longer used for photos.
  static const String photosBucket      = 'photos';
  static const String logosBucket       = 'logos';   // still on Supabase Storage
  static const String musicBucket       = 'music';   // still on Supabase Storage

  // Cloudflare CDN (used by B2StorageService to build delivery URLs)
  static const String cfWorkerUrlEnvKey = 'CLOUDFLARE_WORKER_URL';

  // Hive boxes
  static const String projectsBox       = 'projects_box';
  static const String photosBox         = 'photos_box';
  static const String settingsBox       = 'settings_box';

  // Secure storage keys
  static const String pinSessionKey     = 'client_pin_session';

  // Supabase table names
  static const String photographersTable = 'photographers';
  static const String projectsTable      = 'projects';
  static const String foldersTable       = 'folders';
  static const String photosTable        = 'photos';
  static const String selectionsTable    = 'selections';

  // Supabase function names
  static const String generateShareLinkFn = 'generate-share-link';
  static const String sendNotificationFn  = 'send-notification';
  static const String verifyPinFn         = 'verify_share_pin';
}
