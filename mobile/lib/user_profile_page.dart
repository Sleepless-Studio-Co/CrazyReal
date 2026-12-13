import 'package:flutter/material.dart';

import 'l10n/app_localizations.dart';
import 'models/feed_post.dart';
import 'services/api_exception.dart';
import 'services/feed_service.dart';
import 'services/friend_service.dart';
import 'utils/media_url.dart';
import 'widgets/paper.dart';
import 'widgets/post_card.dart';
import 'widgets/profile_header.dart';
import 'widgets/streak_card.dart';

/// Public profile: avatar, counters and an Instagram-like grid of the
/// challenges the user completed. Tapping a tile opens the scrollable list.
class UserProfilePage extends StatefulWidget {
  const UserProfilePage({super.key, required this.userId});

  final int userId;

  static Future<void> open(BuildContext context, int userId) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => UserProfilePage(userId: userId)),
    );
  }

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
  final FeedService _feedService = FeedService();
  final FriendService _friendService = FriendService();
  UserProfile? _profile;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final profile = await _feedService.fetchUserProfile(widget.userId);
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is ApiException ? e.message : e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final profile = _profile;

    return Scaffold(
      backgroundColor: context.paper.bg,
      appBar: paperAppBar(
        context,
        title: profile?.user.username ?? '',
        actions: profile == null || profile.isSelf
            ? null
            : [
                PopupMenuButton<String>(
                  onSelected: (value) async {
                    if (value != 'block') return;
                    try {
                      await _friendService.blockUser(profile.user.username);
                      if (mounted) Navigator.of(context).pop();
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(e.toString())),
                        );
                      }
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'block',
                      child: Text(l10n.blockUser),
                    ),
                  ],
                ),
              ],
      ),
      body: profile == null
          ? (_error == null
              ? Center(
                  child: CircularProgressIndicator(color: context.paper.accent),
                )
              : PaperEmptyState(
                  icon: Icons.cloud_off_outlined,
                  title: l10n.profileLoadError,
                  message: _error,
                  action: FilledButton.tonalIcon(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh),
                    label: Text(l10n.refresh),
                  ),
                ))
          : RefreshIndicator(
              onRefresh: _load,
              color: context.paper.accent,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: ProfileHeader(
                      username: profile.user.username,
                      avatarUrl: profile.user.avatarUrl,
                      avatarKey: profile.user.avatarKey,
                      isPrivate: profile.isPrivate,
                      friendCount: profile.friendCount,
                      challengeCount: profile.isLocked
                          ? null
                          : (profile.streak?.participatedEditions ??
                              profile.posts.length),
                      action:
                          profile.isSelf ||
                              profile.friendshipStatus == 'BLOCKED'
                          ? null
                          : _FollowButton(profile: profile, onChanged: _load),
                    ),
                  ),
                  if (!profile.isLocked && profile.streak != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                        child: StreakCard(streak: profile.streak!),
                      ),
                    ),
                  ..._buildContent(context, l10n, profile),
                ],
              ),
            ),
    );
  }

  List<Widget> _buildContent(
    BuildContext context,
    AppLocalizations l10n,
    UserProfile profile,
  ) {
    if (profile.isLocked || profile.posts.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32, 40, 32, 32),
            child: Column(
              children: [
                Icon(
                  profile.isLocked
                      ? Icons.lock_outline
                      : Icons.photo_camera_outlined,
                  size: 56,
                  color: context.paper.inkMuted.withValues(alpha: 0.75),
                ),
                const SizedBox(height: 16),
                Text(
                  profile.isLocked
                      ? l10n.profilePrivateTitle
                      : l10n.profileNoPosts,
                  style: paperValue(context, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
                if (profile.isLocked) ...[
                  const SizedBox(height: 8),
                  Text(
                    l10n.profilePrivateMessage,
                    style: paperMuted(context, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 28),
        sliver: SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 3,
            crossAxisSpacing: 3,
            childAspectRatio: 4 / 5,
          ),
          itemCount: profile.posts.length,
          itemBuilder: (context, index) => _GridTile(
            post: profile.posts[index],
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => _ProfilePostsPage(
                  username: profile.user.username,
                  posts: profile.posts,
                  initialIndex: index,
                ),
              ),
            ),
          ),
        ),
      ),
    ];
  }
}

/// Public account: follow at once. Private account: friend request.
/// ponytail: no unfollow yet, add a DELETE /friends endpoint when needed.
class _FollowButton extends StatefulWidget {
  const _FollowButton({required this.profile, required this.onChanged});

  final UserProfile profile;
  final Future<void> Function() onChanged;

  @override
  State<_FollowButton> createState() => _FollowButtonState();
}

class _FollowButtonState extends State<_FollowButton> {
  bool _busy = false;

