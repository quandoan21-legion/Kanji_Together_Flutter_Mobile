// This model represents a user returned by the auth API.
import 'dart:convert';

class AuthUser {
  final int? id;
  final String? name;
  final String? username;
  final String? displayName;
  final String? avatarUrl;
  final String? phoneNumber;
  final String? email;
  final bool? hasEntranceExam;
  final bool? isActive;
  final bool? isVerified;
  final DateTime? lastLoginAt;
  final String? authProvider;
  final DateTime? startDate;
  final String? addressLine1;
  final String? city;
  final String? state;
  final String? postalCode;
  final String? country;
  final int? clazzId;
  final String? clazzName;
  final DateTime? createBy;
  final DateTime? editBy;

  const AuthUser({
    this.id,
    this.name,
    this.username,
    this.displayName,
    this.avatarUrl,
    this.phoneNumber,
    this.email,
    this.hasEntranceExam,
    this.isActive,
    this.isVerified,
    this.lastLoginAt,
    this.authProvider,
    this.startDate,
    this.addressLine1,
    this.city,
    this.state,
    this.postalCode,
    this.country,
    this.clazzId,
    this.clazzName,
    this.createBy,
    this.editBy,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: _toInt(json['id']),
      name: json['name'] as String?,
      username: json['username'] as String?,
      displayName: json['display_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      phoneNumber: json['phone_number'] as String?,
      email: json['email'] as String?,
      hasEntranceExam: json['has_entrance_exam'] as bool?,
      isActive: json['is_active'] as bool?,
      isVerified: json['is_verified'] as bool?,
      lastLoginAt: _toDateTime(json['last_login_at']),
      authProvider: json['auth_provider'] as String?,
      startDate: _toDateTime(json['start_date']),
      addressLine1: json['address_line1'] as String?,
      city: json['city'] as String?,
      state: json['state'] as String?,
      postalCode: json['postal_code'] as String?,
      country: json['country'] as String?,
      clazzId: _toInt(json['clazz_id']),
      clazzName: json['clazz_name'] as String?,
      createBy: _toDateTime(json['create_by']),
      editBy: _toDateTime(json['edit_by']),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'username': username,
      'display_name': displayName,
      'avatar_url': avatarUrl,
      'phone_number': phoneNumber,
      'email': email,
      'has_entrance_exam': hasEntranceExam,
      'is_active': isActive,
      'is_verified': isVerified,
      'last_login_at': lastLoginAt?.toIso8601String(),
      'auth_provider': authProvider,
      'start_date': startDate?.toIso8601String(),
      'address_line1': addressLine1,
      'city': city,
      'state': state,
      'postal_code': postalCode,
      'country': country,
      'clazz_id': clazzId,
      'clazz_name': clazzName,
      'create_by': createBy?.toIso8601String(),
      'edit_by': editBy?.toIso8601String(),
    };
  }

  String toJsonString() => jsonEncode(toJson());

  factory AuthUser.fromJsonString(String value) {
    return AuthUser.fromJson(jsonDecode(value) as Map<String, dynamic>);
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }

  static int? _toInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString());
  }
}
