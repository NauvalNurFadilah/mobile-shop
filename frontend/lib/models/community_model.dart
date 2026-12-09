import 'user_model.dart';

class PostImageModel {
  final int id;
  final int postId;
  final String imagePath;

  PostImageModel({required this.id, required this.postId, required this.imagePath});

  factory PostImageModel.fromJson(Map<String, dynamic> json) {
    return PostImageModel(
      id: (json['id'] as num).toInt(),
      postId: (json['post_id'] as num?)?.toInt() ?? 0,
      imagePath: json['image_path']?.toString() ?? '',
    );
  }
}

class CommentImageModel {
  final int id;
  final int commentId;
  final String imagePath;

  CommentImageModel({required this.id, required this.commentId, required this.imagePath});

  factory CommentImageModel.fromJson(Map<String, dynamic> json) {
    return CommentImageModel(
      id: (json['id'] as num).toInt(),
      commentId: (json['comment_id'] as num?)?.toInt() ?? 0,
      imagePath: json['image_path']?.toString() ?? '',
    );
  }
}

class CommentModel {
  final int id;
  final int postId;
  final int userId;
  final int? parentId;
  final String commentText;
  final UserModel? author;
  final List<CommentImageModel> images;
  final List<CommentModel> replies;
  final int likesCount;
  final bool isLiked;
  final DateTime? createdAt;

  CommentModel({
    required this.id,
    required this.postId,
    required this.userId,
    this.parentId,
    required this.commentText,
    this.author,
    this.images = const [],
    this.replies = const [],
    this.likesCount = 0,
    this.isLiked = false,
    this.createdAt,
  });

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    return CommentModel(
      id: (json['id'] as num).toInt(),
      postId: (json['post_id'] as num?)?.toInt() ?? 0,
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      parentId: (json['parent_id'] as num?)?.toInt(),
      commentText: json['comment_text']?.toString() ?? '',
      author: json['author'] is Map<String, dynamic>
          ? UserModel.fromJson(json['author'] as Map<String, dynamic>)
          : null,
      images: (json['images'] as List?)
              ?.map((e) => CommentImageModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      replies: (json['replies'] as List?)
              ?.map((e) => CommentModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      likesCount: (json['likes_count'] as num?)?.toInt() ?? 0,
      isLiked: json['is_liked'] == true,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
    );
  }
}

class PostModel {
  final int id;
  final int userId;
  final int? serviceId;
  final int? orderId;
  final String title;
  final String description;
  final String? serviceName;
  final int rating;
  final int? durationMinutes;
  final bool isVerifiedOrder;
  final UserModel? author;
  final List<PostImageModel> images;
  final List<CommentModel> comments;
  final int likesCount;
  final int commentsCount;
  final bool isLiked;
  final DateTime? createdAt;

  PostModel({
    required this.id,
    required this.userId,
    this.serviceId,
    this.orderId,
    required this.title,
    required this.description,
    this.serviceName,
    this.rating = 5,
    this.durationMinutes,
    this.isVerifiedOrder = false,
    this.author,
    this.images = const [],
    this.comments = const [],
    this.likesCount = 0,
    this.commentsCount = 0,
    this.isLiked = false,
    this.createdAt,
  });

  factory PostModel.fromJson(Map<String, dynamic> json) {
    return PostModel(
      id: (json['id'] as num).toInt(),
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      serviceId: (json['service_id'] as num?)?.toInt(),
      orderId: (json['order_id'] as num?)?.toInt(),
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      serviceName: json['service_name']?.toString(),
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      durationMinutes: (json['duration_minutes'] as num?)?.toInt(),
      isVerifiedOrder: json['is_verified_order'] == true,
      author: json['author'] is Map<String, dynamic>
          ? UserModel.fromJson(json['author'] as Map<String, dynamic>)
          : null,
      images: (json['images'] as List?)
              ?.map((e) => PostImageModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      comments: (json['comments'] as List?)
              ?.map((e) => CommentModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      likesCount: (json['likes_count'] as num?)?.toInt() ?? 0,
      commentsCount: (json['comments_count'] as num?)?.toInt() ?? 0,
      isLiked: json['is_liked'] == true,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
    );
  }
}
