class User {
  final String clientName;
  final String code;
  final String role;
  String commissionType;  // 'fixed' أو 'profit'
  double fixedAmount;     // المبلغ الثابت (مثلاً 15 درهم) - فقط للنظام الثابت

  User({
    required this.clientName,
    required this.code,
    this.role = 'affiliate',
    this.commissionType = 'profit', // افتراضي: نظام الربح (الحالي)
    this.fixedAmount = 0.0,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      clientName: json['client_name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      role: json['role']?.toString() ?? 'affiliate',
      commissionType: json['commission_type']?.toString() ?? 'profit',
      fixedAmount: double.tryParse(json['fixed_amount']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'client_name': clientName,
      'code': code,
      'role': role,
      'commission_type': commissionType,
      'fixed_amount': fixedAmount,
    };
  }

  bool get isAdmin => clientName == 'Luxepieds';

  // دالة لحساب أرباح المسوق
  double calculateEarnings(double productBasePrice, double sellingPrice) {
    if (commissionType == 'fixed') {
      // النظام الثابت: يرجع المبلغ الثابت (مثل 15 درهم)
      return fixedAmount;
    } else {
      // نظام الربح: سعر البيع - سعر الأساس (الفرق كاملاً)
      double profit = sellingPrice - productBasePrice;
      if (profit < 0) return 0; // إذا كان هناك خسارة، لا ربح
      return profit;
    }
  }
}