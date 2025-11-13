import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:youtube_messenger_app/data/models/chat_message.dart';
import 'package:youtube_messenger_app/data/models/chat_room_model.dart';
import 'package:youtube_messenger_app/data/models/user_model.dart';
import 'package:youtube_messenger_app/data/services/base_repository.dart';

class ChatRepository extends BaseRepository {
  CollectionReference get _chatRooms => firestore.collection("chatRooms");

  CollectionReference getChatRoomMessages(String chatRoomId) {
    return _chatRooms.doc(chatRoomId).collection("messages");
  }

  Future<ChatRoomModel> getOrCreateChatRoom(
      String currentUserId, String otherUserId) async {
    try {
      debugPrint("ChatRepository: Getting/creating chat room for $currentUserId and $otherUserId");
      
      // Prevent creating a chat room with yourself
      if (currentUserId == otherUserId) {
        throw Exception("Cannot create a chat room with yourself");
      }

      final users = [currentUserId, otherUserId]..sort();
      final roomId = users.join("_");
      debugPrint("ChatRepository: Room ID will be $roomId");

      final roomDoc = await _chatRooms.doc(roomId).get();

      if (roomDoc.exists) {
        debugPrint("ChatRepository: Chat room already exists");
        return ChatRoomModel.fromFirestore(roomDoc);
      }

      debugPrint("ChatRepository: Creating new chat room, fetching user data...");
      final currentUserData =
          (await firestore.collection("users").doc(currentUserId).get()).data()
              as Map<String, dynamic>;
      final otherUserData =
          (await firestore.collection("users").doc(otherUserId).get()).data()
              as Map<String, dynamic>;
      final participantsName = {
        currentUserId: currentUserData['fullName']?.toString() ?? "",
        otherUserId: otherUserData['fullName']?.toString() ?? "",
      };

      final newRoom = ChatRoomModel(
          id: roomId,
          participants: users,
          participantsName: participantsName,
          lastReadTime: {
            currentUserId: Timestamp.now(),
            otherUserId: Timestamp.now(),
          });

      debugPrint("ChatRepository: Saving new chat room to Firestore...");
      await _chatRooms.doc(roomId).set(newRoom.toMap());
      debugPrint("ChatRepository: Chat room created successfully");
      return newRoom;
    } catch (e) {
      debugPrint("ChatRepository: Error in getOrCreateChatRoom: $e");
      rethrow;
    }
  }

  Future<void> sendMessage({
    required String chatRoomId,
    required String senderId,
    required String receiverId,
    required String content,
    MessageType type = MessageType.text,
  }) async {
    try {
      debugPrint("Sending message: chatRoomId=$chatRoomId, senderId=$senderId, receiverId=$receiverId, content=$content");
      
      //batch
      final batch = firestore.batch();

      //get message sub collection

      final messageRef = getChatRoomMessages(chatRoomId);
      final messageDoc = messageRef.doc();

      //chatmessage

      final message = ChatMessage(
        id: messageDoc.id,
        chatRoomId: chatRoomId,
        senderId: senderId,
        receiverId: receiverId,
        content: content,
        type: type,
        timestamp: Timestamp.now(),
        readBy: [senderId],
      );

      debugPrint("Message created with id: ${message.id}");

      //add message to sub collection
      batch.set(messageDoc, message.toMap());

      //update chatroom

      batch.update(_chatRooms.doc(chatRoomId), {
        "lastMessage": content,
        "lastMessageSenderId": senderId,
        "lastMessageTime": message.timestamp,
      });
      
      debugPrint("Committing batch...");
      await batch.commit();
      debugPrint("Message sent successfully!");
    } catch (e) {
      debugPrint("Error sending message: $e");
      rethrow;
    }
  }

