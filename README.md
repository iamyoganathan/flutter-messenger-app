# � Flutter Messenger App

<div align="center">
  <img src="https://github.com/user-attachments/assets/da30aa6f-d424-4157-b952-ab179cbaed16" alt="App Banner" width="100%">
  
  <p align="center">
    <strong>A professional, production-ready real-time chat application built with Flutter & Firebase</strong>
  </p>

  <p align="center">
    <img src="https://img.shields.io/badge/Flutter-3.4.3+-02569B?style=flat&logo=flutter" alt="Flutter">
    <img src="https://img.shields.io/badge/Firebase-Latest-FFCA28?style=flat&logo=firebase" alt="Firebase">
    <img src="https://img.shields.io/badge/Dart-3.0+-0175C2?style=flat&logo=dart" alt="Dart">
    <img src="https://img.shields.io/badge/License-MIT-green.svg" alt="License">
  </p>
</div>

---

## 📱 Overview

A fully functional, cross-platform messaging application featuring real-time chat, user presence tracking, message state management, and robust offline support. Built with clean architecture principles, BLoC/Cubit state management, and Firebase backend services.

### ✨ Key Features

- 🔐 **Secure Authentication** - Email/Password authentication with Firebase Auth
- 💬 **Real-Time Messaging** - Instant message delivery with Firestore realtime listeners
- 📱 **Contact Integration** - Seamless access to device contacts
- 👀 **Online Status & Typing Indicators** - Live user presence tracking
- ✅ **Read Receipts & Delivery Status** - Track message states (sent/delivered/read)
- 📥 **Unread Message Count** - Badge indicators for unread conversations
- 🔕 **Block/Unblock Users** - Full control over user interactions
- 😊 **Emoji Support** - Rich emoji picker for expressive messaging
- 📴 **Offline Support** - Firestore offline persistence for seamless experience
- 🔄 **Infinite Scroll** - Paginated message loading for performance
- 📍 **Last Seen** - User activity timestamps
- 🏗️ **Clean Architecture** - Separation of concerns with repository pattern

---

## 🏛️ Architecture

This project follows **Clean Architecture** principles with clear separation of concerns:

```
lib/
├── config/           # App configuration (themes, constants)
├── core/             # Core utilities and common widgets
├── data/             # Data layer
│   ├── models/       # Data models (ChatMessage, ChatRoom, User)
│   ├── repositories/ # Repository implementations
│   └── services/     # Firebase and platform services
├── logic/            # Business logic layer
│   ├── cubits/       # State management with Cubit
│   └── observer/     # BLoC observer for debugging
├── presentation/     # UI layer
│   ├── chat/         # Chat screens
│   ├── home/         # Home/Contact screens
│   ├── screens/      # Authentication screens
│   └── widgets/      # Reusable UI components
└── router/           # Navigation configuration
```

### 🎯 State Management

- **BLoC/Cubit Pattern** - Predictable state management
- **GetIt** - Dependency injection for loose coupling
- **Stream-based** - Reactive programming with Firebase streams

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK 3.4.3 or higher
- Dart SDK 3.0 or higher
- Android Studio / VS Code with Flutter extensions
- Firebase account (free tier is sufficient)
- Android device or emulator (Android 5.0+)

### Firebase Setup

