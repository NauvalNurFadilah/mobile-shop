import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/community_model.dart';
import '../services/api_service.dart';
import '../services/community_service.dart';

class CommunityProvider extends ChangeNotifier {
  final ApiService apiService;
  late final CommunityService _service;

  CommunityProvider(this.apiService) {
    _service = CommunityService(apiService);
  }

  List<PostModel> posts = [];
  PostModel? selectedPost;
  String currentSort = 'recent';
  String searchQuery = '';
  bool isLoading = false;
  String? error;

  CommunityService get service => _service;

  Future<void> loadPosts({String? sort, String? search}) async {
    if (sort != null) currentSort = sort;
    if (search != null) searchQuery = search;

    isLoading = true;
    error = null;
    notifyListeners();
    try {
      posts = await _service.getPosts(sort: currentSort, search: searchQuery);
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadPostDetail(int postId) async {
    isLoading = true;
    notifyListeners();
    try {
      selectedPost = await _service.getPostDetail(postId);
      error = null;
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<PostModel?> publishPost({
    required String title,
    required String description,
    required int rating,
    int? durationMinutes,
    int? serviceId,
    String? serviceName,
    int? orderId,
    List<XFile> images = const [],
  }) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final post = await _service.createPost(
        title: title,
        description: description,
        rating: rating,
        durationMinutes: durationMinutes,
        serviceId: serviceId,
        serviceName: serviceName,
        orderId: orderId,
        images: images,
      );
      posts.insert(0, post);
      return post;
    } catch (e) {
      error = e.toString();
      return null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> togglePostLike(int postId) async {
    try {
      await _service.togglePostLike(postId);
      await loadPosts();
      if (selectedPost?.id == postId) {
        await loadPostDetail(postId);
      }
    } catch (e) {
      error = e.toString();
      notifyListeners();
    }
  }

  Future<bool> addComment({
    required int postId,
    required String commentText,
    int? parentId,
    List<XFile> images = const [],
  }) async {
    try {
      await _service.createComment(
        postId: postId,
        commentText: commentText,
        parentId: parentId,
        images: images,
      );
      await loadPostDetail(postId);
      await loadPosts();
      return true;
    } catch (e) {
      error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> toggleCommentLike(int commentId, int postId) async {
    try {
      await _service.toggleCommentLike(commentId);
      await loadPostDetail(postId);
    } catch (_) {}
  }

  Future<void> deletePost(int postId) async {
    try {
      await _service.deletePost(postId);
      posts.removeWhere((p) => p.id == postId);
      notifyListeners();
    } catch (e) {
      error = e.toString();
      notifyListeners();
    }
  }
}
