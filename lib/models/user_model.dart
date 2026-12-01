enum UserRole { student, teacher, director }

class UserModel {
  final String id;
  final String name;
  final String email;
  final UserRole role;
  final String? groupId;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.groupId,
  });
}
