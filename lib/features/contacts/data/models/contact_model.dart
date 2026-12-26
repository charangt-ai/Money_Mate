import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/contact.dart';

class ContactModel extends Contact {
  const ContactModel({
    required super.id,
    required super.name,
    super.phone,
    super.address,
    super.notes,
    super.roles,
    super.createdAt,
    super.updatedAt,
  });

  factory ContactModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    final List<dynamic> rawRoles =
        (data['roles'] as List<dynamic>?) ?? <dynamic>[];
    return ContactModel(
      id: doc.id,
      name: (data['name'] as String?) ?? '',
      phone: (data['phone'] as String?) ?? '',
      address: (data['address'] as String?) ?? '',
      notes: (data['notes'] as String?) ?? '',
      roles: rawRoles.map((dynamic e) => e.toString()).toList(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
