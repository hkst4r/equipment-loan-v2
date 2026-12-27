enum BorrowerRole { student, lecturer }

class Borrower {
  final String id;
  final String name;
  final BorrowerRole role;

  const Borrower({required this.id, required this.name, required this.role});

  factory Borrower.fromMap(Map<String, dynamic> map) {
    return Borrower(
      id: map['id'] as String,
      name: map['name'] as String,
      role: BorrowerRole.values.byName(map['role'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {'id': id, 'name': name, 'role': role.name};
  }
}
