import '../entities/contact.dart';

abstract class ContactsRepository {
  Stream<List<Contact>> watchContacts();

  Future<Contact> createContact({
    required String name,
    String phone = '',
    String address = '',
    String notes = '',
    List<String> roles = const <String>['friend'],
  });

  Future<void> addRoleToContact({
    required String contactId,
    required String role,
  });

  Future<void> updateContact({
    required String contactId,
    required String name,
    String phone = '',
    String address = '',
    String notes = '',
  });
}
