import 'package:cloud_firestore/cloud_firestore.dart';

// ── AppUser ────────────────────────────────────────────────────
class AppUser {
  final String uid;
  final String email;
  final String name;
  final String role; // 'owner' | 'manager'
  final DateTime createdAt;

  const AppUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    required this.createdAt,
  });

  bool get isOwner => role == 'owner';

  factory AppUser.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return AppUser(
      uid: doc.id,
      email: d['email'] ?? '',
      name: d['name'] ?? '',
      role: d['role'] ?? 'manager',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'email': email,
    'name': name,
    'role': role,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}

// ── Product ────────────────────────────────────────────────────
class Product {
  final String id;
  final String name;
  final DateTime createdAt;

  const Product({required this.id, required this.name, required this.createdAt});

  factory Product.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Product(
      id: doc.id,
      name: d['name'] ?? '',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}

// ── Purchase ───────────────────────────────────────────────────
class Purchase {
  final String id;
  final String productId;
  final String productName;
  final double quantity;
  final double buyingPrice;
  final double otherCost;
  final double totalCost;
  final String paymentStatus; // paid | due | partial
  final double paidAmount;
  final String? note;
  final DateTime? dueDate;
  final DateTime date;
  final String createdBy;
  final String createdByName;
  final bool isPendingEdit;
  final bool isPendingDelete;

  const Purchase({
    required this.id,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.buyingPrice,
    required this.otherCost,
    required this.totalCost,
    required this.paymentStatus,
    required this.paidAmount,
    this.note,
    this.dueDate,
    required this.date,
    required this.createdBy,
    required this.createdByName,
    this.isPendingEdit = false,
    this.isPendingDelete = false,
  });

  double get dueAmount => (totalCost - paidAmount).clamp(0, double.infinity);

