import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:youtube_messenger_app/data/models/user_model.dart';
import 'package:youtube_messenger_app/data/services/base_repository.dart';

class ContactRepository extends BaseRepository {
  String get currentUserId => FirebaseAuth.instance.currentUser?.uid ?? '';

  Future<bool> requestContactsPermission() async {
    return await FlutterContacts.requestPermission();
  }

  Future<List<Map<String, dynamic>>> getRegisteredContacts() async {
    try {
      bool hasPermission = await requestContactsPermission();
      if (!hasPermission) {
        debugPrint('Contacts permission denied');
        throw 'Contact permission denied. Please enable contacts access in app settings.';
      }

      // Get device contacts with phone numbers
      final contacts = await FlutterContacts.getContacts(
        withProperties: true,
        withPhoto: true,
      );

      debugPrint('Found ${contacts.length} contacts on device');

      // Extract phone numbers and normalize them
      final phoneNumbers = contacts
          .where((contact) => contact.phones.isNotEmpty)
          .map((contact) => {
                'name': contact.displayName,
                'phoneNumber': contact.phones.first.number
                    .replaceAll(RegExp(r'[^\d+]'), ''),
                'photo': contact.photo, // Store contact photo if available
              })
          .toList();

      debugPrint('Found ${phoneNumbers.length} contacts with phone numbers');

      // Get all users from Firestore
      final usersSnapshot = await firestore.collection('users').get().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw 'Failed to load users from database. Please check your internet connection.';
        },
      );

      debugPrint('Found ${usersSnapshot.docs.length} registered users in Firestore');

      final registeredUsers = usersSnapshot.docs
          .map((doc) => UserModel.fromFirestore(doc))
          .toList();

      // Match contacts with registered users
      final matchedContacts = phoneNumbers.where((contact) {
        String phoneNumber =
            contact["phoneNumber"].toString(); // Ensure it's a String

        // Remove +91 if present
        if (phoneNumber.startsWith("+91")) {
          phoneNumber = phoneNumber.substring(3);
        }

        return registeredUsers.any((user) =>
            user.phoneNumber == phoneNumber && user.uid != currentUserId);
      }).map((contact) {
        String phoneNumber =
            contact["phoneNumber"].toString(); // Ensure it's a String

        if (phoneNumber.startsWith("+91")) {
          phoneNumber = phoneNumber.substring(3);
        }

        final registeredUser = registeredUsers
            .firstWhere((user) => user.phoneNumber == phoneNumber);

        return {
          'id': registeredUser.uid,
          'name': contact['name'],
          'phoneNumber': contact['phoneNumber'],
        };
      }).toList();

      debugPrint('Found ${matchedContacts.length} matched contacts');
      return matchedContacts;
    } catch (e) {
      debugPrint('Error getting registered contacts: $e');
      rethrow;
    }
  }
}
