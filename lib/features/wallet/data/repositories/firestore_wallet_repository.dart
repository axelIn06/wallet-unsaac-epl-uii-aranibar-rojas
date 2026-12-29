import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/errors/wallet_data_exception.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Repositorio de producción sobre Cloud Firestore.
///
/// Modelo de datos:
/// ```text
/// users/{uid}/transactions/{txId}
///   title:    string
///   category: string
///   amount:   number (positivo)
///   type:     "income" | "expense"
///   date:     Timestamp
/// ```
///
/// El `uid` se obtiene de [uidProvider], que en la aplicación lee el usuario
/// autenticado. El repositorio nunca acepta un `uid` desde la interfaz: la
/// ruta se deriva de la sesión y las reglas de `firestore.rules` exigen
/// `request.auth != null && request.auth.uid == uid`.
class FirestoreWalletRepository implements WalletRepository {
  FirestoreWalletRepository({
    required FirebaseFirestore firestore,
    required String Function() uidProvider,
  }) : _firestore = firestore,
       _uidProvider = uidProvider;

  final FirebaseFirestore _firestore;
  final String Function() _uidProvider;

  String get _uid {
    final uid = _uidProvider().trim();
    if (uid.isEmpty) {
      throw const WalletDataException(
        'No hay una sesión activa para leer la billetera.',
      );
    }
    return uid;
  }

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('users').doc(_uid).collection('transactions');

  @override
  Stream<WalletSummary> watchSummary() {
    return _collection
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
          final movements = snapshot.docs
              .map((doc) => MovementMapper.fromFirestore(doc.id, doc.data()))
              .toList(growable: false);
          return WalletSummary(movements: movements);
        });
  }

  @override
  Future<void> addMovement(Movement movement) async {
    final docRef = movement.id.trim().isEmpty
        ? _collection.doc()
        : _collection.doc(movement.id);
    await docRef.set(MovementMapper.toFirestore(movement));
  }

  @override
  Future<void> updateMovement(Movement movement) async {
    final id = movement.id.trim();
    if (id.isEmpty) {
      throw const WalletDataException(
        'El movimiento no tiene identificador para actualizar.',
      );
    }
    await _collection.doc(id).update(MovementMapper.toFirestore(movement));
  }

  @override
  Future<void> removeMovement(String movementId) async {
    final id = movementId.trim();
    if (id.isEmpty) return;
    await _collection.doc(id).delete();
  }

  @override
  Future<void> clearMovements() async {
    final snapshot = await _collection.get();
    if (snapshot.docs.isEmpty) return;

    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}
