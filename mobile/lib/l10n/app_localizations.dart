import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr')
  ];

  /// The title of the application
  ///
  /// In en, this message translates to:
  /// **'CrazyReal'**
  String get appTitle;

  /// Home tab label
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// Friends tab label
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get friends;

  /// New post tab label
  ///
  /// In en, this message translates to:
  /// **'New Post'**
  String get newPost;

  /// Settings tab label
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @reportPostTitle.
  ///
  /// In en, this message translates to:
  /// **'Report this post?'**
  String get reportPostTitle;

  /// No description provided for @reportPostBody.
  ///
  /// In en, this message translates to:
  /// **'This report will be reviewed by the moderation team.'**
  String get reportPostBody;

  /// No description provided for @reportPostAction.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get reportPostAction;

  /// No description provided for @reportPostSuccess.
  ///
  /// In en, this message translates to:
  /// **'Post reported'**
  String get reportPostSuccess;

  /// Account tab label
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @adminReportedPostsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reported posts'**
  String get adminReportedPostsTitle;

  /// No description provided for @adminReportedPostsDesc.
  ///
  /// In en, this message translates to:
  /// **'Review and moderate reported posts'**
  String get adminReportedPostsDesc;

  /// No description provided for @adminModerationTitle.
  ///
  /// In en, this message translates to:
  /// **'Moderation'**
  String get adminModerationTitle;

  /// No description provided for @adminReportedUsersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reported users'**
  String get adminReportedUsersTitle;

  /// No description provided for @adminReportedUsersDesc.
  ///
  /// In en, this message translates to:
  /// **'Review users by total reports'**
  String get adminReportedUsersDesc;

  /// No description provided for @adminReportedUsersLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load reported users.'**
  String get adminReportedUsersLoadError;

  /// No description provided for @adminNoReportedUsers.
  ///
  /// In en, this message translates to:
  /// **'No reported users'**
  String get adminNoReportedUsers;

  /// No description provided for @adminTotalReports.
  ///
  /// In en, this message translates to:
  /// **'{count} total report(s)'**
  String adminTotalReports(int count);

  /// No description provided for @adminBanUserTitle.
  ///
  /// In en, this message translates to:
  /// **'Ban this user'**
  String get adminBanUserTitle;

  /// No description provided for @adminBanReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get adminBanReasonLabel;

  /// No description provided for @adminBanAction.
  ///
  /// In en, this message translates to:
  /// **'Ban'**
  String get adminBanAction;

  /// No description provided for @adminUnbanAction.
  ///
  /// In en, this message translates to:
  /// **'Unban'**
  String get adminUnbanAction;

  /// No description provided for @adminReportedPostsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load reported posts.'**
  String get adminReportedPostsLoadError;

  /// No description provided for @adminNoReportedPosts.
  ///
  /// In en, this message translates to:
  /// **'No reported posts'**
  String get adminNoReportedPosts;

  /// No description provided for @adminReportCount.
  ///
  /// In en, this message translates to:
  /// **'{count} report(s)'**
  String adminReportCount(int count);

  /// No description provided for @accountBannedTitle.
  ///
  /// In en, this message translates to:
  /// **'Account banned'**
  String get accountBannedTitle;

  /// No description provided for @accountBannedMessage.
  ///
  /// In en, this message translates to:
  /// **'You cannot access CrazyReal because your account has been banned.'**
  String get accountBannedMessage;

  /// No description provided for @accountBannedReason.
  ///
  /// In en, this message translates to:
  /// **'You cannot access CrazyReal.\n\nReason: {reason}'**
  String accountBannedReason(String reason);

  /// No description provided for @adminGhosted.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get adminGhosted;

  /// No description provided for @adminRestorePost.
  ///
  /// In en, this message translates to:
  /// **'Restore post'**
  String get adminRestorePost;

  /// No description provided for @adminDeletePostTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this post?'**
  String get adminDeletePostTitle;

  /// No description provided for @adminDeletePostBody.
  ///
  /// In en, this message translates to:
  /// **'This action is irreversible.'**
  String get adminDeletePostBody;

  /// Title for current challenge section
  ///
  /// In en, this message translates to:
  /// **'Current Challenge'**
  String get currentChallenge;

  /// Button to take a photo
  ///
  /// In en, this message translates to:
  /// **'Take Photo'**
  String get takePhoto;

  /// Button to upload a photo
  ///
  /// In en, this message translates to:
  /// **'Upload Photo'**
  String get uploadPhoto;

  /// Loading message
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// Generic error message
  ///
  /// In en, this message translates to:
  /// **'An error occurred'**
  String get error;

  /// Success message
  ///
  /// In en, this message translates to:
  /// **'Success!'**
  String get success;

  /// Cancel button
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Save button
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// Delete button
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// Edit button
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// Profile label
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// Title of the email verification banner
  ///
  /// In en, this message translates to:
  /// **'Verify your email'**
  String get emailNotVerifiedTitle;

  /// Body of the email verification banner
  ///
  /// In en, this message translates to:
  /// **'We sent a confirmation link to your email address. Verify it to secure your account.'**
  String get emailNotVerifiedMessage;

  /// Button that resends the verification email
  ///
  /// In en, this message translates to:
  /// **'Resend email'**
  String get resendVerificationEmail;

  /// Confirmation shown after resending the verification email
  ///
  /// In en, this message translates to:
  /// **'Verification email sent. Check your inbox.'**
  String get verificationEmailSent;

  /// Refresh button label
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// Message shown after profile update
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get profileUpdated;

  /// Profile photo section title
  ///
  /// In en, this message translates to:
  /// **'Profile photo'**
  String get profilePhoto;

  /// Button to change profile photo
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get changePhoto;

  /// Title for avatar picker
  ///
  /// In en, this message translates to:
  /// **'Choose an avatar'**
  String get chooseAvatar;

  /// Label for base avatar options
  ///
  /// In en, this message translates to:
  /// **'Base avatars'**
  String get baseAvatars;

  /// Reset the profile photo to the default letter avatar
  ///
  /// In en, this message translates to:
  /// **'Use my letter'**
  String get useLetterAvatar;

  /// Action to pick a custom photo
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseFromGallery;

  /// Action to remove a custom photo
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// Logout button
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// Login button
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// Email field label
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// Password field label
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// Username field label
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// Welcome message on home screen
  ///
  /// In en, this message translates to:
  /// **'Welcome to CrazyReal!'**
  String get welcomeMessage;

  /// Message when there are no posts
  ///
  /// In en, this message translates to:
  /// **'No posts yet'**
  String get noPostsYet;

  /// Success message after photo upload
  ///
  /// In en, this message translates to:
  /// **'Photo uploaded successfully!'**
  String get photoUploadSuccess;

  /// Error message when photo upload fails
  ///
  /// In en, this message translates to:
  /// **'Failed to upload photo'**
  String get photoUploadError;

  /// Message when camera permission is needed
  ///
  /// In en, this message translates to:
  /// **'Camera permission is required'**
  String get cameraPermissionRequired;

  /// Button to retry upload
  ///
  /// In en, this message translates to:
  /// **'Retry Upload'**
  String get retryUpload;

  /// Label for language selection
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get selectLanguage;

  /// English language option
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// French language option
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get french;

  /// Friend page title
  ///
  /// In en, this message translates to:
  /// **'Friend Page'**
  String get friendPage;

  /// Friend page content
  ///
  /// In en, this message translates to:
  /// **'This is the friend page'**
  String get thisFriendPage;

  /// Setting page title
  ///
  /// In en, this message translates to:
  /// **'Setting Page'**
  String get settingPage;

  /// Setting page content
  ///
  /// In en, this message translates to:
  /// **'This is the setting page'**
  String get thisSettingPage;

  /// Account page title
  ///
  /// In en, this message translates to:
  /// **'Account Page'**
  String get accountPage;

  /// Account page content
  ///
  /// In en, this message translates to:
  /// **'This is the account page'**
  String get thisAccountPage;

  /// Loading challenge message
  ///
  /// In en, this message translates to:
  /// **'Loading challenge...'**
  String get loadingChallenge;

  /// Message when only one camera is available
  ///
  /// In en, this message translates to:
  /// **'Only one camera available'**
  String get onlyOneCamera;

  /// Camera not available message
  ///
  /// In en, this message translates to:
  /// **'Camera not available!'**
  String get cameraNotAvailable;

  /// Title of the preview dialog before publishing
  ///
  /// In en, this message translates to:
  /// **'Review your capture'**
  String get previewMedia;

  /// Button to publish the capture
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get publishMedia;

  /// Button to retake the capture
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get retakeMedia;

  /// Error shown when a challenge was already completed
  ///
  /// In en, this message translates to:
  /// **'You have already completed this challenge.'**
  String get challengeAlreadyCompleted;

  /// Success message when photo is sent
  ///
  /// In en, this message translates to:
  /// **'Photo sent to your Feed!'**
  String get photoSentToFeed;

  /// Confirmation message when the photo link is copied to the clipboard
  ///
  /// In en, this message translates to:
  /// **'Photo link copied!'**
  String get photoLinkCopied;

  /// Error message when photo send fails
  ///
  /// In en, this message translates to:
  /// **'❌ Error sending photo'**
  String get errorSendingPhoto;

  /// Photo capture mode
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get captureModePhoto;

  /// Video capture mode
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get captureModeVideo;

  /// Success message when video is sent
  ///
  /// In en, this message translates to:
  /// **'Video sent to your Feed!'**
  String get videoSentToFeed;

  /// Error message when sending video fails
  ///
  /// In en, this message translates to:
  /// **'❌ Error sending video'**
  String get errorSendingVideo;

  /// Video recording in progress indicator
  ///
  /// In en, this message translates to:
  /// **'Recording...'**
  String get recordingVideo;

  /// Message asking to login
  ///
  /// In en, this message translates to:
  /// **'🔒 Please login first'**
  String get pleaseLoginFirst;

  /// Message when camera is not available on platform
  ///
  /// In en, this message translates to:
  /// **'📱 Camera available only on iOS/Android'**
  String get cameraOnlyMobile;

  /// Server error message
  ///
  /// In en, this message translates to:
  /// **'Server error: {code}'**
  String serverError(String code);

  /// Connection error message
  ///
  /// In en, this message translates to:
  /// **'Connection error: {error}'**
  String connectionError(String error);

  /// Error loading images message
  ///
  /// In en, this message translates to:
  /// **'Error loading images'**
  String get loadingImagesError;

  /// Register button
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get register;

  /// Confirm password field label
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPassword;

  /// Validation message for username
  ///
  /// In en, this message translates to:
  /// **'Please enter a username'**
  String get pleaseEnterUsername;

  /// Validation message for a username with forbidden characters
  ///
  /// In en, this message translates to:
  /// **'Username: 3 to 24 letters, digits, _ or . (no spaces or accents)'**
  String get usernameInvalid;

  /// Validation message for a password over the 72-character limit
  ///
  /// In en, this message translates to:
  /// **'Password must be at most 72 characters'**
  String get passwordTooLong;

  /// Validation message for short username
  ///
  /// In en, this message translates to:
  /// **'Username must be at least 3 characters'**
  String get usernameTooShort;

  /// Validation message for email
  ///
  /// In en, this message translates to:
  /// **'Please enter your email'**
  String get pleaseEnterEmail;

  /// Validation message for invalid email
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email'**
  String get pleaseEnterValidEmail;

  /// Validation message for password
  ///
  /// In en, this message translates to:
  /// **'Please enter a password'**
  String get pleaseEnterPassword;

  /// Validation message for short password
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters'**
  String get passwordTooShort;

  /// Validation message for confirm password
  ///
  /// In en, this message translates to:
  /// **'Please confirm your password'**
  String get pleaseConfirmPassword;

  /// Validation message for mismatched passwords
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDoNotMatch;

  /// Link to login from register page
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Login'**
  String get alreadyHaveAccount;

  /// Link to register from login page
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? Register'**
  String get dontHaveAccount;

  /// Label for username in profile
  ///
  /// In en, this message translates to:
  /// **'Username: '**
  String get usernameLabel;

  /// Label for email in profile
  ///
  /// In en, this message translates to:
  /// **'Email: '**
  String get emailLabel;

  /// Message to prompt login or register
  ///
  /// In en, this message translates to:
  /// **'Please login or register to continue'**
  String get pleaseLoginOrRegister;

  /// Message shown when a friend request is accepted
  ///
  /// In en, this message translates to:
  /// **'Request accepted!'**
  String get friendRequestAccepted;

  /// Dialog title to add a friend
  ///
  /// In en, this message translates to:
  /// **'Add a friend'**
  String get addFriend;

  /// Username field label in add friend dialog
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get friendUsernameLabel;

  /// Username field hint in add friend dialog
  ///
  /// In en, this message translates to:
  /// **'e.g. johndoe'**
  String get friendUsernameHint;

  /// Button to send an action
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// Message shown when a friend request is sent
  ///
  /// In en, this message translates to:
  /// **'Request sent to {username}!'**
  String friendRequestSent(String username);

  /// Error message for an invalid friend request
  ///
  /// In en, this message translates to:
  /// **'Error: User not found or request already exists.'**
  String get friendRequestError;

  /// Hint in the add-friend search field
  ///
  /// In en, this message translates to:
  /// **'Search by username'**
  String get searchUsersHint;

  /// Badge for a public account
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get accountPublic;

  /// Badge for a private account
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get accountPrivate;

  /// Shown when a username search returns nothing
  ///
  /// In en, this message translates to:
  /// **'No user found'**
  String get noUsersFound;

  /// Short label shown after a friend request was sent
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get requestSentShort;

  /// Title and tab label for friend list
  ///
  /// In en, this message translates to:
  /// **'My Friends'**
  String get myFriends;

  /// Tab label for friend requests
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get requests;

  /// Message shown when friend list is empty
  ///
  /// In en, this message translates to:
  /// **'You don\'t have any friends yet.'**
  String get noFriendsYet;

  /// Message shown when there are no pending requests
  ///
  /// In en, this message translates to:
  /// **'No pending requests.'**
  String get noPendingRequests;

  /// Subtitle displayed for incoming friend requests
  ///
  /// In en, this message translates to:
  /// **'Wants to be your friend'**
  String get wantsToBeYourFriend;

  /// Button to reject an incoming friend request
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get rejectRequest;

  /// Message shown when a friend request is rejected
  ///
  /// In en, this message translates to:
  /// **'Request rejected.'**
  String get friendRequestRejected;

  /// Label for the floating action button to create a group
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get group;

  /// Displayed when username is missing
  ///
  /// In en, this message translates to:
  /// **'Unknown user'**
  String get unknownUser;

  /// Feed error message
  ///
  /// In en, this message translates to:
  /// **'Could not load the feed.'**
  String get feedLoadError;

  /// Button to reload the feed
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get feedRetry;

  /// Feed refresh button tooltip
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get feedRefresh;

  /// Feed filter for recent challenges
  ///
  /// In en, this message translates to:
  /// **'All recent challenges'**
  String get feedAllChallenges;

  /// Global challenge category
  ///
  /// In en, this message translates to:
  /// **'Global'**
  String get feedGlobalChallenge;

  /// Friend challenge category
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get feedFriendChallenge;

  /// Tooltip for opening the challenge idea box
  ///
  /// In en, this message translates to:
  /// **'Suggest a challenge'**
  String get challengeIdeaOpen;

  /// Challenge idea box title
  ///
  /// In en, this message translates to:
  /// **'Idea box'**
  String get challengeIdeaTitle;

  /// Description shown in the challenge idea box
  ///
  /// In en, this message translates to:
  /// **'Have an idea for a challenge? Share it with the team.'**
  String get challengeIdeaDescription;

  /// Placeholder for the challenge idea field
  ///
  /// In en, this message translates to:
  /// **'My challenge idea...'**
  String get challengeIdeaHint;

  /// Button to submit a challenge idea
  ///
  /// In en, this message translates to:
  /// **'Send idea'**
  String get challengeIdeaSend;

  /// Confirmation after submitting a challenge idea
  ///
  /// In en, this message translates to:
  /// **'Thanks for your idea!'**
  String get challengeIdeaSuccess;

  /// Error after submitting a challenge idea
  ///
  /// In en, this message translates to:
  /// **'Could not send your idea.'**
  String get challengeIdeaError;

  /// CTA button when feed is empty
  ///
  /// In en, this message translates to:
  /// **'Publish a photo'**
  String get publishFirstPost;

  /// Subtitle when feed is empty
  ///
  /// In en, this message translates to:
  /// **'Answer the current challenge to fill your feed.'**
  String get publishFirstPostHint;

  /// Relative time for a very recent post
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get feedJustNow;

  /// Relative time in minutes
  ///
  /// In en, this message translates to:
  /// **'{minutes} min ago'**
  String timeAgoMinutes(int minutes);

  /// Relative time in hours
  ///
  /// In en, this message translates to:
  /// **'{hours} h ago'**
  String timeAgoHours(int hours);

  /// Relative time in days
  ///
  /// In en, this message translates to:
  /// **'{days} d ago'**
  String timeAgoDays(int days);

  /// Title for friend request notification
  ///
  /// In en, this message translates to:
  /// **'Friend Request'**
  String get notificationFriendRequestTitle;

  /// Body for friend request notification
  ///
  /// In en, this message translates to:
  /// **'{username} sent you a friend request'**
  String notificationFriendRequestBody(String username);

  /// Title for new message notification
  ///
  /// In en, this message translates to:
  /// **'New message from {username}'**
  String notificationNewMessageTitle(String username);

  /// Notification title for a new challenge
  ///
  /// In en, this message translates to:
  /// **'New challenge'**
  String get notificationChallengeCreatedTitle;

  /// Notification body for a new challenge
  ///
  /// In en, this message translates to:
  /// **'The challenge \"{title}\" is now available.'**
  String notificationChallengeCreatedBody(Object title);

  /// Notification title for a challenge reminder
  ///
  /// In en, this message translates to:
  /// **'Challenge ending soon'**
  String get notificationChallengeReminderTitle;

  /// Notification body for a challenge reminder
  ///
  /// In en, this message translates to:
  /// **'There are {hours} hours left for \"{title}\".'**
  String notificationChallengeReminderBody(Object hours, Object title);

  /// Delete account button
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// Confirm delete account dialog title
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountConfirmTitle;

  /// Confirm delete account dialog body
  ///
  /// In en, this message translates to:
  /// **'All your data will be permanently deleted. This cannot be undone.'**
  String get deleteAccountConfirmBody;

  /// Privacy settings section header
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// Blocked users setting tile
  ///
  /// In en, this message translates to:
  /// **'Blocked users'**
  String get blockedUsers;

  /// Profile action to block a user
  ///
  /// In en, this message translates to:
  /// **'Block user'**
  String get blockUser;

  /// Button to unblock a user
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get unblock;

  /// Empty blocked users list
  ///
  /// In en, this message translates to:
  /// **'You have not blocked anyone.'**
  String get noBlockedUsers;

  /// Confirmation after unblocking a user
  ///
  /// In en, this message translates to:
  /// **'User unblocked.'**
  String get userUnblocked;

  /// Permissions settings section header
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get permissions;

  /// Info shown when user taps a permission tile
  ///
  /// In en, this message translates to:
  /// **'To manage microphone, camera and location access for CrazyReal, go to your phone Settings > CrazyReal.'**
  String get permissionsInfo;

  /// Accessibility settings section header
  ///
  /// In en, this message translates to:
  /// **'Accessibility'**
  String get accessibility;

  /// Notifications settings section header
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// Group message notification toggle
  ///
  /// In en, this message translates to:
  /// **'Messages in groups'**
  String get notificationGroupMessages;

  /// Challenge reminder notification toggle
  ///
  /// In en, this message translates to:
  /// **'Challenge reminders'**
  String get notificationChallengeReminders;

  /// Challenge reminder timing
  ///
  /// In en, this message translates to:
  /// **'Reminders at 24 hours and 1 hour'**
  String get notificationChallengeRemindersDesc;

  /// Friend request notification toggle
  ///
  /// In en, this message translates to:
  /// **'Friend requests'**
  String get notificationFriendRequests;

  /// New challenge notification toggle
  ///
  /// In en, this message translates to:
  /// **'New challenges'**
  String get notificationNewChallenges;

  /// Theme selection tile
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get theme;

  /// Theme follows the phone setting
  ///
  /// In en, this message translates to:
  /// **'Use phone settings'**
  String get themeSystem;

  /// Light theme
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// Dark theme
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// Language setting tile
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// Help section header and tile
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get helpCenter;

  /// Help dialog body
  ///
  /// In en, this message translates to:
  /// **'For any help or feedback, contact us at support@crazyreal.app'**
  String get helpInfo;

  /// Private account label
  ///
  /// In en, this message translates to:
  /// **'Private account'**
  String get privateAccount;

  /// Public account label
  ///
  /// In en, this message translates to:
  /// **'Public account'**
  String get publicAccount;

  /// Private account description
  ///
  /// In en, this message translates to:
  /// **'Only accepted friends see your profile and challenges.'**
  String get privateAccountDesc;

  /// Public account description
  ///
  /// In en, this message translates to:
  /// **'Everyone can see your profile and challenges.'**
  String get publicAccountDesc;

  /// Coming soon message for unimplemented features
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// Word the user must type to confirm account deletion
  ///
  /// In en, this message translates to:
  /// **'DELETE'**
  String get deleteAccountConfirmWord;

  /// Prompt asking the user to type the confirmation word
  ///
  /// In en, this message translates to:
  /// **'To confirm, type {word} below.'**
  String deleteAccountConfirmPrompt(String word);

  /// Label for the account deletion confirmation field
  ///
  /// In en, this message translates to:
  /// **'Confirmation word'**
  String get deleteAccountConfirmHint;

  /// Create a new group chat button
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get newGroup;

  /// Accept friend request button
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get acceptRequest;

  /// Messages / conversations screen title
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messages;

  /// Admin section header and tile in settings
  ///
  /// In en, this message translates to:
  /// **'Administration'**
  String get administration;

  /// Subtitle of the administration tile
  ///
  /// In en, this message translates to:
  /// **'Manage global challenges'**
  String get administrationDesc;

  /// Title of the admin challenges page
  ///
  /// In en, this message translates to:
  /// **'Challenges'**
  String get adminChallengesTitle;

  /// Title and settings entry for challenge ideas
  ///
  /// In en, this message translates to:
  /// **'Challenge ideas'**
  String get adminChallengeIdeasTitle;

  /// Subtitle of the challenge ideas settings entry
  ///
  /// In en, this message translates to:
  /// **'Review submitted challenge ideas'**
  String get adminChallengeIdeasDesc;

  /// No description provided for @adminChallengeIdeasLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load challenge ideas.'**
  String get adminChallengeIdeasLoadError;

  /// No description provided for @adminNoChallengeIdeas.
  ///
  /// In en, this message translates to:
  /// **'No challenge ideas yet'**
  String get adminNoChallengeIdeas;

  /// No description provided for @adminIdeaPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get adminIdeaPending;

  /// No description provided for @adminIdeaApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get adminIdeaApproved;

  /// No description provided for @adminIdeaRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get adminIdeaRejected;

  /// No description provided for @adminIdeaApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get adminIdeaApprove;

  /// No description provided for @adminIdeaReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get adminIdeaReject;

  /// Create challenge button and dialog title
  ///
  /// In en, this message translates to:
  /// **'New challenge'**
  String get adminNewChallenge;

  /// Edit challenge dialog title
  ///
  /// In en, this message translates to:
  /// **'Edit challenge'**
  String get adminEditChallenge;

  /// Challenge title field label
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get adminChallengeTitleLabel;

  /// Challenge description field label
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get adminChallengeDescriptionLabel;

  /// Challenge start date field label
  ///
  /// In en, this message translates to:
  /// **'Starts on'**
  String get adminChallengeStartLabel;

  /// Challenge type field label
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get adminChallengeTypeLabel;

  /// Enable a custom duration
  ///
  /// In en, this message translates to:
  /// **'Custom duration'**
  String get adminCustomDuration;

  /// Custom duration help text
  ///
  /// In en, this message translates to:
  /// **'Otherwise, duration depends on the selected type.'**
  String get adminCustomDurationHint;

  /// Custom duration in hours
  ///
  /// In en, this message translates to:
  /// **'Duration in hours'**
  String get adminDurationHours;

  /// Custom duration limits
  ///
  /// In en, this message translates to:
  /// **'Between 1 and 8760 hours'**
  String get adminDurationHoursHint;

  /// Duration derived from type
  ///
  /// In en, this message translates to:
  /// **'Duration depends on the selected type.'**
  String get adminDurationFromType;

  /// Custom challenge end date and time
  ///
  /// In en, this message translates to:
  /// **'Custom end date'**
  String get adminCustomEndDate;

  /// Custom end date validation
  ///
  /// In en, this message translates to:
  /// **'Choose a future end date and time.'**
  String get adminEndDateRequired;

  /// Challenge active switch label
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get adminChallengeActiveLabel;

  /// WEEKLY_A challenge type label
  ///
  /// In en, this message translates to:
  /// **'Weekly A (84h)'**
  String get adminTypeWeeklyA;

  /// WEEKLY_B challenge type label
  ///
  /// In en, this message translates to:
  /// **'Weekly B (84h)'**
  String get adminTypeWeeklyB;

  /// SPECIAL challenge type label
  ///
  /// In en, this message translates to:
  /// **'Special (24h)'**
  String get adminTypeSpecial;

  /// Status of a challenge currently open
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get adminStatusRunning;

  /// Status of a challenge that has not started
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get adminStatusUpcoming;

  /// Status of a challenge whose window is over
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get adminStatusFinished;

  /// Status of an inactive challenge
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get adminStatusDisabled;

  /// Empty state of the admin challenge list
  ///
  /// In en, this message translates to:
  /// **'No challenge yet'**
  String get adminNoChallenges;

  /// Empty state hint of the admin challenge list
  ///
  /// In en, this message translates to:
  /// **'Create the first one with the button below.'**
  String get adminNoChallengesHint;

  /// Confirmation after creating a challenge
  ///
  /// In en, this message translates to:
  /// **'Challenge created'**
  String get adminChallengeCreated;

  /// Confirmation after updating a challenge
  ///
  /// In en, this message translates to:
  /// **'Challenge updated'**
  String get adminChallengeUpdated;

  /// Confirmation after deleting a challenge
  ///
  /// In en, this message translates to:
  /// **'Challenge deleted'**
  String get adminChallengeDeleted;

  /// Delete challenge confirmation title
  ///
  /// In en, this message translates to:
  /// **'Delete this challenge?'**
  String get adminDeleteConfirmTitle;

  /// Delete challenge confirmation body
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone.'**
  String get adminDeleteConfirmBody;

  /// Validation error when the title is empty
  ///
  /// In en, this message translates to:
  /// **'Title is required'**
  String get adminTitleRequired;

  /// End date of a challenge, derived from its type
  ///
  /// In en, this message translates to:
  /// **'Ends on {date}'**
  String adminEndsOn(String date);

  /// Number of posts attached to a challenge
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No post} =1{1 post} other{{count} posts}}'**
  String adminPostsCount(int count);

  /// Bulk import action label
  ///
  /// In en, this message translates to:
  /// **'Import from challenges.json'**
  String get adminImportFromFile;

  /// Result of the bulk import
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No challenge imported} =1{1 challenge imported} other{{count} challenges imported}}'**
  String adminImported(int count);

  /// Error shown when the challenge list fails to load
  ///
  /// In en, this message translates to:
  /// **'Could not load challenges'**
  String get adminLoadError;

  /// Button that starts the Google sign-in flow
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google'**
  String get signInWithGoogle;

  /// Separator label between login methods
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get orDivider;

  /// Screen reader label for the tappable avatar
  ///
  /// In en, this message translates to:
  /// **'View {username}\'s profile'**
  String viewProfile(String username);

  /// Label under the completed challenges count
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{challenges} =1{challenge} other{challenges}}'**
  String profilePostsCount(int count);

  /// Label under the followers (friends) count
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{followers} =1{follower} other{followers}}'**
  String profileFriendsCount(int count);

  /// Profile without posts
  ///
  /// In en, this message translates to:
  /// **'No challenges completed yet'**
  String get profileNoPosts;

  /// Locked private profile
  ///
  /// In en, this message translates to:
  /// **'This account is private'**
  String get profilePrivateTitle;

  /// Private profile explanation
  ///
  /// In en, this message translates to:
  /// **'Become friends to see their challenges.'**
  String get profilePrivateMessage;

  /// No description provided for @profileFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get profileFollow;

  /// No description provided for @profileFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get profileFollowing;

  /// No description provided for @profileRequestFriend.
  ///
  /// In en, this message translates to:
  /// **'Add friend'**
  String get profileRequestFriend;

  /// No description provided for @profileRequestPending.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get profileRequestPending;

  /// Profile load error
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the profile'**
  String get profileLoadError;

  /// Title of a profile's post list
  ///
  /// In en, this message translates to:
  /// **'Challenges'**
  String get profilePosts;

  /// Label above the streak counter
  ///
  /// In en, this message translates to:
  /// **'Current streak'**
  String get streakCurrent;

  /// Unit shown next to the streak counter
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{challenges in a row} =1{challenge in a row} other{challenges in a row}}'**
  String streakInARow(int count);

  /// Label of the best streak record
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get streakBest;

  /// Warning shown during the grace period of an active streak
  ///
  /// In en, this message translates to:
  /// **'Streak at risk — post before the challenge ends!'**
  String get streakAtRisk;

  /// Time remaining before the current streak challenge closes
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{less than an hour left} =1{1 hour left} other{{count} hours left}}'**
  String streakTimeLeft(int count);

  /// Encouragement when the current challenge is answered
  ///
  /// In en, this message translates to:
  /// **'Keep posting in the current challenge to grow your streak.'**
  String get streakKeepGoing;

  /// Shown when a streak exists but no global challenge is currently open
  ///
  /// In en, this message translates to:
  /// **'No challenge running right now — your streak is safe until the next one.'**
  String get streakNoChallenge;

  /// Empty state of the streak card
  ///
  /// In en, this message translates to:
  /// **'Post in a global challenge to start your streak.'**
  String get streakStartHint;

  /// Shown after a streak has been broken
  ///
  /// In en, this message translates to:
  /// **'Your streak ended — post in the next challenge to start again.'**
  String get streakRestartHint;

  /// Title of the page listing the most upvoted posts of completed challenges
  ///
  /// In en, this message translates to:
  /// **'Best challenges'**
  String get topPostsTitle;

  /// Tooltip of the trophy button in the home app bar
  ///
  /// In en, this message translates to:
  /// **'Best challenges'**
  String get topPostsTooltip;

  /// Period filter: last 7 days
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get topPeriodWeek;

  /// Period filter: last 30 days
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get topPeriodMonth;

  /// Period filter: no limit
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get topPeriodAll;

  /// Shown when the best challenges page is empty
  ///
  /// In en, this message translates to:
  /// **'No completed challenge has been upvoted yet.'**
  String get topPostsEmpty;

  /// No description provided for @map.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get map;

  /// No description provided for @mapLocationDenied.
  ///
  /// In en, this message translates to:
  /// **'Location denied: showing Paris.'**
  String get mapLocationDenied;

  /// No description provided for @mapChallengesWithin.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No challenges} =1{1 challenge} other{{count} challenges}} within {radius} km'**
  String mapChallengesWithin(int count, int radius);

  /// No description provided for @mapDistance.
  ///
  /// In en, this message translates to:
  /// **'{km} km away'**
  String mapDistance(String km);

  /// No description provided for @mapRecenter.
  ///
  /// In en, this message translates to:
  /// **'Recenter on my position'**
  String get mapRecenter;

  /// No description provided for @adminLatitudeLabel.
  ///
  /// In en, this message translates to:
  /// **'Latitude (optional)'**
  String get adminLatitudeLabel;

  /// No description provided for @adminLongitudeLabel.
  ///
  /// In en, this message translates to:
  /// **'Longitude (optional)'**
  String get adminLongitudeLabel;

  /// No description provided for @adminLocationInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter both latitude and longitude, or neither'**
  String get adminLocationInvalid;

  /// No description provided for @mapLive.
  ///
  /// In en, this message translates to:
  /// **'Live now'**
  String get mapLive;

  /// No description provided for @mapUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get mapUpcoming;

  /// No description provided for @mapStartsIn.
  ///
  /// In en, this message translates to:
  /// **'Starts in {time}'**
  String mapStartsIn(String time);

  /// No description provided for @mapEndsIn.
  ///
  /// In en, this message translates to:
  /// **'Ends in {time}'**
  String mapEndsIn(String time);

  /// No description provided for @mapRegister.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get mapRegister;

  /// No description provided for @mapJoin.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get mapJoin;

  /// No description provided for @mapRegistered.
  ///
  /// In en, this message translates to:
  /// **'Signed up ✓'**
  String get mapRegistered;

  /// No description provided for @mapSendChallenge.
  ///
  /// In en, this message translates to:
  /// **'Send your challenge'**
  String get mapSendChallenge;

  /// No description provided for @mapParticipants.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No one signed up yet} =1{1 participant} other{{count} participants}}'**
  String mapParticipants(int count);

  /// No description provided for @mapCompleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Not completed yet} =1{1 completed it} other{{count} completed it}}'**
  String mapCompleted(int count);

  /// No description provided for @adminIconLabel.
  ///
  /// In en, this message translates to:
  /// **'Map icon'**
  String get adminIconLabel;

  /// Title of the challenge translations screen and button tooltip
  ///
  /// In en, this message translates to:
  /// **'Translations'**
  String get adminTranslationsTitle;

  /// Header of the original French text on the translations screen
  ///
  /// In en, this message translates to:
  /// **'Original (French)'**
  String get adminTranslationOriginal;

  /// Status of a DeepL translation
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get adminTranslationAuto;

  /// Status of a translation corrected by an admin
  ///
  /// In en, this message translates to:
  /// **'Edited by hand'**
  String get adminTranslationManual;

  /// Status when a language has no translation
  ///
  /// In en, this message translates to:
  /// **'Not translated: French is shown'**
  String get adminTranslationMissing;

  /// Explanation at the top of the translations screen
  ///
  /// In en, this message translates to:
  /// **'Translations are made by DeepL. A translation you edit is never overwritten, even if the French text changes.'**
  String get adminTranslationHint;

  /// Button that drops a manual translation and asks DeepL again
  ///
  /// In en, this message translates to:
  /// **'Back to automatic'**
  String get adminTranslationResetAuto;

  /// Snackbar after saving a manual translation
  ///
  /// In en, this message translates to:
  /// **'Translation saved'**
  String get adminTranslationSaved;

  /// Snackbar after resetting a translation
  ///
  /// In en, this message translates to:
  /// **'Automatic translation restored'**
  String get adminTranslationResetDone;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
