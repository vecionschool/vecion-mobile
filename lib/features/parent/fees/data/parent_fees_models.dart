/// `GET /finance/settings`'s response — the school's bank account details.
class SchoolBankSettings {
  final String? bankName;
  final String? accountNumber;
  final String? accountName;

  const SchoolBankSettings({
    required this.bankName,
    required this.accountNumber,
    required this.accountName,
  });

  factory SchoolBankSettings.fromJson(Map<String, dynamic> json) {
    return SchoolBankSettings(
      bankName: json['bankName'] as String?,
      accountNumber: json['accountNumber'] as String?,
      accountName: json['accountName'] as String?,
    );
  }
}

class FeeStructureInfo {
  final String id;
  final String name;
  final String
  feeType; // tuition | transport | hostel | pta | exam | ict | other
  final double amount;

  const FeeStructureInfo({
    required this.id,
    required this.name,
    required this.feeType,
    required this.amount,
  });

  factory FeeStructureInfo.fromJson(Map<String, dynamic> json) {
    return FeeStructureInfo(
      id: json['id'] as String,
      name: json['name'] as String,
      feeType: json['feeType'] as String,
      amount: double.parse(json['amount'].toString()),
    );
  }
}

/// `GET /parents/me/children/:studentId/fees`'s response — one invoice.
class ChildInvoice {
  final String id;
  final FeeStructureInfo? feeStructure;
  final double amount;
  final double amountPaid;
  final String dueDate;
  final String status; // pending | partially_paid | paid | overdue
  final double lateFeeAmount;

  const ChildInvoice({
    required this.id,
    required this.feeStructure,
    required this.amount,
    required this.amountPaid,
    required this.dueDate,
    required this.status,
    this.lateFeeAmount = 0,
  });

  /// The balance still owed, including any applied late fee.
  double get outstanding => (amount - amountPaid).clamp(0, amount) + lateFeeAmount;
  bool get isOverdue => status == 'overdue';
  bool get isPaid => status == 'paid';

  factory ChildInvoice.fromJson(Map<String, dynamic> json) {
    final fs = json['feeStructure'] as Map<String, dynamic>?;
    return ChildInvoice(
      id: json['id'] as String,
      feeStructure: fs != null ? FeeStructureInfo.fromJson(fs) : null,
      amount: double.parse(json['amount'].toString()),
      amountPaid: double.parse(json['amountPaid'].toString()),
      dueDate: json['dueDate'] as String,
      status: json['status'] as String,
      lateFeeAmount: json['lateFeeAmount'] != null ? double.parse(json['lateFeeAmount'].toString()) : 0,
    );
  }
}

/// `GET /parents/me/children/:studentId/payments`'s response — one flattened payment.
class ChildPayment {
  final String id;
  final String invoiceId;
  final String? feeStructureName;
  final double amount;
  final String method;
  final String? reference;
  final String status; // pending | approved | rejected
  final String? rejectionReason;
  final DateTime createdAt;

  const ChildPayment({
    required this.id,
    required this.invoiceId,
    required this.feeStructureName,
    required this.amount,
    required this.method,
    required this.reference,
    required this.status,
    required this.rejectionReason,
    required this.createdAt,
  });

  bool get isApproved => status == 'approved';
  bool get isPending => status == 'pending';
  bool get isRejected => status == 'rejected';

  factory ChildPayment.fromJson(Map<String, dynamic> json) {
    return ChildPayment(
      id: json['id'] as String,
      invoiceId: json['invoiceId'] as String,
      feeStructureName: json['feeStructureName'] as String?,
      amount: double.parse(json['amount'].toString()),
      method: json['method'] as String,
      reference: json['reference'] as String?,
      status: json['status'] as String,
      rejectionReason: json['rejectionReason'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
