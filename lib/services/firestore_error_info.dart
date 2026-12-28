import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

enum OperationType {
  create('create'),
  update('update'),
  delete('delete'),
  list('list'),
  get('get'),
  write('write');

  const OperationType(this.value);
  final String value;
}

class FirestoreErrorInfo {
  const FirestoreErrorInfo({
    required this.error,
    required this.operationType,
    required this.path,
    required this.authInfo,
  });

  final String error;
  final OperationType operationType;
  final String? path;
  final Map<String, dynamic> authInfo;

  Map<String, dynamic> toJson() => {
        'error': error,
        'operationType': operationType.value,
        'path': path,
        'authInfo': authInfo,
      };

  @override
  String toString() => jsonEncode(toJson());
}

Never throwStructuredFirestoreError(
  Object error,
  OperationType operationType,
  String? path,
  FirebaseAuth auth,
) {
  final user = auth.currentUser;
  final info = FirestoreErrorInfo(
    error: error.toString(),
    operationType: operationType,
    path: path,
    authInfo: {
      'userId': user?.uid,
      'email': user?.email,
      'emailVerified': user?.emailVerified,
      'isAnonymous': user?.isAnonymous,
      'tenantId': user?.tenantId,
      'providerInfo': user?.providerData
              .map((p) => {'providerId': p.providerId, 'email': p.email})
              .toList() ??
          const [],
    },
  );
  final serialized = info.toString();
  debugPrint('Firestore Error: $serialized');
  throw Exception(serialized);
}
