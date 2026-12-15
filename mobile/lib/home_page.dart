import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

import 'auth/auth_service.dart';
import 'l10n/app_localizations.dart';
import 'models/feed_post.dart';
import 'services/api_exception.dart';
import 'services/feed_service.dart';
import 'services/socket_auth.dart';
import 'top_posts_page.dart';
import 'utils/challenge_locale.dart';
import 'utils/media_url.dart';
import 'widgets/post_card.dart';
import 'widgets/post_card_skeleton.dart';
import 'widgets/paper.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.onUnauthorized,
    this.onPublishTap,
  });

  final VoidCallback onUnauthorized;
  final VoidCallback? onPublishTap;

  @override
  State<HomePage> createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  final FeedService _feedService = FeedService();
  final AuthService _authService = AuthService();

  List<FeedPost> _posts = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _errorMessage;
  String? _challengeSubtitle;
  List<AvailableChallenge> _availableChallenges = [];
  int _selectedChallengeId = -1;
  // 'global' | 'friends' | 'map' (défis géolocalisés de la carte).
  String _feedScope = 'global';
  static const List<String> _feedScopes = ['global', 'friends', 'map'];
  bool _isActive = true;

  IO.Socket? _socket;
  ServerDisconnectReconnector? _socketReconnector;
  Timer? _pollTimer;
  bool _isSubmittingIdea = false;

  static const Duration _pollInterval = Duration(seconds: 25);

  @override
  void initState() {
    super.initState();
    _initSocket();
    refreshFeed(showLoading: true);
    _loadAvailableChallenges();
    _loadChallengeSubtitle();
    _startPolling();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _socketReconnector?.cancel();
    _socket?.dispose();
    super.dispose();
  }

  Future<void> _openIdeaBox(AppLocalizations l10n) async {
    final idea = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.paper.bg,
      builder: (_) => _ChallengeIdeaSheet(l10n: l10n),
    );
    if (idea == null || !mounted || _isSubmittingIdea) return;

    setState(() => _isSubmittingIdea = true);
    try {
      await _feedService.submitChallengeIdea(idea);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.challengeIdeaSuccess)),
      );
    } on UnauthorizedException {
      if (mounted) widget.onUnauthorized();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.challengeIdeaError)),
      );
    } finally {
      if (mounted) setState(() => _isSubmittingIdea = false);
    }
  }

  void setActive(bool active) {
    _isActive = active;
    if (active) {
      refreshFeed(showLoading: false);
      _startPolling();
    } else {
      _pollTimer?.cancel();
    }
  }

  Future<void> refreshFeed({bool showLoading = false}) async {
    if (showLoading && mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    } else if (mounted) {
      setState(() => _isRefreshing = true);
    }

    try {
      final posts = await _feedService.fetchPostsForChallenge(
        _selectedChallengeId == -1 ? null : _selectedChallengeId,
        scope: _selectedChallengeId == -1 ? _feedScope : null,
      );
      if (!mounted) return;

      final visiblePosts = _filterPosts(posts);
      final shouldUpdate = !FeedPost.sameVoteState(_posts, visiblePosts);
      setState(() {
        if (shouldUpdate) {
          _posts = visiblePosts;
        }
        _isLoading = false;
        _isRefreshing = false;
        _errorMessage = null;
      });
    } on UnauthorizedException {
      if (mounted) widget.onUnauthorized();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isRefreshing = false;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _reportPost(int postId) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.reportPostTitle),
        content: Text(l10n.reportPostBody),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.reportPostAction)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _feedService.reportPost(postId);
      await refreshFeed(showLoading: false);
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.reportPostSuccess)));
    } on UnauthorizedException {
      if (mounted) widget.onUnauthorized();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _loadAvailableChallenges() async {
    try {
      final challenges = await _feedService.fetchAvailableChallenges();
      if (!mounted) return;
      setState(() => _availableChallenges = challenges);
      if (_selectedChallengeId == -1) {
        refreshFeed(showLoading: false);
      }
    } on UnauthorizedException {
      if (mounted) widget.onUnauthorized();
    } catch (_) {
      // The feed remains usable if the filter list cannot be loaded.
    }
  }

  void _selectChallenge(int id) {
    if (_selectedChallengeId == id) return;
    setState(() => _selectedChallengeId = id);
    refreshFeed(showLoading: true);
  }

  Future<void> _selectFeedScope(
    BuildContext context,
    AppLocalizations l10n,
    String scope,
  ) async {
    if (_feedScope == scope) {
      // ponytail: pas de sous-filtre par défi pour la carte (non listés dans /challenges/available).
      if (scope != 'map') await _openChallengeMenu(context, l10n);
      return;
    }

    setState(() {
      _feedScope = scope;
      _selectedChallengeId = -1;
    });
    refreshFeed(showLoading: true);
  }

  Future<void> _openChallengeMenu(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final renderBox = context.findRenderObject() as RenderBox;
    final offset = renderBox.localToGlobal(Offset.zero);
    final selectedId = await showMenu<int>(
      context: context,
      color: context.paper.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      position: RelativeRect.fromLTRB(
        offset.dx,
        offset.dy + renderBox.size.height,
        offset.dx + renderBox.size.width,
        0,
      ),
      items: [
        PopupMenuItem<int>(
          value: -1,
          child: Text(
            l10n.feedAllChallenges,
            style: TextStyle(color: context.paper.ink),
          ),
        ),
        ..._availableChallenges
            .where(_inScope)
            .map(
              (challenge) => PopupMenuItem<int>(
                value: challenge.id,
                child: Text(
                  challenge.label(
                    l10n.feedGlobalChallenge,
                    l10n.feedFriendChallenge,
                  ),
                  style: TextStyle(color: context.paper.ink),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
      ],
    );

    if (selectedId != null) {
      _selectChallenge(selectedId);
    }
  }

  List<FeedPost> _filterPosts(List<FeedPost> posts) {
    if (_selectedChallengeId != -1) {
      return posts
          .where((post) => post.challenge?.id == _selectedChallengeId)
          .toList();
    }

    // Les défis de la carte ne sont pas dans _availableChallenges : le
    // backend a déjà filtré via scope=map.
    if (_feedScope == 'map') return posts;

    final challengeIds = _availableChallenges
        .where(_inScope)
        .map((challenge) => challenge.id)
        .toSet();
    return posts
        .where((post) => challengeIds.contains(post.challenge?.id))
        .toList();
  }

  Future<void> _loadChallengeSubtitle() async {
    final challenge = await _feedService.fetchCurrentChallenge();
    if (!mounted || challenge == null) return;

    final subtitle = challenge.description.isNotEmpty
        ? challenge.description
        : challenge.title;

    if (subtitle.isEmpty) return;

    setState(() => _challengeSubtitle = subtitle);
  }

  void _initSocket() {
    // Le serveur n'envoie à chaque socket que les posts que son utilisateur
    // a le droit de voir : il lui faut donc le token.
    final socket = IO.io(
      '$apiBaseUrl/feed',
      authenticatedSocketOptions(_authService)
          .enableReconnection()
          .disableAutoConnect()
          .build(),
    );
    _socket = socket;
    _socketReconnector =
        ServerDisconnectReconnector(socket, _authService, 'feed-socket');

    socket.on('newPost', _handleNewPost);
    socket.connect();
  }

  void _handleNewPost(dynamic data) {
    if (!_isActive || !mounted) return;

    try {
      final json = Map<String, dynamic>.from(data as Map);
      // Le socket diffuse le même post à tout le monde : on traduit le défi
      // ici, comme le backend le fait pour les réponses HTTP.
      final challenge = json['challenge'];
      if (challenge is Map) {
        json['challenge'] =
            localizeChallengeJson(Map<String, dynamic>.from(challenge));
      }
      final post = FeedPost.fromJson(json);
      if (!_isPostVisibleForCurrentFilter(post)) return;
      if (_posts.any((existing) => existing.id == post.id)) return;

      setState(() {
        _posts = [post, ..._posts];
        _errorMessage = null;
      });
    } catch (_) {
      refreshFeed(showLoading: false);
    }
  }

  bool _isPostVisibleForCurrentFilter(FeedPost post) {
    final challengeId = post.challenge?.id;
    if (challengeId == null) return false;
    if (_selectedChallengeId != -1) {
      return challengeId == _selectedChallengeId;
    }

    return _availableChallenges.any(
      (challenge) => challenge.id == challengeId && _inScope(challenge),
    );
  }

  bool _inScope(AvailableChallenge challenge) => switch (_feedScope) {
        'global' => challenge.isGlobal,
        'friends' => !challenge.isGlobal,
        _ => false,
      };

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_pollInterval, (_) {
      if (_isActive && mounted) {
        refreshFeed(showLoading: false);
      }
    });
  }

  Future<void> _toggleUpvote(int postId) async {
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index == -1) return;

    final original = _posts[index];
    final wasUpvoted = original.hasUpvoted;

    setState(() {
      _posts[index] = original.copyWith(
        hasUpvoted: !wasUpvoted,
        upvoteCount: original.upvoteCount + (wasUpvoted ? -1 : 1),
      );
    });

    try {
      final post = wasUpvoted
          ? await _feedService.removeUpvote(postId)
          : await _feedService.upvotePost(postId);
      if (!mounted) return;
      setState(() => _posts[index] = post);
    } on UnauthorizedException {
      if (!mounted) return;
      setState(() => _posts[index] = original);
      widget.onUnauthorized();
    } catch (_) {
      if (!mounted) return;
      setState(() => _posts[index] = original);
    }
  }

  Future<FeedPost> _toggleReaction(int postId, String emoji) async {
    final post = _posts.firstWhere((item) => item.id == postId);
    final reaction = post.reactions.firstWhere(
      (item) => item.emoji == emoji,
      orElse: () => const FeedReaction(
        emoji: '',
        count: 0,
        reactedByMe: false,
      ),
    );
    final updated = reaction.reactedByMe
        ? await _feedService.removeReaction(postId, emoji)
        : await _feedService.addReaction(postId, emoji);
    if (!mounted) return updated;
    final index = _posts.indexWhere((item) => item.id == postId);
    if (index != -1) setState(() => _posts[index] = updated);
    return updated;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: context.paper.bg,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.appTitle, style: _titleStyle()),
            if (_selectedChallengeId != -1 && _challengeSubtitle != null)
              Text(
                _challengeSubtitle!,
                style: _mutedStyle(fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.emoji_events_outlined, color: context.paper.ink),
            tooltip: l10n.topPostsTooltip,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    TopPostsPage(onUnauthorized: widget.onUnauthorized),
              ),
            ),
          ),
          IconButton(
            onPressed: _isSubmittingIdea ? null : () => _openIdeaBox(l10n),
            tooltip: l10n.challengeIdeaOpen,
            icon: _isSubmittingIdea
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    Icons.lightbulb_outline,
                    color: context.paper.accent,
                  ),
          ),
          if (_isRefreshing)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              icon: Icon(Icons.refresh, color: context.paper.ink),
              onPressed: () => refreshFeed(showLoading: false),
              tooltip: l10n.feedRefresh,
            ),
        ],
      ),
      body: Column(
        children: [
          _buildChallengeFilter(l10n),
          Expanded(child: _buildBody(l10n)),
        ],
      ),
    );
  }

  Widget _buildChallengeFilter(AppLocalizations l10n) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      color: context.paper.bg,
      child: Column(
        children: [
          Builder(
            builder: (filterContext) => ToggleButtons(
              isSelected: [for (final s in _feedScopes) s == _feedScope],
              onPressed: (index) =>
                  _selectFeedScope(filterContext, l10n, _feedScopes[index]),
              borderRadius: BorderRadius.circular(8),
              selectedColor: context.paper.bg,
              fillColor: context.paper.ink,
              color: context.paper.ink,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(l10n.feedGlobalChallenge),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(l10n.feedFriendChallenge),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(l10n.map),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(AppLocalizations l10n) {
    if (_isLoading) {
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        itemCount: 3,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (_, __) => const PostCardSkeleton(),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.cloud_off_outlined,
                  size: 48,
                  color: context.paper.inkMuted.withValues(alpha: 0.8)),
              const SizedBox(height: 16),
              Text(
                l10n.feedLoadError,
                style: _mutedStyle(),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => refreshFeed(showLoading: true),
                style: FilledButton.styleFrom(
                  backgroundColor: context.paper.ink,
                  foregroundColor: context.paper.bg,
                ),
                child: Text(l10n.feedRetry),
              ),
            ],
          ),
        ),
      );
    }

    if (_posts.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => refreshFeed(showLoading: false),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 80),
            Icon(Icons.photo_camera_outlined,
                size: 64, color: context.paper.inkMuted.withValues(alpha: 0.7)),
            const SizedBox(height: 16),
            Center(child: Text(l10n.noPostsYet, style: _mutedStyle())),
            const SizedBox(height: 8),
            Center(
              child: Text(
                l10n.publishFirstPostHint,
                style: _mutedStyle(fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 24),
            if (widget.onPublishTap != null)
              Center(
                child: FilledButton.icon(
                  onPressed: widget.onPublishTap,
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: Text(l10n.publishFirstPost),
                  style: FilledButton.styleFrom(
                    backgroundColor: context.paper.ink,
                    foregroundColor: context.paper.bg,
                  ),
                ),
              ),
            const SizedBox(height: 120),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => refreshFeed(showLoading: false),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        itemCount: _posts.length,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          final post = _posts[index];
          return PostCard(
            post: post,
            unknownUserLabel: l10n.unknownUser,
            onUpvote: () => _toggleUpvote(post.id),
            onReaction: (emoji) => _toggleReaction(post.id, emoji),
            onReport: () => _reportPost(post.id),
          );
        },
      ),
    );
  }

  TextStyle _titleStyle() {
    return GoogleFonts.dmSerifDisplay(
      color: context.paper.ink,
      fontSize: 24,
      letterSpacing: 0.2,
    );
  }

  TextStyle _mutedStyle({double fontSize = 14}) {
    return GoogleFonts.karla(
      color: context.paper.inkMuted,
      fontSize: fontSize,
    );
  }
}

