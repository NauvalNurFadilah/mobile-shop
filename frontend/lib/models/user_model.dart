class UserModel {
  final int id;
  final int roleId;
  final String role;
  final String fullName;
  final String username;
  final String email;
  final String phoneNumber;
  final String? address;
  final String? location;
  final String? bio;
  final String? profilePhoto;
  final String? coverPhoto;
  final bool isActive;
  final bool emailVerified;
  final DateTime? createdAt;
  final int followersCount;
  final int followingCount;
  final int postsCount;
  final int ordersCount;

  UserModel({
    required this.id,
    this.roleId = 3,
    this.role = 'user',
    required this.fullName,
    required this.username,
    required this.email,
    required this.phoneNumber,
    this.address,
    this.location,
    this.bio,
    this.profilePhoto,
    this.coverPhoto,
    this.isActive = true,
    this.emailVerified = false,
    this.createdAt,
    this.followersCount = 0,
    this.followingCount = 0,
    this.postsCount = 0,
    this.ordersCount = 0,
  });

  bool get isAdmin => role == 'admin' || role == 'super_admin';
  bool get isSuperAdmin => role == 'super_admin';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    String parsedRole = 'user';
    if (json['role'] is String) {
      parsedRole = json['role'] as String;
    } else if (json['role'] is Map && json['role']['name'] != null) {
      parsedRole = json['role']['name'].toString();
    }

    return UserModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      roleId: (json['role_id'] as num?)?.toInt() ?? 3,
      role: parsedRole,
      fullName: json['full_name']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phoneNumber: json['phone_number']?.toString() ?? '',
      address: json['address']?.toString(),
      location: json['location']?.toString(),
      bio: json['bio']?.toString(),
      profilePhoto: json['profile_photo']?.toString(),
      coverPhoto: json['cover_photo']?.toString(),
      isActive: json['is_active'] == null ? true : json['is_active'] == true,
      emailVerified: json['email_verified'] == true,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
      followersCount: (json['followers_count'] as num?)?.toInt() ?? 0,
      followingCount: (json['following_count'] as num?)?.toInt() ?? 0,
      postsCount: (json['posts_count'] as num?)?.toInt() ?? 0,
      ordersCount: (json['orders_count'] as num?)?.toInt() ?? (json['total_orders'] as num?)?.toInt() ?? 0,
    );
  }
}
