class UserModel {
  UserModel({
    required this.id,
    required this.email,
    this.phoneNumber,
    this.firstName,
    this.lastName,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: json['id'] as String,
    email: json['email'] as String,
    phoneNumber: json['phone_number'] as String?,
    firstName: json['first_name'] as String?,
    lastName: json['last_name'] as String?,
  );

  final String id;
  final String email;
  final String? phoneNumber;
  final String? firstName;
  final String? lastName;
}
