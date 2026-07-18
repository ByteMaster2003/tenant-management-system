import 'dart:convert';

class Tenant {
  final String id;
  final String? pgId; // Now optional
  final String roomNumber; // Brought back from the deleted rooms table
  final String name;
  final String phoneNumber;
  final String joinDate; // Also acts as the rent due date
  final double agreedRent;
  final String occupancyDetails;
  final String? profilePhotoPath;
  final List documentPaths;

  Tenant({
    required this.id,
    this.pgId,
    required this.roomNumber,
    required this.name,
    required this.phoneNumber,
    required this.joinDate,
    required this.agreedRent,
    required this.occupancyDetails,
    this.profilePhotoPath,
    this.documentPaths = const [],
  });

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'pg_id': pgId,
      'room_number': roomNumber,
      'name': name,
      'phone_number': phoneNumber,
      'join_date': joinDate,
      'agreed_rent': agreedRent,
      'occupancy_details': occupancyDetails,
      'profile_photo_path': profilePhotoPath,
      'document_paths': jsonEncode(documentPaths),
    };
  }

  factory Tenant.fromMap(Map map) {
    return Tenant(
      id: map['id'],
      pgId: map['pg_id'],
      roomNumber: map['room_number'],
      name: map['name'],
      phoneNumber: map['phone_number'],
      joinDate: map['join_date'],
      agreedRent: map['agreed_rent'],
      occupancyDetails: map['occupancy_details'] ?? '',
      profilePhotoPath: map['profile_photo_path'],
      documentPaths: List.from(jsonDecode(map['document_paths'] ?? '[]')),
    );
  }
}