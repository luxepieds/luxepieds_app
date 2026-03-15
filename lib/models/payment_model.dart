class Payment {
  final String id;
  final String clientName;      // اسم المسوق
  final double amount;          // المبلغ المدفوع
  final DateTime date;          // تاريخ الدفع
  final String method;          // طريقة الدفع (نقدي، تحويل، شيك)
  final String note;            // ملاحظات
  final int ordersCount;        // عدد الطلبات في هذه الدفعة
  final List<String> orderIds;  // معرفات الطلبات (اختياري)

  Payment({
    required this.id,
    required this.clientName,
    required this.amount,
    required this.date,
    required this.method,
    required this.note,
    required this.ordersCount,
    this.orderIds = const [],
  });

  factory Payment.fromJson(Map<String, dynamic> json) {
    return Payment(
      id: json['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
      clientName: json['client_name']?.toString() ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      method: json['method']?.toString() ?? 'نقدي',
      note: json['note']?.toString() ?? '',
      ordersCount: int.tryParse(json['orders_count']?.toString() ?? '0') ?? 0,
      orderIds: json['order_ids'] != null
          ? List<String>.from(json['order_ids'])
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'client_name': clientName,
      'amount': amount,
      'date': date.toIso8601String(),
      'method': method,
      'note': note,
      'orders_count': ordersCount,
      'order_ids': orderIds,
    };
  }
}