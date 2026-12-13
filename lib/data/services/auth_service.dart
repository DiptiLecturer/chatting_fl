
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final FirebaseDatabase _database = FirebaseDatabase.instanceFor(
    app: FirebaseAuth.instance.app,
    databaseURL:
    'https://chattingapp-882e1-default-rtdb.firebaseio.com',
  );

  User? get currentUser => _auth.currentUser;

  // Register user
  Future<User?> signUp(String email, String password) async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    return result.user;
  }

  // Save user profile
  Future<void> saveUserProfile({
    required String uid,
    required String name,
    required String email,
  }) async {
    try {
      final userRef = _database.ref('users').child(uid);

      await userRef.set({
        'uid': uid,
        'name': name,
        'email': email,
        'profileImage': '',
        'createdAt': ServerValue.timestamp,
      });

      print('PROFILE SAVED SUCCESSFULLY');
    } catch (e) {
      print('PROFILE SAVE ERROR: $e');
      rethrow;
    }
  }

  // Login
  Future<User?> signIn(String email, String password) async {
    final result = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    return result.user;
  }

  // Logout
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Get profile
  Stream<DatabaseEvent> getUserProfile(String uid) {
    return _database.ref('users/$uid').onValue;
  }

  Stream<DatabaseEvent> getAllUsers() {
    return _database.ref('users').onValue;
  }
}
