import 'package:image_picker/image_picker.dart';
import '../models/community_model.dart';
import 'api_service.dart';

class CommunityService {
  final ApiService _api;
  CommunityService(this._api);

  Future<List<PostModel>> getPosts({
    String sort = 'recent',
    String search = '',
    int page = 1,
  }) async {
    final res = await _api.get('/community/posts', query: {
      'sort': sort,
      if (search.isNotEmpty) 'search': search,
      'page': page,
    });
    return (res['data'] as List).map((e) => PostModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<PostModel> getPostDetail(int postId) async {
    final res = await _api.get('/community/posts/$postId');
    return PostModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<PostModel> createPost({
    required String title,
    required String description,
    required int rating,
    int? durationMinutes,
    int? serviceId,
    String? serviceName,
    int? orderId,
    List<XFile> images = const [],
  }) async {
    final fields = <String, dynamic>{
      'title': title,
      'description': description,
      'rating': rating.toString(),
      if (durationMinutes != null) 'duration_minutes': durationMinutes.toString(),
      if (serviceId != null) 'service_id': serviceId.toString(),
      if (serviceName != null) 'service_name': serviceName,
      if (orderId != null) 'order_id': orderId.toString(),
    };

    final res = images.isNotEmpty
        ? await _api.uploadMultipart('/community/posts',
            fields: fields, fileField: 'images', files: images)
        : await _api.post('/community/posts', data: fields);
    return PostModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<PostModel> updatePost({
    required int postId,
    required String title,
    required String description,
    required int rating,
    int? durationMinutes,
  }) async {
    final res = await _api.put('/community/posts/$postId', data: {
      'title': title,
      'description': description,
      'rating': rating,
      if (durationMinutes != null) 'duration_minutes': durationMinutes,
    });
    return PostModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> deletePost(int postId) => _api.delete('/community/posts/$postId');

  Future<Map<String, dynamic>> togglePostLike(int postId) async {
    final res = await _api.post('/community/posts/$postId/like');
    return res['data'] as Map<String, dynamic>;
  }

  Future<CommentModel> createComment({
    required int postId,
    required String commentText,
    int? parentId,
    List<XFile> images = const [],
  }) async {
    final fields = <String, dynamic>{
      'comment_text': commentText,
      if (parentId != null) 'parent_id': parentId.toString(),
    };
    final res = images.isNotEmpty
        ? await _api.uploadMultipart('/community/posts/$postId/comments',
            fields: fields, fileField: 'images', files: images)
        : await _api.post('/community/posts/$postId/comments', data: fields);
    return CommentModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> deleteComment(int commentId) => _api.delete('/community/comments/$commentId');

  Future<Map<String, dynamic>> toggleCommentLike(int commentId) async {
    final res = await _api.post('/community/comments/$commentId/like');
    return res['data'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> toggleFollowUser(int userId) async {
    final res = await _api.post('/community/users/$userId/follow');
    return res['data'] as Map<String, dynamic>;
  }

  Future<void> reportPost(int postId, String reason, {String? details}) async {
    await _api.post('/community/posts/$postId/report', data: {
      'reason': reason,
      if (details != null) 'details': details,
    });
  }

  Future<void> reportComment(int commentId, String reason, {String? details}) async {
    await _api.post('/community/comments/$commentId/report', data: {
      'reason': reason,
      if (details != null) 'details': details,
    });
  }
}
