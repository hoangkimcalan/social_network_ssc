class UpdateProfileRequest {
  const UpdateProfileRequest({
    this.fullName,
    this.avatarUrl,
    this.coverUrl,
    this.bio,
  });

  final String? fullName;
  final String? avatarUrl;
  final String? coverUrl;
  final String? bio;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      if (fullName != null) 'full_name': fullName,
      if (avatarUrl != null) 'avatar_url': avatarUrl,
      if (coverUrl != null) 'cover_url': coverUrl,
      if (bio != null) 'bio': bio,
    };
  }
}
