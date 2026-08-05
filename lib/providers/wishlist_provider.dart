import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class WishlistProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  List<Map<String, dynamic>> _wishlist = [];
  StreamSubscription<QuerySnapshot>? _wishlistSubscription;
  late final StreamSubscription<User?> _authSubscription;

  List<Map<String, dynamic>> get wishlist => _wishlist;

  WishlistProvider() {
    _authSubscription = _auth.authStateChanges().listen((user) {
      if (user != null) {
        _listenToWishlist(user.uid);
      } else {
        _wishlistSubscription?.cancel();
        _wishlist = [];
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _wishlistSubscription?.cancel();
    _authSubscription.cancel();
    super.dispose();
  }

  CollectionReference _getWishlistCollection(String userId) {
    return _firestore.collection('users').doc(userId).collection('wishlist');
  }

  void _listenToWishlist(String userId) {
    _wishlistSubscription?.cancel();
    _wishlistSubscription =
        _getWishlistCollection(userId).snapshots().listen(
      (snapshot) {
        _wishlist = snapshot.docs
            .map((doc) => doc.data() as Map<String, dynamic>)
            .toList();
        notifyListeners();
      },
      onError: (error) {
        debugPrint('Wishlist stream error: $error');
      },
    );
  }

  Future<void> addToWishlist(Map<String, dynamic> movie) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _getWishlistCollection(user.uid).doc(movie['id'].toString()).set(movie);
  }

  Future<void> removeFromWishlist(int movieId) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _getWishlistCollection(user.uid).doc(movieId.toString()).delete();
  }

  // THE FIX: This function is now more robust against data type issues.
  bool isFavorite(int movieId) {
    // It checks if any movie in the list has an 'id' that matches the movieId.
    // It safely handles cases where the ID from Firestore might be a different number type (e.g., double).
    return _wishlist.any((movie) {
      final idFromDb = movie['id'];
      if (idFromDb is num) {
        return idFromDb.toInt() == movieId;
      }
      return false;
    });
  }
}