  //a--> b
  Stream<List<ChatMessage>> getMessages(String chatRoomId,
      {DocumentSnapshot? lastDocument}) {
    var query = getChatRoomMessages(chatRoomId)
        .orderBy('timestamp', descending: true)
        .limit(20);

    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }
    return query.snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => ChatMessage.fromFirestore(doc)).toList());
  }

  Future<List<ChatMessage>> getMoreMessages(String chatRoomId,
      {required DocumentSnapshot lastDocument}) async {
    final query = getChatRoomMessages(chatRoomId)
        .orderBy('timestamp', descending: true)
        .startAfterDocument(lastDocument)
        .limit(20);
    debugPrint("Loading more messages");
    final snapshot = await query.get();
    return snapshot.docs.map((doc) => ChatMessage.fromFirestore(doc)).toList();
  }

  Stream<List<ChatRoomModel>> getChatRooms(String userId) {
    return _chatRooms
        .where("participants", arrayContains: userId)
        .orderBy('lastMessageTime', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ChatRoomModel.fromFirestore(doc))
            .toList());
  }

  Stream<int> getUnreadCount(String chatRoomId, String userId) {
    return getChatRoomMessages(chatRoomId)
        .where("receiverId", isEqualTo: userId)
        .where('status', isEqualTo: MessageStatus.sent.toString())
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Future<void> markMessagesAsRead(String chatRoomId, String userId) async {
    try {
      final batch = firestore.batch();

      //get all unread messages where user is receviver

      final unreadMessages = await getChatRoomMessages(chatRoomId)
          .where(
            "receiverId",
            isEqualTo: userId,
          )
          .where('status', isEqualTo: MessageStatus.sent.toString())
          .get();
      debugPrint("found ${unreadMessages.docs.length} unread messages");

      for (final doc in unreadMessages.docs) {
        batch.update(doc.reference, {
          'readBy': FieldValue.arrayUnion([userId]),
          'status': MessageStatus.read.toString(),
        });

        await batch.commit();

        debugPrint("Marked messages as read for user $userId");
      }
    } catch (e) {
      debugPrint("Error marking messages as read: $e");
    }
  }

  Stream<Map<String, dynamic>> getUserOnlineStatus(String userId) {
    print("🔍 getUserOnlineStatus: Creating stream for userId: $userId");
    return firestore
        .collection("users")
        .doc(userId)
        .snapshots()
        .map((snapshot) {
      final data = snapshot.data();
      print("📥 getUserOnlineStatus stream update: isOnline=${data?['isOnline']}, lastSeen=${data?['lastSeen']}");
      return {
        'isOnline': data?['isOnline'] ?? false,
        'lastSeen': data?['lastSeen'],
      };
    });
  }

  Future<void> updateOnlineStatus(String userId, bool isOnline) async {
    try {
      print("📡 updateOnlineStatus called: userId=$userId, isOnline=$isOnline");
      // Check if user document exists
      final userDoc = await firestore.collection("users").doc(userId).get();
      
      if (!userDoc.exists) {
        print("⚠️ User document doesn't exist, creating it...");
        // Create basic user document
        await firestore.collection("users").doc(userId).set({
          'uid': userId,
          'isOnline': isOnline,
          'lastSeen': Timestamp.now(),
          'fullName': 'User', // Default name
          'email': FirebaseAuth.instance.currentUser?.email ?? '',
          'photoUrl': '',
          'blockedUsers': [],
        });
        print("✅ User document created with isOnline=$isOnline");
      } else {
        print("📝 Updating existing user document with isOnline=$isOnline");
        // Update existing document
        await firestore.collection("users").doc(userId).update({
          'isOnline': isOnline,
          'lastSeen': Timestamp.now(),
        });
        print("✅ User document updated successfully");
      }
    } catch (e) {
      debugPrint("❌ Error in updateOnlineStatus: $e");
    }
  }

  Future<void> updateTypingStatus(
      String chatRoomId, String userId, bool isTyping) async {
    try {
      final doc = await _chatRooms.doc(chatRoomId).get();
      if (!doc.exists) {
        debugPrint("chat room does not exist");
        return;
      }
      await _chatRooms.doc(chatRoomId).update({
        'isTyping': isTyping,
        'typingUserId': isTyping ? userId : null,
      });
    } catch (e) {
      debugPrint("error updating typing status");
    }
  }

  Stream<Map<String, dynamic>> getTypingStatus(String chatRoomId) {
    return _chatRooms.doc(chatRoomId).snapshots().map((snapshot) {
      if (!snapshot.exists) {
        return {
          'isTyping': false,
          'typingUserId': null,
        };
      }
      final data = snapshot.data() as Map<String, dynamic>;
      return {
        "isTyping": data['isTyping'] ?? false,
        "typingUserId": data['typingUserId'],
      };
    });
  }

  Future<void> blockUser(String currentUserId, String blockedUserId) async {
    final userRef = firestore.collection("users").doc(currentUserId);
    await userRef.update({
      'blockedUsers': FieldValue.arrayUnion([blockedUserId])
    });
  }

  Future<void> unBlockUser(String currentUserId, String blockedUserId) async {
    final userRef = firestore.collection("users").doc(currentUserId);
    await userRef.update({
      'blockedUsers': FieldValue.arrayRemove([blockedUserId])
    });
  }

  Stream<bool> isUserBlocked(String currentUserId, String otherUserId) {
    return firestore
        .collection("users")
        .doc(currentUserId)
        .snapshots()
        .map((doc) {
      final userData = UserModel.fromFirestore(doc);
      return userData.blockedUsers.contains(otherUserId);
    });
  }

  Stream<bool> amIBlocked(String currentUserId, String otherUserId) {
    return firestore
        .collection("users")
        .doc(otherUserId)
        .snapshots()
        .map((doc) {
      final userData = UserModel.fromFirestore(doc);
      return userData.blockedUsers.contains(currentUserId);
    });
  }
}
