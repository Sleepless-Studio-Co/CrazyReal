// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'CrazyReal';

  @override
  String get home => 'Accueil';

  @override
  String get friends => 'Amis';

  @override
  String get newPost => 'Nouveau Post';

  @override
  String get settings => 'Paramètres';

  @override
  String get reportPostTitle => 'Signaler ce post ?';

  @override
  String get reportPostBody =>
      'Ce signalement sera examiné par l\'équipe de modération.';

  @override
  String get reportPostAction => 'Signaler';

  @override
  String get reportPostSuccess => 'Post signalé';

  @override
  String get account => 'Compte';

  @override
  String get adminReportedPostsTitle => 'Posts signalés';

  @override
  String get adminReportedPostsDesc => 'Examiner et modérer les posts signalés';

  @override
  String get adminModerationTitle => 'Modération';

  @override
  String get adminReportedUsersTitle => 'Utilisateurs signalés';

  @override
  String get adminReportedUsersDesc =>
      'Classer les utilisateurs par signalements';

  @override
  String get adminReportedUsersLoadError =>
      'Impossible de charger les utilisateurs signalés.';

  @override
  String get adminNoReportedUsers => 'Aucun utilisateur signalé';

  @override
  String adminTotalReports(int count) {
    return '$count signalement(s) au total';
  }

  @override
  String get adminBanUserTitle => 'Bannir cet utilisateur';

  @override
  String get adminBanReasonLabel => 'Raison (optionnelle)';

  @override
  String get adminBanAction => 'Bannir';

  @override
  String get adminUnbanAction => 'Débannir';

  @override
  String get adminReportedPostsLoadError =>
      'Impossible de charger les posts signalés.';

  @override
  String get adminNoReportedPosts => 'Aucun post signalé';

  @override
  String adminReportCount(int count) {
    return '$count signalement(s)';
  }

  @override
  String get accountBannedTitle => 'Compte banni';

  @override
  String get accountBannedMessage =>
      'Tu ne peux plus accéder à CrazyReal car ton compte a été banni.';

  @override
  String accountBannedReason(String reason) {
    return 'Tu ne peux plus accéder à CrazyReal.\n\nRaison : $reason';
  }

  @override
  String get adminGhosted => 'Masqué';

  @override
  String get adminRestorePost => 'Remettre en ligne';

  @override
  String get adminDeletePostTitle => 'Supprimer ce post ?';

  @override
  String get adminDeletePostBody => 'Cette action est irréversible.';

  @override
  String get currentChallenge => 'Challenge Actuel';

  @override
  String get takePhoto => 'Prendre une Photo';

  @override
  String get uploadPhoto => 'Télécharger une Photo';

  @override
  String get loading => 'Chargement...';

  @override
  String get error => 'Une erreur s\'est produite';

  @override
  String get success => 'Succès !';

  @override
  String get cancel => 'Annuler';

  @override
  String get save => 'Enregistrer';

  @override
  String get delete => 'Supprimer';

  @override
  String get edit => 'Modifier';

  @override
  String get profile => 'Profil';

  @override
  String get emailNotVerifiedTitle => 'Vérifiez votre e-mail';

  @override
  String get emailNotVerifiedMessage =>
      'Nous avons envoyé un lien de confirmation à votre adresse e-mail. Vérifiez-la pour sécuriser votre compte.';

  @override
  String get resendVerificationEmail => 'Renvoyer l\'e-mail';

  @override
  String get verificationEmailSent =>
      'E-mail de vérification envoyé. Consultez votre boîte de réception.';

  @override
  String get refresh => 'Actualiser';

  @override
  String get profileUpdated => 'Profil mis à jour';

  @override
  String get profilePhoto => 'Photo de profil';

  @override
  String get changePhoto => 'Changer la photo';

  @override
  String get chooseAvatar => 'Choisir un avatar';

  @override
  String get baseAvatars => 'Avatars de base';

  @override
  String get useLetterAvatar => 'Utiliser ma lettre';

  @override
  String get chooseFromGallery => 'Choisir depuis la galerie';

  @override
  String get removePhoto => 'Supprimer la photo';

  @override
  String get logout => 'Déconnexion';

  @override
  String get login => 'Connexion';

  @override
  String get email => 'Email';

  @override
  String get password => 'Mot de passe';

  @override
  String get username => 'Nom d\'utilisateur';

  @override
  String get welcomeMessage => 'Bienvenue sur CrazyReal !';

  @override
  String get noPostsYet => 'Aucun post pour le moment';

  @override
  String get photoUploadSuccess => 'Photo téléchargée avec succès !';

  @override
  String get photoUploadError => 'Échec du téléchargement de la photo';

  @override
  String get cameraPermissionRequired =>
      'La permission de la caméra est requise';

  @override
  String get retryUpload => 'Réessayer';

  @override
  String get selectLanguage => 'Sélectionner la langue';

  @override
  String get english => 'Anglais';

  @override
  String get french => 'Français';

  @override
  String get friendPage => 'Page Amis';

  @override
  String get thisFriendPage => 'Ceci est la page des amis';

  @override
  String get settingPage => 'Page Paramètres';

  @override
  String get thisSettingPage => 'Ceci est la page des paramètres';

  @override
  String get accountPage => 'Page Compte';

  @override
  String get thisAccountPage => 'Ceci est la page du compte';

  @override
  String get loadingChallenge => 'Chargement du défi...';

  @override
  String get onlyOneCamera => 'Une seule caméra disponible';

  @override
  String get cameraNotAvailable => 'Caméra non disponible !';

  @override
  String get previewMedia => 'Vérifier ta capture';

  @override
  String get publishMedia => 'Publier';

  @override
  String get retakeMedia => 'Refaire';

  @override
  String get challengeAlreadyCompleted => 'Tu as déjà réalisé ce défi.';

  @override
  String get photoSentToFeed => 'Photo envoyée dans ton Feed !';

  @override
  String get photoLinkCopied => 'Lien de la photo copié !';

  @override
  String get errorSendingPhoto => '❌ Erreur lors de l\'envoi de la photo';

  @override
  String get captureModePhoto => 'Photo';

  @override
  String get captureModeVideo => 'Vidéo';

  @override
  String get videoSentToFeed => 'Vidéo envoyée dans ton Feed !';

  @override
  String get errorSendingVideo => '❌ Erreur lors de l\'envoi de la vidéo';

  @override
  String get recordingVideo => 'Enregistrement...';

  @override
  String get pleaseLoginFirst => '🔒 Veuillez vous connecter d\'abord';

  @override
  String get cameraOnlyMobile =>
      '📱 Caméra disponible uniquement sur iOS/Android';

  @override
  String serverError(String code) {
    return 'Erreur serveur: $code';
  }

  @override
  String connectionError(String error) {
    return 'Erreur connexion: $error';
  }

  @override
  String get loadingImagesError => 'Erreur lors du chargement des images';

  @override
  String get register => 'S\'inscrire';

  @override
  String get confirmPassword => 'Confirmer le mot de passe';

  @override
  String get pleaseEnterUsername => 'Veuillez entrer un nom d\'utilisateur';

  @override
  String get usernameInvalid =>
      'Nom d\'utilisateur : 3 à 24 lettres, chiffres, _ ou . (sans espace ni accent)';

  @override
  String get passwordTooLong =>
      'Le mot de passe doit contenir au plus 72 caractères';

  @override
  String get usernameTooShort =>
      'Le nom d\'utilisateur doit contenir au moins 3 caractères';

  @override
  String get pleaseEnterEmail => 'Veuillez entrer votre email';

  @override
  String get pleaseEnterValidEmail => 'Veuillez entrer un email valide';

  @override
  String get pleaseEnterPassword => 'Veuillez entrer un mot de passe';

  @override
  String get passwordTooShort =>
      'Le mot de passe doit contenir au moins 8 caractères';

  @override
  String get pleaseConfirmPassword => 'Veuillez confirmer votre mot de passe';

  @override
  String get passwordsDoNotMatch => 'Les mots de passe ne correspondent pas';

  @override
  String get alreadyHaveAccount => 'Vous avez déjà un compte ? Connexion';

  @override
  String get dontHaveAccount => 'Vous n\'avez pas de compte ? S\'inscrire';

  @override
  String get usernameLabel => 'Nom d\'utilisateur : ';

  @override
  String get emailLabel => 'Email : ';

  @override
  String get pleaseLoginOrRegister =>
      'Veuillez vous connecter ou vous inscrire pour continuer';

  @override
  String get friendRequestAccepted => 'Demande acceptée !';

  @override
  String get addFriend => 'Ajouter un ami';

  @override
  String get friendUsernameLabel => 'Pseudo de l\'utilisateur';

  @override
  String get friendUsernameHint => 'Ex: johndoe';

  @override
  String get send => 'Envoyer';

  @override
  String friendRequestSent(String username) {
    return 'Demande envoyée à $username !';
  }

  @override
  String get friendRequestError =>
      'Erreur : Utilisateur introuvable ou demande existante.';

  @override
  String get searchUsersHint => 'Rechercher un pseudo';

  @override
  String get accountPublic => 'Public';

  @override
  String get accountPrivate => 'Privé';

  @override
  String get noUsersFound => 'Aucun utilisateur trouvé';

  @override
  String get requestSentShort => 'Envoyée';

  @override
  String get myFriends => 'Mes Amis';

  @override
  String get requests => 'Demandes';

  @override
  String get noFriendsYet => 'Tu n\'as pas encore d\'amis.';

  @override
  String get noPendingRequests => 'Aucune demande en attente.';

  @override
  String get wantsToBeYourFriend => 'Veut être ton ami(e)';

  @override
  String get rejectRequest => 'Refuser';

  @override
  String get friendRequestRejected => 'Demande refusée.';

  @override
  String get group => 'Groupe';

  @override
  String get unknownUser => 'Utilisateur inconnu';

  @override
  String get feedLoadError => 'Impossible de charger le feed.';

  @override
  String get feedRetry => 'Réessayer';

  @override
  String get feedRefresh => 'Actualiser';

  @override
  String get feedAllChallenges => 'Tous les défis récents';

  @override
  String get feedGlobalChallenge => 'Global';

  @override
  String get feedFriendChallenge => 'Amis';

  @override
  String get challengeIdeaOpen => 'Proposer un défi';

  @override
  String get challengeIdeaTitle => 'Boîte à idées';

  @override
  String get challengeIdeaDescription =>
      'Une idée de défi ? Partage-la avec l’équipe.';

  @override
  String get challengeIdeaHint => 'Mon idée de défi...';

  @override
  String get challengeIdeaSend => 'Envoyer l’idée';

  @override
  String get challengeIdeaSuccess => 'Merci pour ton idée !';

  @override
  String get challengeIdeaError => 'Impossible d’envoyer ton idée.';

  @override
  String get publishFirstPost => 'Publier une photo';

  @override
  String get publishFirstPostHint =>
      'Réponds au challenge du moment pour remplir ton feed.';

  @override
  String get feedJustNow => 'À l\'instant';

  @override
  String timeAgoMinutes(int minutes) {
    return 'Il y a $minutes min';
  }

  @override
  String timeAgoHours(int hours) {
    return 'Il y a $hours h';
  }

  @override
  String timeAgoDays(int days) {
    return 'Il y a $days j';
  }

  @override
  String get notificationFriendRequestTitle => 'Demande d\'ami';

  @override
  String notificationFriendRequestBody(String username) {
    return '$username vous a envoyé une demande d\'ami';
  }

  @override
  String notificationNewMessageTitle(String username) {
    return 'Nouveau message de $username';
  }

  @override
  String get notificationChallengeCreatedTitle => 'Nouveau défi';

  @override
  String notificationChallengeCreatedBody(Object title) {
    return 'Le défi « $title » est disponible.';
  }

  @override
  String get notificationChallengeReminderTitle => 'Défi bientôt terminé';

  @override
  String notificationChallengeReminderBody(Object hours, Object title) {
    return 'Il reste $hours h pour le défi « $title ».';
  }

  @override
  String get deleteAccount => 'Supprimer le compte';

  @override
  String get deleteAccountConfirmTitle => 'Supprimer ton compte ?';

  @override
  String get deleteAccountConfirmBody =>
      'Toutes tes données seront définitivement supprimées. Cette action est irréversible.';

  @override
  String get privacy => 'Confidentialité';

  @override
  String get blockedUsers => 'Utilisateurs bloqués';

  @override
  String get blockUser => 'Bloquer l\'utilisateur';

  @override
  String get unblock => 'Débloquer';

  @override
  String get noBlockedUsers => 'Tu n\'as bloqué personne.';

  @override
  String get userUnblocked => 'Utilisateur débloqué.';

  @override
  String get permissions => 'Autorisations';

  @override
  String get permissionsInfo =>
      'Pour gérer l\'accès au micro, à la caméra et à la localisation, va dans Réglages > CrazyReal sur ton téléphone.';

  @override
  String get accessibility => 'Accessibilité';

  @override
  String get notifications => 'Notifications';

  @override
  String get notificationGroupMessages => 'Messages dans les groupes';

  @override
  String get notificationChallengeReminders => 'Rappels de défi';

  @override
  String get notificationChallengeRemindersDesc =>
      'Rappels à 24 heures et 1 heure';

  @override
  String get notificationFriendRequests => 'Demandes d\'amis';

  @override
  String get notificationNewChallenges => 'Nouveaux défis';

  @override
  String get theme => 'Apparence';

  @override
  String get themeSystem => 'Selon le téléphone';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get language => 'Langue';

  @override
  String get helpCenter => 'Aide';

  @override
  String get helpInfo =>
      'Pour toute aide ou retour, contacte-nous à support@crazyreal.app';

  @override
  String get privateAccount => 'Compte privé';

  @override
  String get publicAccount => 'Compte public';

  @override
  String get privateAccountDesc =>
      'Seuls tes amis acceptés voient ton profil et tes défis.';

  @override
  String get publicAccountDesc =>
      'Tout le monde peut voir ton profil et tes défis.';

  @override
  String get comingSoon => 'Bientôt disponible';

  @override
  String get deleteAccountConfirmWord => 'SUPPRIMER';

  @override
  String deleteAccountConfirmPrompt(String word) {
    return 'Pour confirmer, écris $word ci-dessous.';
  }

  @override
  String get deleteAccountConfirmHint => 'Mot de confirmation';

  @override
  String get newGroup => 'Nouveau groupe';

  @override
  String get acceptRequest => 'Accepter';

  @override
  String get messages => 'Messages';

  @override
  String get administration => 'Administration';

  @override
  String get administrationDesc => 'Gérer les défis globaux';

  @override
  String get adminChallengesTitle => 'Défis';

  @override
  String get adminChallengeIdeasTitle => 'Idées de défis';

  @override
  String get adminChallengeIdeasDesc => 'Valider les idées proposées';

  @override
  String get adminChallengeIdeasLoadError =>
      'Impossible de charger les idées de défis.';

  @override
  String get adminNoChallengeIdeas => 'Aucune idée de défi pour le moment';

  @override
  String get adminIdeaPending => 'En attente';

  @override
  String get adminIdeaApproved => 'Validée';

  @override
  String get adminIdeaRejected => 'Non validée';

  @override
  String get adminIdeaApprove => 'Valider';

  @override
  String get adminIdeaReject => 'Refuser';

  @override
  String get adminNewChallenge => 'Nouveau défi';

  @override
  String get adminEditChallenge => 'Modifier le défi';

  @override
  String get adminChallengeTitleLabel => 'Titre';

  @override
  String get adminChallengeDescriptionLabel => 'Description (optionnel)';

  @override
  String get adminChallengeStartLabel => 'Début le';

  @override
  String get adminChallengeTypeLabel => 'Type';

  @override
  String get adminCustomDuration => 'Durée personnalisée';

  @override
  String get adminCustomDurationHint =>
      'Sinon, la durée dépend du type choisi.';

  @override
  String get adminDurationHours => 'Durée en heures';

  @override
  String get adminDurationHoursHint => 'Entre 1 et 8760 heures';

  @override
  String get adminDurationFromType => 'La durée dépend du type choisi.';

  @override
  String get adminCustomEndDate => 'Fin personnalisée';

  @override
  String get adminEndDateRequired =>
      'Choisissez une date et une heure de fin futures.';

  @override
  String get adminChallengeActiveLabel => 'Actif';

  @override
  String get adminTypeWeeklyA => 'Hebdo A (84h)';

  @override
  String get adminTypeWeeklyB => 'Hebdo B (84h)';

  @override
  String get adminTypeSpecial => 'Spécial (24h)';

  @override
  String get adminStatusRunning => 'En cours';

  @override
  String get adminStatusUpcoming => 'À venir';

  @override
  String get adminStatusFinished => 'Terminé';

  @override
  String get adminStatusDisabled => 'Désactivé';

  @override
  String get adminNoChallenges => 'Aucun défi';

  @override
  String get adminNoChallengesHint =>
      'Créez le premier avec le bouton ci-dessous.';

  @override
  String get adminChallengeCreated => 'Défi créé';

  @override
  String get adminChallengeUpdated => 'Défi mis à jour';

  @override
  String get adminChallengeDeleted => 'Défi supprimé';

  @override
  String get adminDeleteConfirmTitle => 'Supprimer ce défi ?';

  @override
  String get adminDeleteConfirmBody => 'Cette action est irréversible.';

  @override
  String get adminTitleRequired => 'Le titre est obligatoire';

  @override
  String adminEndsOn(String date) {
    return 'Fin le $date';
  }

  @override
  String adminPostsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count publications',
      one: '1 publication',
      zero: 'Aucune publication',
    );
    return '$_temp0';
  }

  @override
  String get adminImportFromFile => 'Importer depuis challenges.json';

  @override
  String adminImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count défis importés',
      one: '1 défi importé',
      zero: 'Aucun défi importé',
    );
    return '$_temp0';
  }

  @override
  String get adminLoadError => 'Impossible de charger les défis';

  @override
  String get signInWithGoogle => 'Se connecter avec Google';

  @override
  String get orDivider => 'ou';

  @override
  String viewProfile(String username) {
    return 'Voir le profil de $username';
  }

  @override
  String profilePostsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'défis',
      one: 'défi',
      zero: 'défi',
    );
    return '$_temp0';
  }

  @override
  String profileFriendsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'abonnés',
      one: 'abonné',
      zero: 'abonné',
    );
    return '$_temp0';
  }

  @override
  String get profileNoPosts => 'Aucun défi réalisé pour le moment';

  @override
  String get profilePrivateTitle => 'Ce compte est privé';

  @override
  String get profilePrivateMessage =>
      'Deviens ami avec cette personne pour voir ses défis.';

  @override
  String get profileFollow => 'S\'abonner';

  @override
  String get profileFollowing => 'Abonné';

  @override
  String get profileRequestFriend => 'Demander en ami';

  @override
  String get profileRequestPending => 'Demande envoyée';

  @override
  String get profileLoadError => 'Impossible de charger le profil';

  @override
  String get profilePosts => 'Défis';

  @override
  String get streakCurrent => 'Série en cours';

  @override
  String streakInARow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'défis d\'affilée',
      one: 'défi d\'affilée',
      zero: 'défis d\'affilée',
    );
    return '$_temp0';
  }

  @override
  String get streakBest => 'Record';

  @override
  String get streakAtRisk => 'Série en jeu — poste avant la fin du défi !';

  @override
  String streakTimeLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count heures restantes',
      one: '1 heure restante',
      zero: 'moins d\'une heure restante',
    );
    return '$_temp0';
  }

  @override
  String get streakKeepGoing =>
      'Continue sur le défi en cours pour faire grandir ta série.';

  @override
  String get streakNoChallenge =>
      'Aucun défi en cours — ta série est en sécurité jusqu\'au prochain.';

  @override
  String get streakStartHint =>
      'Poste sur un défi global pour lancer ta série.';

  @override
  String get streakRestartHint =>
      'Ta série est terminée — poste sur le prochain défi pour repartir.';

  @override
  String get topPostsTitle => 'Meilleurs défis';

  @override
  String get topPostsTooltip => 'Meilleurs défis';

  @override
  String get topPeriodWeek => 'Semaine';

  @override
  String get topPeriodMonth => 'Mois';

  @override
  String get topPeriodAll => 'Tout';

  @override
  String get topPostsEmpty => 'Aucun défi terminé n\'a encore reçu de vote.';

  @override
  String get map => 'Carte';

  @override
  String get mapLocationDenied => 'Localisation refusée : affichage de Paris.';

  @override
  String mapChallengesWithin(int count, int radius) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count défis',
      one: '1 défi',
      zero: 'Aucun défi',
    );
    return '$_temp0 à moins de $radius km';
  }

  @override
  String mapDistance(String km) {
    return 'À $km km';
  }

  @override
  String get mapRecenter => 'Recentrer sur ma position';

  @override
  String get adminLatitudeLabel => 'Latitude (optionnel)';

  @override
  String get adminLongitudeLabel => 'Longitude (optionnel)';

  @override
  String get adminLocationInvalid =>
      'Renseigne la latitude et la longitude, ou aucune des deux';

  @override
  String get mapLive => 'En cours';

  @override
  String get mapUpcoming => 'À venir';

  @override
  String mapStartsIn(String time) {
    return 'Commence dans $time';
  }

  @override
  String mapEndsIn(String time) {
    return 'Se termine dans $time';
  }

  @override
  String get mapRegister => 'S\'inscrire';

  @override
  String get mapJoin => 'Rejoindre';

  @override
  String get mapRegistered => 'Inscrit ✓';

  @override
  String get mapSendChallenge => 'Envoyer ton défi';

  @override
  String mapParticipants(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count participants',
      one: '1 participant',
      zero: 'Personne d\'inscrit pour l\'instant',
    );
    return '$_temp0';
  }

  @override
  String mapCompleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count l\'ont réalisé',
      one: '1 l\'a réalisé',
      zero: 'Pas encore réalisé',
    );
    return '$_temp0';
  }

  @override
  String get adminIconLabel => 'Icône sur la carte';

  @override
  String get adminTranslationsTitle => 'Traductions';

  @override
  String get adminTranslationOriginal => 'Original (français)';

  @override
  String get adminTranslationAuto => 'Automatique';

  @override
  String get adminTranslationManual => 'Corrigée à la main';

  @override
  String get adminTranslationMissing => 'Pas traduit : le français est affiché';

  @override
  String get adminTranslationHint =>
      'Les traductions sont faites par DeepL. Une traduction que tu corriges n\'est jamais écrasée, même si le texte français change.';

  @override
  String get adminTranslationResetAuto => 'Revenir à l\'auto';

  @override
  String get adminTranslationSaved => 'Traduction enregistrée';

  @override
  String get adminTranslationResetDone => 'Traduction automatique rétablie';
}
