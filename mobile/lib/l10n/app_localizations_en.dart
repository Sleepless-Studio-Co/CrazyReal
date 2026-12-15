// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'CrazyReal';

  @override
  String get home => 'Home';

  @override
  String get friends => 'Friends';

  @override
  String get newPost => 'New Post';

  @override
  String get settings => 'Settings';

  @override
  String get reportPostTitle => 'Report this post?';

  @override
  String get reportPostBody =>
      'This report will be reviewed by the moderation team.';

  @override
  String get reportPostAction => 'Report';

  @override
  String get reportPostSuccess => 'Post reported';

  @override
  String get account => 'Account';

  @override
  String get adminReportedPostsTitle => 'Reported posts';

  @override
  String get adminReportedPostsDesc => 'Review and moderate reported posts';

  @override
  String get adminModerationTitle => 'Moderation';

  @override
  String get adminReportedUsersTitle => 'Reported users';

  @override
  String get adminReportedUsersDesc => 'Review users by total reports';

  @override
  String get adminReportedUsersLoadError => 'Could not load reported users.';

  @override
  String get adminNoReportedUsers => 'No reported users';

  @override
  String adminTotalReports(int count) {
    return '$count total report(s)';
  }

  @override
  String get adminBanUserTitle => 'Ban this user';

  @override
  String get adminBanReasonLabel => 'Reason (optional)';

  @override
  String get adminBanAction => 'Ban';

  @override
  String get adminUnbanAction => 'Unban';

  @override
  String get adminReportedPostsLoadError => 'Could not load reported posts.';

  @override
  String get adminNoReportedPosts => 'No reported posts';

  @override
  String adminReportCount(int count) {
    return '$count report(s)';
  }

  @override
  String get accountBannedTitle => 'Account banned';

  @override
  String get accountBannedMessage =>
      'You cannot access CrazyReal because your account has been banned.';

  @override
  String accountBannedReason(String reason) {
    return 'You cannot access CrazyReal.\n\nReason: $reason';
  }

  @override
  String get adminGhosted => 'Hidden';

  @override
  String get adminRestorePost => 'Restore post';

  @override
  String get adminDeletePostTitle => 'Delete this post?';

  @override
  String get adminDeletePostBody => 'This action is irreversible.';

  @override
  String get currentChallenge => 'Current Challenge';

  @override
  String get takePhoto => 'Take Photo';

  @override
  String get uploadPhoto => 'Upload Photo';

  @override
  String get loading => 'Loading...';

  @override
  String get error => 'An error occurred';

  @override
  String get success => 'Success!';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get profile => 'Profile';

  @override
  String get emailNotVerifiedTitle => 'Verify your email';

  @override
  String get emailNotVerifiedMessage =>
      'We sent a confirmation link to your email address. Verify it to secure your account.';

  @override
  String get resendVerificationEmail => 'Resend email';

  @override
  String get verificationEmailSent =>
      'Verification email sent. Check your inbox.';

  @override
  String get refresh => 'Refresh';

  @override
  String get profileUpdated => 'Profile updated';

  @override
  String get profilePhoto => 'Profile photo';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get chooseAvatar => 'Choose an avatar';

  @override
  String get baseAvatars => 'Base avatars';

  @override
  String get useLetterAvatar => 'Use my letter';

  @override
  String get chooseFromGallery => 'Choose from gallery';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String get logout => 'Logout';

  @override
  String get login => 'Login';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get username => 'Username';

  @override
  String get welcomeMessage => 'Welcome to CrazyReal!';

  @override
  String get noPostsYet => 'No posts yet';

  @override
  String get photoUploadSuccess => 'Photo uploaded successfully!';

  @override
  String get photoUploadError => 'Failed to upload photo';

  @override
  String get cameraPermissionRequired => 'Camera permission is required';

  @override
  String get retryUpload => 'Retry Upload';

  @override
  String get selectLanguage => 'Select Language';

  @override
  String get english => 'English';

  @override
  String get french => 'French';

  @override
  String get friendPage => 'Friend Page';

  @override
  String get thisFriendPage => 'This is the friend page';

  @override
  String get settingPage => 'Setting Page';

  @override
  String get thisSettingPage => 'This is the setting page';

  @override
  String get accountPage => 'Account Page';

  @override
  String get thisAccountPage => 'This is the account page';

  @override
  String get loadingChallenge => 'Loading challenge...';

  @override
  String get onlyOneCamera => 'Only one camera available';

  @override
  String get cameraNotAvailable => 'Camera not available!';

  @override
  String get previewMedia => 'Review your capture';

  @override
  String get publishMedia => 'Publish';

  @override
  String get retakeMedia => 'Retake';

  @override
  String get challengeAlreadyCompleted =>
      'You have already completed this challenge.';

  @override
  String get photoSentToFeed => 'Photo sent to your Feed!';

  @override
  String get photoLinkCopied => 'Photo link copied!';

  @override
  String get errorSendingPhoto => '❌ Error sending photo';

  @override
  String get captureModePhoto => 'Photo';

  @override
  String get captureModeVideo => 'Video';

  @override
  String get videoSentToFeed => 'Video sent to your Feed!';

  @override
  String get errorSendingVideo => '❌ Error sending video';

  @override
  String get recordingVideo => 'Recording...';

  @override
  String get pleaseLoginFirst => '🔒 Please login first';

  @override
  String get cameraOnlyMobile => '📱 Camera available only on iOS/Android';

  @override
  String serverError(String code) {
    return 'Server error: $code';
  }

  @override
  String connectionError(String error) {
    return 'Connection error: $error';
  }

  @override
  String get loadingImagesError => 'Error loading images';

  @override
  String get register => 'Register';

  @override
  String get confirmPassword => 'Confirm Password';

  @override
  String get pleaseEnterUsername => 'Please enter a username';

  @override
  String get usernameInvalid =>
      'Username: 3 to 24 letters, digits, _ or . (no spaces or accents)';

  @override
  String get passwordTooLong => 'Password must be at most 72 characters';

  @override
  String get usernameTooShort => 'Username must be at least 3 characters';

  @override
  String get pleaseEnterEmail => 'Please enter your email';

  @override
  String get pleaseEnterValidEmail => 'Please enter a valid email';

  @override
  String get pleaseEnterPassword => 'Please enter a password';

  @override
  String get passwordTooShort => 'Password must be at least 8 characters';

  @override
  String get pleaseConfirmPassword => 'Please confirm your password';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get alreadyHaveAccount => 'Already have an account? Login';

  @override
  String get dontHaveAccount => 'Don\'t have an account? Register';

  @override
  String get usernameLabel => 'Username: ';

  @override
  String get emailLabel => 'Email: ';

  @override
  String get pleaseLoginOrRegister => 'Please login or register to continue';

  @override
  String get friendRequestAccepted => 'Request accepted!';

  @override
  String get addFriend => 'Add a friend';

  @override
  String get friendUsernameLabel => 'Username';

  @override
  String get friendUsernameHint => 'e.g. johndoe';

  @override
  String get send => 'Send';

  @override
  String friendRequestSent(String username) {
    return 'Request sent to $username!';
  }

  @override
  String get friendRequestError =>
      'Error: User not found or request already exists.';

  @override
  String get searchUsersHint => 'Search by username';

  @override
  String get accountPublic => 'Public';

  @override
  String get accountPrivate => 'Private';

  @override
  String get noUsersFound => 'No user found';

  @override
  String get requestSentShort => 'Sent';

  @override
  String get myFriends => 'My Friends';

  @override
  String get requests => 'Requests';

  @override
  String get noFriendsYet => 'You don\'t have any friends yet.';

  @override
  String get noPendingRequests => 'No pending requests.';

  @override
  String get wantsToBeYourFriend => 'Wants to be your friend';

  @override
  String get rejectRequest => 'Reject';

  @override
  String get friendRequestRejected => 'Request rejected.';

  @override
  String get group => 'Group';

  @override
  String get unknownUser => 'Unknown user';

  @override
  String get feedLoadError => 'Could not load the feed.';

  @override
  String get feedRetry => 'Try again';

  @override
  String get feedRefresh => 'Refresh';

  @override
  String get feedAllChallenges => 'All recent challenges';

  @override
  String get feedGlobalChallenge => 'Global';

  @override
  String get feedFriendChallenge => 'Friends';

  @override
  String get challengeIdeaOpen => 'Suggest a challenge';

  @override
  String get challengeIdeaTitle => 'Idea box';

  @override
  String get challengeIdeaDescription =>
      'Have an idea for a challenge? Share it with the team.';

  @override
  String get challengeIdeaHint => 'My challenge idea...';

  @override
  String get challengeIdeaSend => 'Send idea';

  @override
  String get challengeIdeaSuccess => 'Thanks for your idea!';

  @override
  String get challengeIdeaError => 'Could not send your idea.';

  @override
  String get publishFirstPost => 'Publish a photo';

  @override
  String get publishFirstPostHint =>
      'Answer the current challenge to fill your feed.';

  @override
  String get feedJustNow => 'Just now';

  @override
  String timeAgoMinutes(int minutes) {
    return '$minutes min ago';
  }

  @override
  String timeAgoHours(int hours) {
    return '$hours h ago';
  }

  @override
  String timeAgoDays(int days) {
    return '$days d ago';
  }

  @override
  String get notificationFriendRequestTitle => 'Friend Request';

  @override
  String notificationFriendRequestBody(String username) {
    return '$username sent you a friend request';
  }

  @override
  String notificationNewMessageTitle(String username) {
    return 'New message from $username';
  }

  @override
  String get notificationChallengeCreatedTitle => 'New challenge';

  @override
  String notificationChallengeCreatedBody(Object title) {
    return 'The challenge \"$title\" is now available.';
  }

  @override
  String get notificationChallengeReminderTitle => 'Challenge ending soon';

  @override
  String notificationChallengeReminderBody(Object hours, Object title) {
    return 'There are $hours hours left for \"$title\".';
  }

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountConfirmTitle => 'Delete your account?';

  @override
  String get deleteAccountConfirmBody =>
      'All your data will be permanently deleted. This cannot be undone.';

  @override
  String get privacy => 'Privacy';

  @override
  String get blockedUsers => 'Blocked users';

  @override
  String get blockUser => 'Block user';

  @override
  String get unblock => 'Unblock';

  @override
  String get noBlockedUsers => 'You have not blocked anyone.';

  @override
  String get userUnblocked => 'User unblocked.';

  @override
  String get permissions => 'Permissions';

  @override
  String get permissionsInfo =>
      'To manage microphone, camera and location access for CrazyReal, go to your phone Settings > CrazyReal.';

  @override
  String get accessibility => 'Accessibility';

  @override
  String get notifications => 'Notifications';

  @override
  String get notificationGroupMessages => 'Messages in groups';

  @override
  String get notificationChallengeReminders => 'Challenge reminders';

  @override
  String get notificationChallengeRemindersDesc =>
      'Reminders at 24 hours and 1 hour';

  @override
  String get notificationFriendRequests => 'Friend requests';

  @override
  String get notificationNewChallenges => 'New challenges';

  @override
  String get theme => 'Appearance';

  @override
  String get themeSystem => 'Use phone settings';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get language => 'Language';

  @override
  String get helpCenter => 'Help';

  @override
  String get helpInfo =>
      'For any help or feedback, contact us at support@crazyreal.app';

  @override
  String get privateAccount => 'Private account';

  @override
  String get publicAccount => 'Public account';

  @override
  String get privateAccountDesc =>
      'Only accepted friends see your profile and challenges.';

  @override
  String get publicAccountDesc =>
      'Everyone can see your profile and challenges.';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get deleteAccountConfirmWord => 'DELETE';

  @override
  String deleteAccountConfirmPrompt(String word) {
    return 'To confirm, type $word below.';
  }

  @override
  String get deleteAccountConfirmHint => 'Confirmation word';

  @override
  String get newGroup => 'New group';

  @override
  String get acceptRequest => 'Accept';

  @override
  String get messages => 'Messages';

  @override
  String get administration => 'Administration';

  @override
  String get administrationDesc => 'Manage global challenges';

  @override
  String get adminChallengesTitle => 'Challenges';

  @override
  String get adminChallengeIdeasTitle => 'Challenge ideas';

  @override
  String get adminChallengeIdeasDesc => 'Review submitted challenge ideas';

  @override
  String get adminChallengeIdeasLoadError => 'Could not load challenge ideas.';

  @override
  String get adminNoChallengeIdeas => 'No challenge ideas yet';

  @override
  String get adminIdeaPending => 'Pending';

  @override
  String get adminIdeaApproved => 'Approved';

  @override
  String get adminIdeaRejected => 'Rejected';

  @override
  String get adminIdeaApprove => 'Approve';

  @override
  String get adminIdeaReject => 'Reject';

  @override
  String get adminNewChallenge => 'New challenge';

  @override
  String get adminEditChallenge => 'Edit challenge';

  @override
  String get adminChallengeTitleLabel => 'Title';

  @override
  String get adminChallengeDescriptionLabel => 'Description (optional)';

  @override
  String get adminChallengeStartLabel => 'Starts on';

  @override
  String get adminChallengeTypeLabel => 'Type';

  @override
  String get adminCustomDuration => 'Custom duration';

  @override
  String get adminCustomDurationHint =>
      'Otherwise, duration depends on the selected type.';

  @override
  String get adminDurationHours => 'Duration in hours';

  @override
  String get adminDurationHoursHint => 'Between 1 and 8760 hours';

  @override
  String get adminDurationFromType => 'Duration depends on the selected type.';

  @override
  String get adminCustomEndDate => 'Custom end date';

  @override
  String get adminEndDateRequired => 'Choose a future end date and time.';

  @override
  String get adminChallengeActiveLabel => 'Active';

  @override
  String get adminTypeWeeklyA => 'Weekly A (84h)';

  @override
  String get adminTypeWeeklyB => 'Weekly B (84h)';

  @override
  String get adminTypeSpecial => 'Special (24h)';

  @override
  String get adminStatusRunning => 'In progress';

  @override
  String get adminStatusUpcoming => 'Upcoming';

  @override
  String get adminStatusFinished => 'Finished';

  @override
  String get adminStatusDisabled => 'Disabled';

  @override
  String get adminNoChallenges => 'No challenge yet';

  @override
  String get adminNoChallengesHint =>
      'Create the first one with the button below.';

  @override
  String get adminChallengeCreated => 'Challenge created';

  @override
  String get adminChallengeUpdated => 'Challenge updated';

  @override
  String get adminChallengeDeleted => 'Challenge deleted';

  @override
  String get adminDeleteConfirmTitle => 'Delete this challenge?';

  @override
  String get adminDeleteConfirmBody => 'This action cannot be undone.';

  @override
  String get adminTitleRequired => 'Title is required';

  @override
  String adminEndsOn(String date) {
    return 'Ends on $date';
  }

  @override
  String adminPostsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count posts',
      one: '1 post',
      zero: 'No post',
    );
    return '$_temp0';
  }

  @override
  String get adminImportFromFile => 'Import from challenges.json';

  @override
  String adminImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count challenges imported',
      one: '1 challenge imported',
      zero: 'No challenge imported',
    );
    return '$_temp0';
  }

  @override
  String get adminLoadError => 'Could not load challenges';

  @override
  String get signInWithGoogle => 'Sign in with Google';

  @override
  String get orDivider => 'or';

  @override
  String viewProfile(String username) {
    return 'View $username\'s profile';
  }

  @override
  String profilePostsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'challenges',
      one: 'challenge',
      zero: 'challenges',
    );
    return '$_temp0';
  }

  @override
  String profileFriendsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'followers',
      one: 'follower',
      zero: 'followers',
    );
    return '$_temp0';
  }

  @override
  String get profileNoPosts => 'No challenges completed yet';

  @override
  String get profilePrivateTitle => 'This account is private';

  @override
  String get profilePrivateMessage => 'Become friends to see their challenges.';

  @override
  String get profileFollow => 'Follow';

  @override
  String get profileFollowing => 'Following';

  @override
  String get profileRequestFriend => 'Add friend';

  @override
  String get profileRequestPending => 'Request sent';

  @override
  String get profileLoadError => 'Couldn\'t load the profile';

  @override
  String get profilePosts => 'Challenges';

  @override
  String get streakCurrent => 'Current streak';

  @override
  String streakInARow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'challenges in a row',
      one: 'challenge in a row',
      zero: 'challenges in a row',
    );
    return '$_temp0';
  }

  @override
  String get streakBest => 'Best';

  @override
  String get streakAtRisk => 'Streak at risk — post before the challenge ends!';

  @override
  String streakTimeLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours left',
      one: '1 hour left',
      zero: 'less than an hour left',
    );
    return '$_temp0';
  }

  @override
  String get streakKeepGoing =>
      'Keep posting in the current challenge to grow your streak.';

  @override
  String get streakNoChallenge =>
      'No challenge running right now — your streak is safe until the next one.';

  @override
  String get streakStartHint =>
      'Post in a global challenge to start your streak.';

  @override
  String get streakRestartHint =>
      'Your streak ended — post in the next challenge to start again.';

  @override
  String get topPostsTitle => 'Best challenges';

  @override
  String get topPostsTooltip => 'Best challenges';

  @override
  String get topPeriodWeek => 'Week';

  @override
  String get topPeriodMonth => 'Month';

  @override
  String get topPeriodAll => 'All time';

  @override
  String get topPostsEmpty => 'No completed challenge has been upvoted yet.';

  @override
  String get map => 'Map';

  @override
  String get mapLocationDenied => 'Location denied: showing Paris.';

  @override
  String mapChallengesWithin(int count, int radius) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count challenges',
      one: '1 challenge',
      zero: 'No challenges',
    );
    return '$_temp0 within $radius km';
  }

  @override
  String mapDistance(String km) {
    return '$km km away';
  }

  @override
  String get mapRecenter => 'Recenter on my position';

  @override
  String get adminLatitudeLabel => 'Latitude (optional)';

  @override
  String get adminLongitudeLabel => 'Longitude (optional)';

  @override
  String get adminLocationInvalid =>
      'Enter both latitude and longitude, or neither';

  @override
  String get mapLive => 'Live now';

  @override
  String get mapUpcoming => 'Upcoming';

  @override
  String mapStartsIn(String time) {
    return 'Starts in $time';
  }

  @override
  String mapEndsIn(String time) {
    return 'Ends in $time';
  }

  @override
  String get mapRegister => 'Sign up';

  @override
  String get mapJoin => 'Join';

  @override
  String get mapRegistered => 'Signed up ✓';

  @override
  String get mapSendChallenge => 'Send your challenge';

  @override
  String mapParticipants(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count participants',
      one: '1 participant',
      zero: 'No one signed up yet',
    );
    return '$_temp0';
  }

  @override
  String mapCompleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count completed it',
      one: '1 completed it',
      zero: 'Not completed yet',
    );
    return '$_temp0';
  }

  @override
  String get adminIconLabel => 'Map icon';

  @override
  String get adminTranslationsTitle => 'Translations';

  @override
  String get adminTranslationOriginal => 'Original (French)';

  @override
  String get adminTranslationAuto => 'Automatic';

  @override
  String get adminTranslationManual => 'Edited by hand';

  @override
  String get adminTranslationMissing => 'Not translated: French is shown';

  @override
  String get adminTranslationHint =>
      'Translations are made by DeepL. A translation you edit is never overwritten, even if the French text changes.';

  @override
  String get adminTranslationResetAuto => 'Back to automatic';

  @override
  String get adminTranslationSaved => 'Translation saved';

  @override
  String get adminTranslationResetDone => 'Automatic translation restored';
}
