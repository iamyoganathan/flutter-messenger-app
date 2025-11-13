import 'package:flutter/material.dart';
import 'package:youtube_messenger_app/data/repositories/chat_repository.dart';

class AppLifeCycleObserver extends WidgetsBindingObserver {
  final String userId;
  final ChatRepository chatRepository;

  AppLifeCycleObserver({required this.userId, required this.chatRepository});

    @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    print("🔄 AppLifeCycleObserver: App state changed to: $state");

    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        print("⬇️ AppLifeCycleObserver: Setting user OFFLINE for userId: $userId");
        chatRepository.updateOnlineStatus(userId, false);
        break;
      case AppLifecycleState.resumed:
        print("⬆️ AppLifeCycleObserver: Setting user ONLINE for userId: $userId");
        chatRepository.updateOnlineStatus(userId, true);
        break;
      case AppLifecycleState.hidden:
        print("👁️ AppLifeCycleObserver: App hidden (no status change)");
        break;
    }
  }
}
