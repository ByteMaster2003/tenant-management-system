class PGLocation {
  final String id;
  final String name;
  final String address;

  PGLocation({
    required this.id,
    required this.name,
    required this.address,
  });

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'name': name,
      'address': address,
    };
  }

  factory PGLocation.fromMap(Map<String, dynamic> map) {
    return PGLocation(
      id: map['id'],
      name: map['name'],
      address: map['address'],
    );
  }
}