1. **Create a Firebase Project**
   - Go to [Firebase Console](https://console.firebase.google.com/)
   - Create a new project or use existing one

2. **Enable Firebase Services**
   ```
   ✓ Authentication (Email/Password provider)
   ✓ Firestore Database
   ✓ (Optional) Firebase Storage for media
   ```

3. **Add Android App**
   - Download `google-services.json`
   - Place it in `android/app/`

4. **Configure Firestore Rules**
   - Deploy the `firestore.rules` file from the project root
   - Run: `firebase deploy --only firestore:rules`

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/youtube-messenger-app.git
   cd youtube-messenger-app
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Firebase**
   - Ensure `google-services.json` is in `android/app/`
   - Verify `lib/firebase_options.dart` is properly configured

4. **Run the app**
   
   For Windows with custom Gradle cache location:
   ```powershell
   $env:GRADLE_USER_HOME='D:\.gradle'
   flutter run
   ```
   
   Standard run:
   ```bash
   flutter run
   ```

5. **Build release APK**
   ```powershell
   # Windows
   $env:GRADLE_USER_HOME='D:\.gradle'
   flutter build apk --release
   
   # Linux/macOS
   flutter build apk --release
   ```

---

## 📦 Dependencies

### Core Dependencies
| Package | Version | Purpose |
|---------|---------|---------|
| `firebase_core` | ^3.10.1 | Firebase initialization |
| `firebase_auth` | ^5.4.1 | User authentication |
| `cloud_firestore` | ^5.6.2 | Real-time database |
| `flutter_bloc` | ^9.0.0 | State management |
| `get_it` | ^8.0.3 | Dependency injection |
| `flutter_contacts` | ^1.1.9+2 | Contact access |
| `emoji_picker_flutter` | ^4.3.0 | Emoji picker |
| `intl` | ^0.20.2 | Date/time formatting |
| `equatable` | ^2.0.7 | Value comparison |

---

## 🔥 Firebase Configuration

### Firestore Structure

```
users/
  {userId}/
    - uid: string
    - email: string
    - fullName: string
    - photoUrl: string
    - isOnline: boolean
    - lastSeen: timestamp
    - blockedUsers: array

chatRooms/
  {roomId}/
    - id: string
    - participants: array
    - participantsName: map
    - lastMessage: string
    - lastMessageTime: timestamp
    - lastMessageSenderId: string
    - isTyping: boolean
    - typingUserId: string
    - lastReadTime: map
    
    messages/
      {messageId}/
        - id: string
        - chatRoomId: string
        - senderId: string
        - receiverId: string
        - content: string
        - type: string
        - status: string
        - timestamp: timestamp
        - readBy: array
```

### Security Rules

The project includes production-ready Firestore security rules in `firestore.rules`:
- Users can only read/write their own data
- Chat participants can only access their chat rooms
- Messages are restricted to chat participants
- Block functionality is enforced at the database level

---

## 🎨 Features in Detail

### Real-Time Messaging
- Instant message delivery using Firestore real-time listeners
- Message pagination for performance (20 messages per load)
- Infinite scroll with "load more" functionality
- Automatic scroll to bottom on new messages

### User Presence
- **Online Status**: Real-time tracking of user online/offline state
- **Typing Indicators**: Shows when the other user is typing
- **Last Seen**: Displays the last active timestamp when offline

### Message States
- **Sent**: Message successfully sent to Firestore
- **Delivered**: Message received by recipient's device
- **Read**: Message viewed by recipient

### Contact Management
- Seamless device contact integration
- Search and filter contacts
- Start new conversations with any contact

### User Controls
- **Block Users**: Prevent specific users from contacting you
- **Unblock Users**: Restore communication with blocked users
- Blocked users cannot see your messages or online status

---

## 🛠️ Build Configuration

### Android
- **Min SDK**: 21 (Android 5.0)
- **Target SDK**: 35 (Android 15)
- **Compile SDK**: 36
- **Gradle**: 8.7
- **AGP**: 8.6.0
- **Kotlin**: 2.1.0

### Troubleshooting

**Low disk space on C: drive?**
```powershell
# Use D: drive for Gradle cache
$env:GRADLE_USER_HOME='D:\.gradle'
flutter run
```

**Gradle build issues?**
```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter run
```

**Firebase connection issues?**
- Verify `google-services.json` is in `android/app/`
- Check Firebase project configuration
- Ensure Firestore and Auth are enabled

---

## 📸 Screenshots

<div align="center">
  <img src="screenshots/auth.png" width="30%" alt="Authentication">
  <img src="screenshots/contacts.png" width="30%" alt="Contacts">
  <img src="screenshots/chat.png" width="30%" alt="Chat">
</div>

*Add your app screenshots in a `screenshots/` folder*

---

## �️ Roadmap

### Planned Features
- [ ] Voice messaging
- [ ] Video calling
- [ ] Image & file sharing
- [ ] Push notifications
- [ ] Group chats
- [ ] Message search
- [ ] Dark mode
- [ ] Multi-language support
- [ ] End-to-end encryption

---

## 🤝 Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 👨‍💻 Author

**Your Name**
- GitHub: [@yourusername](https://github.com/yourusername)
- LinkedIn: [Your LinkedIn](https://linkedin.com/in/yourprofile)

---

## 🙏 Acknowledgments

- Flutter team for the amazing framework
- Firebase for backend services
- Community contributors and supporters

---

## 📞 Support

For issues, questions, or suggestions:
- Open an [Issue](https://github.com/yourusername/youtube-messenger-app/issues)
- Start a [Discussion](https://github.com/yourusername/youtube-messenger-app/discussions)

---

<div align="center">
  <p>⭐ Star this repo if you found it helpful!</p>
  <p>Made with ❤️ using Flutter</p>
</div>
