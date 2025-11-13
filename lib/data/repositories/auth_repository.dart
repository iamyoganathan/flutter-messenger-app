import 'dart:developer';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:youtube_messenger_app/data/models/user_model.dart';
import 'package:youtube_messenger_app/data/services/base_repository.dart';

class AuthRepository extends BaseRepository {
  Stream<User?> get authStateChanges => auth.authStateChanges();

  Future<UserModel> signUp({
    required String fullName,
    required String username,
    required String email,
    required String phoneNumber,
    required String password,
  }) async {
    try {
      final formattedPhoneNumber =
          phoneNumber.replaceAll(RegExp(r'\s+'), "".trim());

      final emailExists = await checkEmailExists(email);
      if (emailExists) {
        throw "An account with the same email already exists";
      }
      final phoneNumberExists = await checkPhoneExists(formattedPhoneNumber);
      if (phoneNumberExists) {
        throw "An account with the same phone already exists";
      }

      final userCredential = await auth.createUserWithEmailAndPassword(
          email: email, password: password);
      if (userCredential.user == null) {
        throw "Failed to create user";
      }
      //create user model and save the user in the db firestore

      final user = UserModel(
        uid: userCredential.user!.uid,
        username: username,
        fullName: fullName,
        email: email,
        phoneNumber: formattedPhoneNumber,
      );
      await saveUserData(user);
      return user;
    } catch (e) {
      log(e.toString());
      rethrow;
    }
  }

  Future<bool> checkEmailExists(String email) async {
    try {
      // Using signInMethods query instead of deprecated fetchSignInMethodsForEmail
      final querySnapshot = await firestore
          .collection("users")
          .where("email", isEqualTo: email)
          .limit(1)
          .get();
      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      debugPrint("Error checking email: $e");
      return false;
    }
  }

  Future<bool> checkPhoneExists(String phoneNumber) async {
    try {
      final formattedPhoneNumber =
          phoneNumber.replaceAll(RegExp(r'\s+'), "".trim());
      final querySnapshot = await firestore
          .collection("users")
          .where("phoneNumber", isEqualTo: formattedPhoneNumber)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      debugPrint("Error checking phone: $e");
      return false;
    }
  }

  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await auth
          .signInWithEmailAndPassword(email: email, password: password)
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              throw "Authentication timeout. Please check your internet connection and try again.";
            },
          );

      if (userCredential.user == null) {
        throw "User not found";
      }

      // Don't fetch user data here - let authStateChanges listener handle it
      // This avoids duplicate fetches and timeout issues
      final userData = await getUserData(userCredential.user!.uid).catchError((e) {
        // If Firestore fails, create a basic user model from Firebase Auth
        debugPrint("Failed to get user data from Firestore: $e");
        return UserModel(
          uid: userCredential.user!.uid,
          email: userCredential.user!.email ?? email,
          username: userCredential.user!.displayName ?? email.split('@')[0],
          fullName: userCredential.user!.displayName ?? '',
          phoneNumber: userCredential.user!.phoneNumber ?? '',
        );
      });
      
      return userData;
    } on FirebaseAuthException catch (e) {
      log('Firebase Auth Error: ${e.code} - ${e.message}');
      if (e.code == 'network-request-failed') {
        throw "Network error. Please check your internet connection and try again.";
      } else if (e.code == 'user-not-found') {
        throw "No account found with this email address.";
      } else if (e.code == 'wrong-password') {
        throw "Incorrect password. Please try again.";
      } else if (e.code == 'too-many-requests') {
        throw "Too many failed attempts. Please try again later.";
      }
      throw e.message ?? "Authentication failed. Please try again.";
    } catch (e) {
      log(e.toString());
      rethrow;
    }
  }

  Future<void> saveUserData(UserModel user) async {
    try {
      await firestore.collection("users").doc(user.uid).set(user.toMap());
    } catch (e) {
      debugPrint("Error saving user data: $e");
      throw "Failed to save user data";
    }
  }

  Future<void> singOut() async {
    await auth.signOut();
  }

  Future<UserModel> getUserData(String uid) async {
    try {
      final doc = await firestore
          .collection("users")
          .doc(uid)
          .get()
          .timeout(
            const Duration(seconds: 5),
            onTimeout: () {
              throw "Connection timeout. Please check your internet connection.";
            },
          );

      if (!doc.exists) {
        throw "User data not found";
      }
      log(doc.id);
      return UserModel.fromFirestore(doc);
    } catch (e) {
      debugPrint("Error getting user data: $e");
      rethrow;
    }
  }

  // Helper method to create UserModel from Firebase User when Firestore fails
  UserModel createUserModelFromFirebaseUser(User user) {
    return UserModel(
      uid: user.uid,
      email: user.email ?? '',
      username: user.displayName ?? user.email?.split('@')[0] ?? 'User',
      fullName: user.displayName ?? '',
      phoneNumber: user.phoneNumber ?? '',
    );
  }
}
