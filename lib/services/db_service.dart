import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';

class DatabaseService {
  final _db = FirebaseFirestore.instance;

  // ── Log helper ─────────────────────────────────────────────
  Future<void> _log(String userId, String userName, String action, String desc) async {
    await _db.collection('logs').add({
      'userId': userId,
      'userName': userName,
      'action': action,
      'description': desc,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  // ── Users ──────────────────────────────────────────────────
  Stream<List<AppUser>> streamManagers() => _db
      .collection('users')
      .where('role', isEqualTo: 'manager')
      .snapshots()
      .map((s) => s.docs.map(AppUser.fromDoc).toList());

  Future<AppUser?> getUser(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromDoc(doc);
  }

  Future<void> saveUser(AppUser user) =>
      _db.collection('users').doc(user.uid).set(user.toMap());

  Future<void> deleteUser(String uid, String byId, String byName) async {
    await _db.collection('users').doc(uid).delete();
    await _log(byId, byName, 'DELETE_USER', 'Removed manager account: $uid');
  }

  // ── Products ───────────────────────────────────────────────
  Stream<List<Product>> streamProducts() => _db
      .collection('products')
      .orderBy('name')
      .snapshots()
      .map((s) => s.docs.map(Product.fromDoc).toList());

  Future<void> addProduct(String name, String uid, String uname) async {
    await _db.collection('products').add({'name': name, 'createdAt': FieldValue.serverTimestamp()});
    await _log(uid, uname, 'ADD_PRODUCT', 'Added product: $name');
  }

  Future<void> deleteProduct(String id, String name, String uid, String uname) async {
    await _db.collection('products').doc(id).delete();
    await _log(uid, uname, 'DELETE_PRODUCT', 'Deleted product: $name');
  }

  // ── Purchases ──────────────────────────────────────────────
  Stream<List<Purchase>> streamPurchases() => _db
      .collection('purchases')
      .orderBy('date', descending: true)
      .snapshots()
      .map((s) => s.docs.map(Purchase.fromDoc).toList());

  Future<void> addPurchase(Purchase p, String uname) async {
    await _db.collection('purchases').add(p.toMap());
    await _log(p.createdBy, uname, 'ADD_PURCHASE',
        'Purchase: ${p.productName} x${p.quantity} = ৳${p.totalCost}');
  }

  Future<void> requestEditPurchase(Purchase p, String uid, String uname) async {
    final data = p.toMap();
    data['isPendingEdit'] = true;
    await _db.collection('purchases').doc(p.id).update(data);
    await _log(uid, uname, 'REQUEST_EDIT_PURCHASE', 'Edit request for: ${p.productName}');
  }

  Future<void> approvePurchaseChange(String id, bool isDelete, String uid, String uname) async {
    if (isDelete) {
      await _db.collection('purchases').doc(id).delete();
      await _log(uid, uname, 'APPROVE_DELETE_PURCHASE', 'Approved delete: $id');
    } else {
      await _db.collection('purchases').doc(id).update({'isPendingEdit': false, 'isPendingDelete': false});
      await _log(uid, uname, 'APPROVE_EDIT_PURCHASE', 'Approved edit: $id');
    }
  }

  Future<void> deletePurchase(String id, String name, String uid, String uname, bool needsApproval) async {
    if (needsApproval) {
      await _db.collection('purchases').doc(id).update({'isPendingDelete': true});
      await _log(uid, uname, 'REQUEST_DELETE_PURCHASE', 'Delete request: $name');
    } else {
      await _db.collection('purchases').doc(id).delete();
      await _log(uid, uname, 'DELETE_PURCHASE', 'Deleted purchase: $name');
    }
  }

  // ── Sales ──────────────────────────────────────────────────
  Stream<List<Sale>> streamSales() => _db
      .collection('sales')
      .orderBy('date', descending: true)
      .snapshots()
      .map((s) => s.docs.map(Sale.fromDoc).toList());

  Future<void> addSale(Sale s, String uname) async {
    await _db.collection('sales').add(s.toMap());
    await _log(s.createdBy, uname, 'ADD_SALE',
        'Sale to ${s.buyerName}: ${s.productName} x${s.quantity} = ৳${s.totalAmount}');
  }

  Future<void> deleteSale(String id, String name, String uid, String uname, bool needsApproval) async {
    if (needsApproval) {
      await _db.collection('sales').doc(id).update({'isPendingDelete': true});
      await _log(uid, uname, 'REQUEST_DELETE_SALE', 'Delete request: $name');
    } else {
      await _db.collection('sales').doc(id).delete();
      await _log(uid, uname, 'DELETE_SALE', 'Deleted sale: $name');
    }
  }

  Future<void> approveSaleChange(String id, bool isDelete, String uid, String uname) async {
    if (isDelete) {
      await _db.collection('sales').doc(id).delete();
      await _log(uid, uname, 'APPROVE_DELETE_SALE', 'Approved delete: $id');
    } else {
      await _db.collection('sales').doc(id).update({'isPendingEdit': false, 'isPendingDelete': false});
      await _log(uid, uname, 'APPROVE_EDIT_SALE', 'Approved edit: $id');
    }
  }

  // ── Due Collections ────────────────────────────────────────
  Stream<List<DueCollection>> streamDueCollections() => _db
      .collection('due_collections')
      .orderBy('collectedAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(DueCollection.fromDoc).toList());

  Future<void> submitDueCollection(DueCollection c) async {
    await _db.collection('due_collections').add(c.toMap());
    await _log(c.collectedBy, c.collectedByName, 'SUBMIT_DUE',
        'Due submitted: ৳${c.amount} from ${c.partyName}');
  }

  /// Owner approves a manager's due collection → updates paidAmount on the record
  Future<void> approveDueCollection(DueCollection c, String uid, String uname) async {
    final batch = _db.batch();
    // Mark collection approved
    batch.update(_db.collection('due_collections').doc(c.id), {'status': 'approved'});
    // Update the sale or purchase
    final col = c.referenceType == 'sale' ? 'sales' : 'purchases';
    final ref = _db.collection(col).doc(c.referenceId);
    final snap = await ref.get();
    if (snap.exists) {
      final data = snap.data()!;
      final total = ((data['totalAmount'] ?? data['totalCost']) ?? 0).toDouble();
      final paid  = (data['paidAmount'] ?? 0).toDouble();
      final newPaid = (paid + c.amount).clamp(0, total);
      batch.update(ref, {
        'paidAmount': newPaid,
        'paymentStatus': newPaid >= total ? 'paid' : 'partial',
      });
    }
    await batch.commit();
    await _log(uid, uname, 'APPROVE_DUE', 'Approved ৳${c.amount} from ${c.partyName}');
  }

  /// Owner collects due directly (no approval needed)
  Future<void> ownerCollectDue({
    required String refId,
    required String refType,
    required double amount,
    required String uid,
    required String uname,
    required String partyName,
  }) async {
    final col = refType == 'sale' ? 'sales' : 'purchases';
    final ref = _db.collection(col).doc(refId);
    final snap = await ref.get();
    if (snap.exists) {
      final data = snap.data()!;
      final total = ((data['totalAmount'] ?? data['totalCost']) ?? 0).toDouble();
      final paid  = (data['paidAmount'] ?? 0).toDouble();
      final newPaid = (paid + amount).clamp(0, total);
      await ref.update({
        'paidAmount': newPaid,
        'paymentStatus': newPaid >= total ? 'paid' : 'partial',
      });
    }
    await _log(uid, uname, 'COLLECT_DUE', 'Owner collected ৳$amount from $partyName');
  }

  // ── Logs ───────────────────────────────────────────────────
  Stream<List<LogEntry>> streamLogs() => _db
      .collection('logs')
      .orderBy('timestamp', descending: true)
      .limit(300)
      .snapshots()
      .map((s) => s.docs.map(LogEntry.fromDoc).toList());
}
