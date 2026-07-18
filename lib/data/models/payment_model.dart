class Payment {
  final String id;
  final String tenantId;
  final String monthYear;
  final double amountPaid;
  final String status;
  final String? proofPath;
  final String paymentDate;

  Payment({
    required this.id,
    required this.tenantId,
    required this.monthYear,
    required this.amountPaid,
    required this.status,
    this.proofPath,
    required this.paymentDate,
  });

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'tenant_id': tenantId,
      'month_year': monthYear,
      'amount_paid': amountPaid,
      'status': status,
      'proof_path': proofPath,
      'payment_date': paymentDate,
    };
  }

  factory Payment.fromMap(Map map) {
    return Payment(
      id: map['id'],
      tenantId: map['tenant_id'],
      monthYear: map['month_year'],
      amountPaid: map['amount_paid'],
      status: map['status'],
      proofPath: map['proof_path'],
      paymentDate: map['payment_date'],
    );
  }
}