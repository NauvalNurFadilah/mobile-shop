import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/constants/api_constants.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/cinax_avatar.dart';
import '../../providers/auth_provider.dart';
import '../../providers/community_provider.dart';
import 'create_post_screen.dart';

class CommunityFeedScreen extends StatefulWidget {
  const CommunityFeedScreen({super.key});

  @override
  State<CommunityFeedScreen> createState() => _CommunityFeedScreenState();
}

class _CommunityFeedScreenState extends State<CommunityFeedScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CommunityProvider>().loadPosts();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final community = context.watch<CommunityProvider>();
    final baseUrl = context.read<AuthProvider>().apiService.baseUrl;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onSubmitted: (val) => community.loadPosts(search: val.trim()),
                    decoration: InputDecoration(
                      hintText: 'Search CINAX Community...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchCtrl.clear();
                                community.loadPosts(search: '');
                              },
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed: () async {
                    final created = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(builder: (_) => const CreatePostScreen()),
                    );
                    if (created == true && mounted) {
                      community.loadPosts();
                    }
                  },
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('Post'),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                _SortChip('Recent Posts', 'recent', community.currentSort, (s) => community.loadPosts(sort: s)),
                const SizedBox(width: 8),
                _SortChip('Popular Posts', 'popular', community.currentSort, (s) => community.loadPosts(sort: s)),
                const SizedBox(width: 8),
                _SortChip('Highest Rated', 'highest_rated', community.currentSort, (s) => community.loadPosts(sort: s)),
              ],
            ),
          ),
          Expanded(
            child: community.isLoading && community.posts.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : community.posts.isEmpty
                    ? const Center(child: Text('No community posts yet. Share your laundry experience!'))
                    : RefreshIndicator(
                        onRefresh: () => community.loadPosts(),
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: community.posts.length,
                          itemBuilder: (_, i) {
                            final post = community.posts[i];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 14),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () => context.push('/community/${post.id}'),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          CinaxAvatar(
                                            photoPath: post.author?.profilePhoto,
                                            apiBaseUrl: baseUrl,
                                            fallbackName: post.author?.fullName ?? 'U',
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  post.author?.fullName ?? 'Customer',
                                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                                ),
                                                Text(
                                                  '@${post.author?.username ?? 'user'} • ${AppFormatters.formatShortDate(post.createdAt)}',
                                                  style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: post.isVerifiedOrder
                                                  ? AppColors.success.withValues(alpha: 0.12)
                                                  : AppColors.softPurple,
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              post.isVerifiedOrder ? 'Verified Order' : 'User Experience',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: post.isVerifiedOrder
                                                    ? AppColors.success
                                                    : AppColors.primaryPurple,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        post.title,
                                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          ...List.generate(
                                            5,
                                            (idx) => Icon(
                                              idx < post.rating ? Icons.star_rounded : Icons.star_border_rounded,
                                              color: Colors.amber,
                                              size: 18,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text('${post.rating}/5',
                                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                                          if (post.serviceName != null) ...[
                                            const SizedBox(width: 10),
                                            Text('• ${post.serviceName}',
                                                style: const TextStyle(color: AppColors.primaryPurple, fontSize: 12)),
                                          ],
                                          if (post.durationMinutes != null) ...[
                                            const SizedBox(width: 8),
                                            Text('• ${post.durationMinutes} min',
                                                style: const TextStyle(color: AppColors.mutedText, fontSize: 12)),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(post.description),
                                      if (post.images.isNotEmpty) ...[
                                        const SizedBox(height: 12),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(14),
                                          child: CachedNetworkImage(
                                            imageUrl: ApiConstants.resolveMediaUrl(
                                              baseUrl,
                                              post.images.first.imagePath,
                                            ),
                                            height: 210,
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          InkWell(
                                            onTap: () => community.togglePostLike(post.id),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  post.isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                                  color: post.isLiked ? AppColors.danger : AppColors.mutedText,
                                                  size: 20,
                                                ),
                                                const SizedBox(width: 4),
                                                Text('${post.likesCount}'),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 20),
                                          Row(
                                            children: [
                                              const Icon(Icons.chat_bubble_outline_rounded,
                                                  color: AppColors.mutedText, size: 19),
                                              const SizedBox(width: 4),
                                              Text('${post.commentsCount} Comments'),
                                            ],
                                          ),
                                          const Spacer(),
                                          IconButton(
                                            onPressed: () {
                                              Share.share(
                                                '${post.title} — ${post.description} (DEMO CINAX Community)',
                                              );
                                            },
                                            icon: const Icon(Icons.share_outlined, size: 20, color: AppColors.mutedText),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  final String label;
  final String value;
  final String current;
  final ValueChanged<String> onTap;
  const _SortChip(this.label, this.value, this.current, this.onTap);

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: value == current,
      onSelected: (_) => onTap(value),
    );
  }
}