  Future<void> _send() async {
    setState(() => _busy = true);
    try {
      await FriendService().sendRequest(widget.profile.user.username);
      await widget.onChanged();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : e.toString())),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final profile = widget.profile;

    // Disabled buttons default to a faded color that fails the contrast audit.
    final statusStyle = OutlinedButton.styleFrom(
      disabledForegroundColor: context.paper.inkMuted,
    );
    if (profile.isFriend) {
      return OutlinedButton.icon(
        onPressed: null,
        style: statusStyle,
        icon: const Icon(Icons.check),
        label: Text(l10n.profileFollowing),
      );
    }
    if (profile.friendshipStatus == 'PENDING') {
      return OutlinedButton.icon(
        onPressed: null,
        style: statusStyle,
        icon: const Icon(Icons.schedule),
        label: Text(l10n.profileRequestPending),
      );
    }
    return FilledButton.icon(
      onPressed: _busy ? null : _send,
      style: FilledButton.styleFrom(backgroundColor: context.paper.accent),
      icon: Icon(
        profile.isPrivate ? Icons.person_add_alt_1 : Icons.add,
      ),
      label: Text(
        profile.isPrivate ? l10n.profileRequestFriend : l10n.profileFollow,
      ),
    );
  }
}

class _GridTile extends StatelessWidget {
  const _GridTile({required this.post, required this.onTap});

  final FeedPost post;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final url = resolveMediaUrl(post.photoUrl) ?? '';
    final title = post.challenge?.title ?? '';

    return Semantics(
      button: true,
      label: title,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Material(
          color: context.paper.placeholder,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // ponytail: videos show a placeholder, generate server-side
                // thumbnails if the grid needs real previews.
                if (post.isVideo)
                  const ColoredBox(color: Color(0xFF2A211C))
                else
                  Hero(
                    tag: 'post-photo-${post.id}',
                    child: Image.network(
                      url,
                      fit: BoxFit.cover,
                      cacheWidth: 400,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.broken_image_outlined,
                        color: context.paper.inkMuted,
                      ),
                    ),
                  ),
                if (post.isVideo)
                  const Positioned(
                    top: 6,
                    right: 6,
                    child: Icon(
                      Icons.play_circle_fill,
                      color: Colors.white,
                      size: 20,
                      shadows: [Shadow(blurRadius: 6, color: Colors.black45)],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-width scrollable list of a profile's posts, opened on the tapped one.
class _ProfilePostsPage extends StatefulWidget {
  const _ProfilePostsPage({
    required this.username,
    required this.posts,
    required this.initialIndex,
  });

  final String username;
  // ponytail: shared with the grid page and mutated in place on upvote, so
  // reopening the list keeps the vote state without a refetch.
  final List<FeedPost> posts;
  final int initialIndex;

  @override
  State<_ProfilePostsPage> createState() => _ProfilePostsPageState();
}

class _ProfilePostsPageState extends State<_ProfilePostsPage> {
  final FeedService _feedService = FeedService();
  final Key _centerKey = UniqueKey();

  Future<void> _toggleUpvote(int index) async {
    final posts = widget.posts;
    final original = posts[index];
    final wasUpvoted = original.hasUpvoted;

    setState(() {
      posts[index] = original.copyWith(
        hasUpvoted: !wasUpvoted,
        upvoteCount: original.upvoteCount + (wasUpvoted ? -1 : 1),
      );
    });

    try {
      final post = wasUpvoted
          ? await _feedService.removeUpvote(original.id)
          : await _feedService.upvotePost(original.id);
      if (!mounted) return;
      setState(() => posts[index] = post);
    } catch (_) {
      if (!mounted) return;
      setState(() => posts[index] = original);
    }
  }

  Widget _card(AppLocalizations l10n, int index) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: PostCard(
        post: widget.posts[index],
        unknownUserLabel: l10n.unknownUser,
        onUpvote: () => _toggleUpvote(index),
        linkAvatarToProfile: false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final start = widget.initialIndex;

    return Scaffold(
      backgroundColor: context.paper.bg,
      appBar: paperAppBar(
        context,
        title: l10n.profilePosts,
        subtitle: widget.username,
      ),
      // Two slivers around a `center` key: the list opens exactly on the
      // tapped post while staying lazily built in both directions.
      body: CustomScrollView(
        center: _centerKey,
        slivers: [
          SliverList.builder(
            itemCount: start,
            itemBuilder: (_, i) => _card(l10n, start - 1 - i),
          ),
          SliverPadding(
            key: _centerKey,
            padding: const EdgeInsets.only(bottom: 28),
            sliver: SliverList.builder(
              itemCount: widget.posts.length - start,
              itemBuilder: (_, i) => _card(l10n, start + i),
            ),
          ),
        ],
      ),
    );
  }
}
