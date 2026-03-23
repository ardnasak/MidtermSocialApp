import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<Map<String, dynamic>> signUp({
    required String email,
    required String password,
    required String username,
    required String displayName,
  }) async {
    try {
      final check = await _db
          .collection('users')
          .where('username', isEqualTo: username.toLowerCase())
          .get();
      if (check.docs.isNotEmpty) {
        return {'success': false, 'error': 'Username already taken'};
      }

      final cred = await _auth.createUserWithEmailAndPassword(
          email: email, password: password);

      await cred.user!.updateDisplayName(displayName);

      await _db.collection('users').doc(cred.user!.uid).set({
        'uid': cred.user!.uid,
        'email': email,
        'username': username.toLowerCase(),
        'displayName': displayName,
        'bio': '🌸 Anime lover',
        'profileImageUrl':
        'https://images.unsplash.com/photo-1578632767115-351597cf2477?w=150',
        'followers': [],
        'following': [],
        'postsCount': 0,
        'isVerified': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Sign out immediately so user must log in manually
      // Without this, Firebase auto-logs them in and AuthWrapper skips LoginScreen
      await _auth.signOut();
      return {'success': true};
    } on FirebaseAuthException catch (e) {
      String msg = 'An error occurred';
      if (e.code == 'weak-password') msg = 'Password is too weak';
      if (e.code == 'email-already-in-use') msg = 'Email already in use';
      if (e.code == 'invalid-email') msg = 'Invalid email address';
      return {'success': false, 'error': msg};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return {'success': true};
    } on FirebaseAuthException catch (e) {
      String msg = 'An error occurred';
      if (e.code == 'user-not-found') msg = 'No account found with this email';
      if (e.code == 'wrong-password') msg = 'Incorrect password';
      if (e.code == 'invalid-credential') msg = 'Invalid email or password';
      if (e.code == 'too-many-requests') msg = 'Too many attempts. Please wait and try again';
      if (e.code == 'network-request-failed') msg = 'No internet connection';
      if (e.code == 'user-disabled') msg = 'This account has been disabled';
      return {'success': false, 'error': msg};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<void> signOut() async => await _auth.signOut();

  Future<Map<String, dynamic>?> getUserData(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    return doc.data();
  }

  Future<void> updateProfile({
    required String uid,
    required String displayName,
    required String username,
    required String bio,
    String? profileImageUrl, // 👈 add this
  }) async {
    await _db.collection('users').doc(uid).update({
      'displayName': displayName,
      'username': username.toLowerCase(),
      'bio': bio,
      if (profileImageUrl != null) 'profileImageUrl': profileImageUrl, //
    });
    await _auth.currentUser?.updateDisplayName(displayName);
  }

  Future<void> toggleFollow(String targetUid) async {
    final myUid = currentUser!.uid;
    final myRef = _db.collection('users').doc(myUid);
    final targetRef = _db.collection('users').doc(targetUid);

    final targetDoc = await targetRef.get();
    final List followers = targetDoc.data()?['followers'] ?? [];

    if (followers.contains(myUid)) {
      await targetRef.update({'followers': FieldValue.arrayRemove([myUid])});
      await myRef.update({'following': FieldValue.arrayRemove([targetUid])});
    } else {
      await targetRef.update({'followers': FieldValue.arrayUnion([myUid])});
      await myRef.update({'following': FieldValue.arrayUnion([targetUid])});
      await _db.collection('notifications').add({
        'toUid': targetUid,
        'fromUid': myUid,
        'type': 'follow',
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false,
      });
    }
  }
}