import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/contact.dart';
import '../../domain/repositories/contacts_repository.dart';
import '../models/contact_model.dart';

class FirestoreContactsRepository implements ContactsRepository {
  FirestoreContactsRepository({
    required FirebaseFirestore firestore,
    required String userId,
  }) : _firestore = firestore,
       _userId = userId;

  final FirebaseFirestore _firestore;
  final String _userId;

  CollectionReference<Map<String, dynamic>> get _contactsRef => _firestore
      .collection(AppConstants.usersCollection)
      .doc(_userId)
      .collection(AppConstants.contactsCollection);

  @override
  Stream<List<Contact>> watchContacts() {
    return _contactsRef
        .orderBy('name')
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map(ContactModel.fromFirestore)
              .toList(growable: false),
        );
  }

  @override
  Future<Contact> createContact({
    required String name,
    String phone = '',
    String address = '',
    String notes = '',
    List<String> roles = const <String>['friend'],
  }) async {
    final String trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw const ValidationException('Contact name is required.');
    }

    final DocumentReference<Map<String, dynamic>> docRef = _contactsRef.doc();
    final List<String> cleanRoles = roles.toSet().toList(growable: false);

    await docRef.set(<String, dynamic>{
      'name': trimmedName,
      'phone': phone.trim(),
      'address': address.trim(),
      'notes': notes.trim(),
      'roles': cleanRoles,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return Contact(
      id: docRef.id,
      name: trimmedName,
      phone: phone.trim(),
      address: address.trim(),
      notes: notes.trim(),
      roles: cleanRoles,
    );
  }

  @override
  Future<void> addRoleToContact({
    required String contactId,
    required String role,
  }) async {
    await _contactsRef.doc(contactId).update(<String, dynamic>{
      'roles': FieldValue.arrayUnion(<String>[role]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> updateContact({
    required String contactId,
    required String name,
    String phone = '',
    String address = '',
    String notes = '',
  }) async {
    final String trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw const ValidationException('Contact name is required.');
    }
    await _contactsRef.doc(contactId).update(<String, dynamic>{
      'name': trimmedName,
      'phone': phone.trim(),
      'address': address.trim(),
      'notes': notes.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
