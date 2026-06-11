class AppStrings {
  AppStrings._();

  // App
  static const String appName = 'PhotoStudio';
  static const String appTagline = 'Your photography workflow, simplified.';

  // Auth
  static const String login           = 'Log In';
  static const String register        = 'Create Account';
  static const String logout          = 'Log Out';
  static const String forgotPassword  = 'Forgot Password?';
  static const String resetPassword   = 'Reset Password';
  static const String email           = 'Email';
  static const String password        = 'Password';
  static const String fullName        = 'Full Name';
  static const String studioName      = 'Studio Name';
  static const String phone           = 'Phone Number';
  static const String whatsapp        = 'WhatsApp Number';
  static const String sendResetLink   = 'Send Reset Link';
  static const String alreadyHaveAccount = 'Already have an account? Log in';
  static const String dontHaveAccount    = "Don't have an account? Register";

  // Projects
  static const String projects        = 'Projects';
  static const String newProject      = 'New Project';
  static const String projectName     = 'Project Name';
  static const String shootDate       = 'Shoot Date';
  static const String clientName      = 'Client Name';
  static const String clientPhone     = 'Client Phone';
  static const String clientEmail     = 'Client Email';
  static const String selectionLimit  = 'Selection Limit (0 = unlimited)';
  static const String createProject   = 'Create Project';
  static const String archiveProject  = 'Archive Project';
  static const String duplicateProject = 'Duplicate Project';
  static const String noProjects      = 'No projects yet';
  static const String noProjectsHint  = 'Create your first project to get started';
  static const String photos          = 'Photos';
  static const String share           = 'Share';
  static const String settings        = 'Settings';

  // Status
  static const String active    = 'Active';
  static const String shared    = 'Shared';
  static const String completed = 'Completed';
  static const String archived  = 'Archived';

  // Upload
  static const String uploadPhotos    = 'Upload Photos';
  static const String selectFolder    = 'Select Folder';
  static const String uploading       = 'Uploading...';
  static const String uploadComplete  = 'Upload Complete';
  static const String retryUpload     = 'Retry';
  static const String bulkDelete      = 'Delete Selected';
  static const String addFolder       = 'Add Folder';
  static const String folderName      = 'Folder Name';
  static const String noPhotos        = 'No photos yet';
  static const String noPhotosHint    = 'Upload photos to get started';

  // Selection
  static const String shareWithClient    = 'Share with Client';
  static const String clientGallery      = 'Your Gallery';
  static const String enterPin           = 'Enter your PIN';
  static const String pinHint            = 'Enter the 6-digit PIN from your invitation';
  static const String verifyPin          = 'View My Photos';
  static const String selectFavorites    = 'Select your favorites';
  static const String submitSelection    = 'Submit Selection';
  static const String selectionSubmitted = 'Selection Submitted!';
  static const String markImportant      = 'Mark Important';
  static const String disableDownload    = 'Disable Download';
  static const String blockAlbum         = 'Block Album Access';
  static const String downloadFilenames  = 'Download Filenames (CSV)';
  static const String downloadZip        = 'Download Selected as ZIP';
  static const String allSelected        = 'All Selected';
  static const String importantPhotos    = 'Important';
  static const String invalidPin         = 'Invalid PIN. Please try again.';
  static const String galleryBlocked     = 'This gallery is no longer accessible.';
  static const String galleryExpired     = 'This gallery link has expired.';

  // Album
  static const String signatureAlbum  = 'Signature Album';
  static const String createAlbum     = 'Create Album';
  static const String albumTitle      = 'Album Title';
  static const String slideshow       = 'Slideshow';
  static const String addMusic        = 'Add Background Music';
  static const String previewAlbum    = 'Preview Album';
  static const String shareAlbum      = 'Share Album';

  // Profile
  static const String profile         = 'Profile';
  static const String editProfile     = 'Edit Profile';
  static const String saveChanges     = 'Save Changes';
  static const String subdomain       = 'Custom Subdomain';
  static const String studioLogo      = 'Studio Logo';
  static const String uploadLogo      = 'Upload Logo';

  // Notifications
  static const String notificationTitle  = 'PhotoStudio';

  // Errors
  static const String genericError     = 'Something went wrong. Please try again.';
  static const String networkError     = 'No internet connection. Please check your network.';
  static const String sessionExpired   = 'Your session has expired. Please log in again.';
  static const String uploadFailed     = 'Upload failed. Tap to retry.';
  static const String invalidEmail     = 'Please enter a valid email address.';
  static const String passwordTooShort = 'Password must be at least 8 characters.';
  static const String fieldRequired    = 'This field is required.';

  // Confirmations
  static const String confirm              = 'Confirm';
  static const String cancel              = 'Cancel';
  static const String delete              = 'Delete';
  static const String yes                 = 'Yes';
  static const String no                  = 'No';
  static const String confirmDelete       = 'Delete selected photos?';
  static const String confirmArchive      = 'Archive this project? Photos will be removed from storage.';
  static const String confirmBlockAlbum   = 'Block client access to this gallery?';
  static const String confirmSubmitSelection = 'Submit your photo selection? You cannot change it after submitting.';

  // Empty states
  static const String noSelections       = 'No photos selected yet';
  static const String clientHasntSelected = 'Client has not submitted their selection yet.';
}
