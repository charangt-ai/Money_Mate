import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/firebase_service.dart';
import '../../../authentication/domain/entities/app_user.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../data/repositories/firestore_contacts_repository.dart';
import '../../domain/entities/contact.dart';
import '../../domain/repositories/contacts_repository.dart';

class _EmptyContactsRepository implements ContactsRepository {
  @override
  Stream<List<Contact>> watchContacts() =>
      Stream<List<Contact>>.value(const <Contact>[]);

  @override
  Future<Contact> createContact({
    required String name,
    String phone = '',
    String address = '',
    String notes = '',
    List<String> roles = const <String>['friend'],
  }) {
    throw UnimplementedError('Sign in to add contacts.');
  }

  @override
  Future<void> addRoleToContact({
    required String contactId,
    required String role,
  }) async {}

  @override
  Future<void> updateContact({
    required String contactId,
    required String name,
    String phone = '',
    String address = '',
    String notes = '',
  }) async {}
}

final Provider<ContactsRepository> contactsRepositoryProvider =
    Provider<ContactsRepository>((Ref ref) {
      final AppUser? user = ref.watch(authStateProvider).value;
      if (!FirebaseService.isInitialized || user == null) {
        return _EmptyContactsRepository();
      }
      return FirestoreContactsRepository(
        firestore: FirebaseFirestore.instance,
        userId: user.uid,
      );
    });

final StreamProvider<List<Contact>> contactsStreamProvider =
    StreamProvider<List<Contact>>((Ref ref) {
      return ref.watch(contactsRepositoryProvider).watchContacts();
    });