  factory Purchase.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Purchase(
      id: doc.id,
      productId: d['productId'] ?? '',
      productName: d['productName'] ?? '',
      quantity: (d['quantity'] ?? 0).toDouble(),
      buyingPrice: (d['buyingPrice'] ?? 0).toDouble(),
      otherCost: (d['otherCost'] ?? 0).toDouble(),
      totalCost: (d['totalCost'] ?? 0).toDouble(),
      paymentStatus: d['paymentStatus'] ?? 'paid',
      paidAmount: (d['paidAmount'] ?? 0).toDouble(),
      note: d['note'],
      dueDate: (d['dueDate'] as Timestamp?)?.toDate(),
      date: (d['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdBy: d['createdBy'] ?? '',
      createdByName: d['createdByName'] ?? '',
      isPendingEdit: d['isPendingEdit'] ?? false,
      isPendingDelete: d['isPendingDelete'] ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'productId': productId,
    'productName': productName,
    'quantity': quantity,
    'buyingPrice': buyingPrice,
    'otherCost': otherCost,
    'totalCost': totalCost,
    'paymentStatus': paymentStatus,
    'paidAmount': paidAmount,
    'note': note,
    'dueDate': dueDate != null ? Timestamp.fromDate(dueDate!) : null,
    'date': Timestamp.fromDate(date),
    'createdBy': createdBy,
    'createdByName': createdByName,
    'isPendingEdit': isPendingEdit,
    'isPendingDelete': isPendingDelete,
  };
}

// ── Sale ───────────────────────────────────────────────────────
class Sale {
  final String id;
  final String productId;
  final String productName;
  final String buyerName;
  final double quantity;
  final double sellingPrice;
  final double otherCost;
  final double totalAmount;
  final String paymentStatus;
  final double paidAmount;
  final String? note;
  final DateTime? dueDate;
  final DateTime date;
  final String createdBy;
  final String createdByName;
  final bool isPendingEdit;
  final bool isPendingDelete;

  const Sale({
    required this.id,
    required this.productId,
    required this.productName,
    required this.buyerName,
    required this.quantity,
    required this.sellingPrice,
    required this.otherCost,
    required this.totalAmount,
    required this.paymentStatus,
    required this.paidAmount,
    this.note,
    this.dueDate,
    required this.date,
    required this.createdBy,
    required this.createdByName,
    this.isPendingEdit = false,
    this.isPendingDelete = false,
  });

  double get dueAmount => (totalAmount - paidAmount).clamp(0, double.infinity);

  factory Sale.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Sale(
      id: doc.id,
      productId: d['productId'] ?? '',
      productName: d['productName'] ?? '',
      buyerName: d['buyerName'] ?? '',
      quantity: (d['quantity'] ?? 0).toDouble(),
      sellingPrice: (d['sellingPrice'] ?? 0).toDouble(),
      otherCost: (d['otherCost'] ?? 0).toDouble(),
      totalAmount: (d['totalAmount'] ?? 0).toDouble(),
      paymentStatus: d['paymentStatus'] ?? 'paid',
      paidAmount: (d['paidAmount'] ?? 0).toDouble(),
      note: d['note'],
      dueDate: (d['dueDate'] as Timestamp?)?.toDate(),
      date: (d['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdBy: d['createdBy'] ?? '',
      createdByName: d['createdByName'] ?? '',
      isPendingEdit: d['isPendingEdit'] ?? false,
      isPendingDelete: d['isPendingDelete'] ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'productId': productId,
    'productName': productName,
    'buyerName': buyerName,
    'quantity': quantity,
    'sellingPrice': sellingPrice,
    'otherCost': otherCost,
    'totalAmount': totalAmount,
    'paymentStatus': paymentStatus,
    'paidAmount': paidAmount,
    'note': note,
    'dueDate': dueDate != null ? Timestamp.fromDate(dueDate!) : null,
    'date': Timestamp.fromDate(date),
    'createdBy': createdBy,
    'createdByName': createdByName,
    'isPendingEdit': isPendingEdit,
    'isPendingDelete': isPendingDelete,
  };
}

// ── StockItem (computed, not stored) ───────────────────────────
class StockItem {
  final String productId;
  final String productName;
  final double quantity;
  final double avgBuyingPrice;
  final double totalValue;
  static const double reorderLevel = 10;

  const StockItem({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.avgBuyingPrice,
    required this.totalValue,
  });

  bool get needsReorder => quantity <= reorderLevel;
}

// ── DueCollection ──────────────────────────────────────────────
class DueCollection {
  final String id;
  final String referenceId;
  final String referenceType; // sale | purchase
  final String partyName;
  final double amount;
  final String status; // pending_owner_approval | approved
  final String collectedBy;
  final String collectedByName;
  final DateTime collectedAt;

  const DueCollection({
    required this.id,
    required this.referenceId,
    required this.referenceType,
    required this.partyName,
    required this.amount,
    required this.status,
    required this.collectedBy,
    required this.collectedByName,
    required this.collectedAt,
  });

  factory DueCollection.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return DueCollection(
      id: doc.id,
      referenceId: d['referenceId'] ?? '',
      referenceType: d['referenceType'] ?? 'sale',
      partyName: d['partyName'] ?? '',
      amount: (d['amount'] ?? 0).toDouble(),
      status: d['status'] ?? 'pending_owner_approval',
      collectedBy: d['collectedBy'] ?? '',
      collectedByName: d['collectedByName'] ?? '',
      collectedAt: (d['collectedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'referenceId': referenceId,
    'referenceType': referenceType,
    'partyName': partyName,
    'amount': amount,
    'status': status,
    'collectedBy': collectedBy,
    'collectedByName': collectedByName,
    'collectedAt': Timestamp.fromDate(collectedAt),
  };
}

// ── LogEntry ───────────────────────────────────────────────────
class LogEntry {
  final String id;
  final String userId;
  final String userName;
  final String action;
  final String description;
  final DateTime timestamp;

  const LogEntry({
    required this.id,
    required this.userId,
    required this.userName,
    required this.action,
    required this.description,
    required this.timestamp,
  });

  factory LogEntry.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return LogEntry(
      id: doc.id,
      userId: d['userId'] ?? '',
      userName: d['userName'] ?? '',
      action: d['action'] ?? '',
      description: d['description'] ?? '',
      timestamp: (d['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'userName': userName,
    'action': action,
    'description': description,
    'timestamp': Timestamp.fromDate(timestamp),
  };
}
