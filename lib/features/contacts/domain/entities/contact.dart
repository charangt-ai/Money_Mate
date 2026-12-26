/// Unified person/contact record used across lending, borrowing, and customers.
class Contact {
  const Contact({
    required this.id,
    required this.name,
    this.phone = '',
    this.address = '',
    this.notes = '',
    this.roles = const <String>[],
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String phone;
  final String address;
  final String notes;
  final List<String> roles;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool hasRole(String role) => roles.contains(role);
}
