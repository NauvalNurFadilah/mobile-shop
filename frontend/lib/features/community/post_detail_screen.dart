import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/api_constants.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/cinax_avatar.dart';
import '../../core/widgets/toast_helper.dart';
import '../../models/community_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/community_provider.dart';
import '../camera/camera_capture_screen.dart';

class PostDetailScreen extends StatefulWidget {
  final int postId;
  const PostDetailScreen({super.key, required this.postId});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final _commentCtrl = TextEditingController();
  int? _replyingToCommentId;
  String? _replyingToUsername;
  XFile? _commentImage;
  Uint8List? _commentImageBytes;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CommunityProvider>().loadPostDetail(widget.postId);
    });
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickCommentPhoto() async {
    final file = await Navigator.push<XFile>(
      context,
      MaterialPageRoute(builder: (_) => const CameraCaptureScreen(title: 'Comment Photo')),
    );
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _commentImage = file;
      _commentImageBytes = bytes;
    });
  }

  Future<void> _submitComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) {
      ToastHelper.showError(context, 'Please enter a comment.');
      return;
    }
    setState(() => _sending = true);
    final ok = await context.read<CommunityProvider>().addComment(
          postId: widget.postId,
          commentText: text,
          parentId: _replyingToCommentId,
          images: _commentImage != null ? [_commentImage!] : [],
        );
    if (!mounted) return;
    setState(() => _sending = false);
    if (ok) {
      _commentCtrl.clear();
      setState(() {
        _replyingToCommentId = null;
        _replyingToUsername = null;
        _commentImage = null;
        _commentImageBytes = null;
      });
      ToastHelper.showSuccess(context, 'Comment posted!');
    } else {
      ToastHelper.showError(context, context.read<CommunityProvider>().error ?? 'Failed to post comment.');
    }
  }

  Future<void> _reportPost(PostModel post) async {
    await context.read<CommunityProvider>().service.reportPost(post.id, 'Inappropriate content');
    if (mounted) ToastHelper.showSuccess(context, 'Post reported for moderation review.');
  }

  @override
  Widget build(BuildContext context) {
    final community = context.watch<CommunityProvider>();
    final auth = context.watch<AuthProvider>();
    final baseUrl = auth.apiService.baseUrl;
    final post = community.selectedPost;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Community Post'),
        actions: [
          if (post != null && post.userId == auth.user?.id)
            IconButton(
              tooltip: 'Delete Post',
              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
              onPressed: () async {
                await community.deletePost(post.id);
                if (context.mounted) Navigator.pop(context);
              },
            ),
          if (post != null)
            IconButton(
              tooltip: 'Report Post',
              icon: const Icon(Icons.flag_outlined),
              onPressed: () => _reportPost(post),
            ),
        ],
      ),
      body: community.isLoading && post == null
          ? const Center(child: CircularProgressIndicator())
          : post == null
              ? const Center(child: Text('Post not found.'))
              : Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Card(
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
                                            Text(post.author?.fullName ?? 'Customer',
                                                style: const TextStyle(fontWeight: FontWeight.w700)),
                                            Text('@${post.author?.username ?? 'user'}',
                                                style: const TextStyle(fontSize: 12, color: AppColors.mutedText)),
                                          ],
                                        ),
                                      ),
                                      if (post.author != null && post.author!.id != auth.user?.id)
                                        OutlinedButton(
                                          onPressed: () async {
                                            final res = await community.service.toggleFollowUser(post.author!.id);
                                            if (context.mounted) {
                                              ToastHelper.showSuccess(
                                                context,
                                                res['following'] == true
                                                    ? 'Following @${post.author!.username}'
                                                    : 'Unfollowed @${post.author!.username}',
                                              );
                                            }
                                          },
                                          child: const Text('Follow'),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  Text(post.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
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
                                      const SizedBox(width: 8),
                                      if (post.durationMinutes != null)
                                        Text('${post.durationMinutes} Minutes',
                                            style: const TextStyle(fontSize: 12, color: AppColors.mutedText)),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(post.description, style: const TextStyle(fontSize: 15)),
                                  // Original Post Images stay strictly attached to Post!
                                  ...post.images.map(
                                    (img) => Padding(
                                      padding: const EdgeInsets.only(top: 12),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(14),
                                        child: CachedNetworkImage(
                                          imageUrl: ApiConstants.resolveMediaUrl(baseUrl, img.imagePath),
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      TextButton.icon(
                                        onPressed: () => community.togglePostLike(post.id),
                                        icon: Icon(
                                          post.isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                          color: post.isLiked ? AppColors.danger : AppColors.mutedText,
                                        ),
                                        label: Text('${post.likesCount} Likes'),
                                      ),
                                      const SizedBox(width: 12),
                                      Text('${post.commentsCount} Comments',
                                          style: const TextStyle(color: AppColors.mutedText)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text('Comments & Photo Replies',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 10),
                          ...post.comments.map((c) => _CommentTile(
                                comment: c,
                                baseUrl: baseUrl,
                                currentUserId: auth.user?.id,
                                onReply: () => setState(() {
                                  _replyingToCommentId = c.id;
                                  _replyingToUsername = c.author?.username;
                                }),
                                onLike: () => community.toggleCommentLike(c.id, post.id),
                                onDelete: () async {
                                  await community.service.deleteComment(c.id);
                                  await community.loadPostDetail(post.id);
                                },
                              )),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                      decoration: const BoxDecoration(
                        color: AppColors.white,
                        border: Border(top: BorderSide(color: AppColors.borderLight)),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_replyingToUsername != null)
                              Row(
                                children: [
                                  Text(
                                    'Replying to @$_replyingToUsername',
                                    style: const TextStyle(fontSize: 12, color: AppColors.primaryPurple),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    icon: const Icon(Icons.close, size: 16),
                                    onPressed: () => setState(() {
                                      _replyingToCommentId = null;
                                      _replyingToUsername = null;
                                    }),
                                  ),
                                ],
                              ),
                            if (_commentImageBytes != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.memory(_commentImageBytes!, width: 56, height: 56, fit: BoxFit.cover),
                                    ),
                                    const SizedBox(width: 8),
                                    const Text('Attached comment photo', style: TextStyle(fontSize: 12)),
                                    IconButton(
                                      icon: const Icon(Icons.close, color: AppColors.danger, size: 18),
                                      onPressed: () => setState(() {
                                        _commentImage = null;
                                        _commentImageBytes = null;
                                      }),
                                    ),
                                  ],
                                ),
                              ),
                            Row(
                              children: [
                                IconButton(
                                  tooltip: 'Attach Photo to Comment',
                                  onPressed: _pickCommentPhoto,
                                  icon: const Icon(Icons.add_a_photo_outlined, color: AppColors.primaryPurple),
                                ),
                                Expanded(
                                  child: TextField(
                                    controller: _commentCtrl,
                                    decoration: const InputDecoration(
                                      hintText: 'Write a comment or attach your clothes photo...',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton.filled(
                                  style: IconButton.styleFrom(backgroundColor: AppColors.primaryPurple),
                                  onPressed: _sending ? null : _submitComment,
                                  icon: _sending
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white),
                                        )
                                      : const Icon(Icons.send_rounded, color: AppColors.white),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  final CommentModel comment;
  final String baseUrl;
  final int? currentUserId;
  final VoidCallback onReply;
  final VoidCallback onLike;
  final VoidCallback onDelete;

  const _CommentTile({
    required this.comment,
    required this.baseUrl,
    required this.currentUserId,
    required this.onReply,
    required this.onLike,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CinaxAvatar(
                  photoPath: comment.author?.profilePhoto,
                  apiBaseUrl: baseUrl,
                  fallbackName: comment.author?.fullName ?? 'U',
                  radius: 16,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '@${comment.author?.username ?? 'user'}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                      Text(
                        AppFormatters.formatShortDate(comment.createdAt),
                        style: const TextStyle(fontSize: 11, color: AppColors.mutedText),
                      ),
                    ],
                  ),
                ),
                if (comment.userId == currentUserId)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                    onPressed: onDelete,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(comment.commentText),
            // Comment's own attached photos appear DIRECTLY underneath this comment!
            ...comment.images.map(
              (img) => Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                    imageUrl: ApiConstants.resolveMediaUrl(baseUrl, img.imagePath),
                    height: 160,
                    width: 240,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                TextButton.icon(
                  onPressed: onLike,
                  icon: Icon(
                    comment.isLiked ? Icons.favorite : Icons.favorite_border,
                    size: 16,
                    color: comment.isLiked ? AppColors.danger : AppColors.mutedText,
                  ),
                  label: Text('${comment.likesCount}', style: const TextStyle(fontSize: 12)),
                ),
                TextButton(
                  onPressed: onReply,
                  child: const Text('Reply', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
            if (comment.replies.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 20, top: 6),
                child: Column(
                  children: comment.replies
                      .map(
                        (r) => Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '@${r.author?.username ?? 'user'}',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                              ),
                              const SizedBox(height: 4),
                              Text(r.commentText, style: const TextStyle(fontSize: 13)),
                              ...r.images.map(
                                (img) => Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: CachedNetworkImage(
                                      imageUrl: ApiConstants.resolveMediaUrl(baseUrl, img.imagePath),
                                      height: 120,
                                      width: 180,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
