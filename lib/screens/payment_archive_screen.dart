import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../models/user.dart';
import '../models/payment_model.dart';

class PaymentArchiveScreen extends StatefulWidget {
  final User? affiliate; // إذا كان null، يعني المدير يرى كل شيء
  const PaymentArchiveScreen({super.key, this.affiliate});

  @override
  State<PaymentArchiveScreen> createState() => _PaymentArchiveScreenState();
}

class _PaymentArchiveScreenState extends State<PaymentArchiveScreen> {
  final _apiService = ApiService();
  final _storageService = StorageService();

  List<Payment> _payments = [];
  bool _isLoading = true;
  User? _currentUser;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final currentUser = await _storageService.getUser();
      if (currentUser == null) {
        Navigator.pop(context);
        return;
      }

      _currentUser = currentUser;

      List<Payment> payments;

      if (widget.affiliate != null) {
        // إذا كان هناك مسوق محدد، جلب مدفوعاته
        payments = await _apiService.getAffiliatePayments(widget.affiliate!.clientName);
      } else if (currentUser.isAdmin) {
        // إذا كان المدير، جلب كل المدفوعات
        payments = await _apiService.getAllPayments(forceRefresh: true);
      } else {
        // إذا كان مسوق عادي، جلب مدفوعاته فقط
        payments = await _apiService.getAffiliatePayments(currentUser.clientName);
      }

      // ترتيب من الأحدث إلى الأقدم
      payments.sort((a, b) => b.date.compareTo(a.date));

      setState(() {
        _payments = payments;
        _isLoading = false;
      });

    } catch (e) {
      print('❌ خطأ في تحميل المدفوعات: $e');
      setState(() => _isLoading = false);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  IconData _getMethodIcon(String method) {
    switch (method) {
      case 'نقدي':
        return Icons.money;
      case 'تحويل بنكي':
        return Icons.account_balance;
      case 'شيك':
        return Icons.receipt;
      default:
        return Icons.payment;
    }
  }

  @override
  Widget build(BuildContext context) {
    String title = 'أرشيف المدفوعات';
    if (widget.affiliate != null) {
      title = 'مدفوعات ${widget.affiliate!.clientName}';
    } else if (_currentUser != null && !_currentUser!.isAdmin) {
      title = 'مدفوعاتي السابقة';
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          backgroundColor: Colors.white,
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadData,
            ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _payments.isEmpty
            ? Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.archive_outlined,
                size: 80,
                color: Colors.grey.shade300,
              ),
              const SizedBox(height: 16),
              Text(
                widget.affiliate != null
                    ? 'لا توجد مدفوعات لهذا المسوق'
                    : 'لا توجد مدفوعات مسجلة',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        )
            : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _payments.length,
          itemBuilder: (context, index) {
            final payment = _payments[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            _getMethodIcon(payment.method),
                            color: Colors.green.shade700,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.affiliate != null
                                    ? 'دفعة بتاريخ ${_formatDate(payment.date)}'
                                    : '${payment.clientName} - ${_formatDate(payment.date)}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                payment.method,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${payment.amount.toStringAsFixed(0)} د.م',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Divider(color: Colors.grey.shade100),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.receipt_long,
                          size: 16,
                          color: Colors.grey.shade500,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${payment.ordersCount} طلب',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(width: 16),
                        if (payment.note.isNotEmpty) ...[
                          Icon(
                            Icons.note,
                            size: 16,
                            color: Colors.grey.shade500,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              payment.note,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade700,
                                fontStyle: FontStyle.italic,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}