class _ChallengeIdeaSheet extends StatefulWidget {
  const _ChallengeIdeaSheet({required this.l10n});

  final AppLocalizations l10n;

  @override
  State<_ChallengeIdeaSheet> createState() => _ChallengeIdeaSheetState();
}

class _ChallengeIdeaSheetState extends State<_ChallengeIdeaSheet> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.challengeIdeaTitle,
            style: GoogleFonts.dmSerifDisplay(
              color: context.paper.ink,
              fontSize: 24,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.challengeIdeaDescription,
            style:
                GoogleFonts.karla(color: context.paper.inkMuted, fontSize: 14),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            autocorrect: true,
            enableSuggestions: true,
            maxLength: 500,
            maxLines: 5,
            textInputAction: TextInputAction.newline,
            decoration: InputDecoration(
              hintText: l10n.challengeIdeaHint,
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.65),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () {
              final idea = _controller.text.trim();
              if (idea.length < 3) return;
              Navigator.of(context).pop(idea);
            },
            icon: const Icon(Icons.send_outlined),
            label: Text(l10n.challengeIdeaSend),
            style: FilledButton.styleFrom(
              backgroundColor: context.paper.ink,
              foregroundColor: context.paper.bg,
            ),
          ),
        ],
      ),
    );
  }
}
