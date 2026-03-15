import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../models/user.dart';
import '../models/order.dart';
import '../models/product.dart';
import 'payment_screen.dart';
import 'payment_archive_screen.dart';

class AffiliateStatsScreen extends StatefulWidget {
  final User affiliate;
  const AffiliateStatsScreen({super.key, required this.affiliate});

  @override
  State<AffiliateStatsScreen> createState() => _AffiliateStatsScreenState();
}

class _AffiliateStatsScreenState extends State<AffiliateStatsScreen> {
  final _apiService = ApiService();
  final _storageService = StorageService();

  List<Order> _allOrders = [];
  List<Order> _affiliateOrders = [];
  List<Product> _products = [];
  bool _isLoading = true;

  // إحصائيات
  int _totalOrders = 0;
  int _deliveredOrders = 0;
  int _pendingOrders = 0;
  int _cancelledOrders = 0;

  // الأرباح المقسمة
  double _totalEarnings = 0;      // إجمالي الأرباح (كل الطلبات المكتملة)
  double _paidEarnings = 0;       // الأرباح المدفوعة
  double _unpaidEarnings = 0;     // الأرباح غير المدفوعة (المستحقة)

  List<Order> _filteredOrders = [];
  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final currentUser = await _storageService.getUser();
      if (currentUser == null || !currentUser.isAdmin) {
        Navigator.pop(context);
        return;
      }

      // جلب جميع الطلبات والمنتجات
      _allOrders = await _apiService.getOrders(forceRefresh: true);
      _products = await _apiService.getProducts(forceRefresh: true);

      // فلترة طلبات هذا المسوق
      _affiliateOrders = _allOrders.where((order) =>
      order.clientName.trim().toLowerCase() ==
          widget.affiliate.clientName.trim().toLowerCase()
      ).toList();

      // حساب الإحصائيات
      _calculateStats();

      setState(() {
        _filteredOrders = _affiliateOrders;
        _isLoading = false;
      });

    } catch (e) {
      print('❌ خطأ في تحميل البيانات: $e');
      setState(() => _isLoading = false);
    }
  }

  void _calculateStats() {
    _totalOrders = _affiliateOrders.length;
    _deliveredOrders = 0;
    _pendingOrders = 0;
    _cancelledOrders = 0;

    // إعادة تعيين الأرباح
    _totalEarnings = 0;
    _paidEarnings = 0;
    _unpaidEarnings = 0;

    for (var order in _affiliateOrders) {
      final status = order.situation.toLowerCase();

      if (status.contains('livré')) {
        _deliveredOrders++;
        final earning = _calculateOrderEarning(order);

        // إضافة إلى إجمالي الأرباح
        _totalEarnings += earning;

        // تقسيم حسب حالة الدفع
        if (order.paye == 'Oui') {
          _paidEarnings += earning;        // مدفوع
        } else {
          _unpaidEarnings += earning;      // غير مدفوع (مستحق)
        }
      } else if (status.contains('refus') || status.contains('injoignable')) {
        _cancelledOrders++;
      } else if (status.contains('mise')) {
        _pendingOrders++;
      }
    }
  }

  double _calculateOrderEarning(Order order) {
    final product = _products.firstWhere(
          (p) => p.title.trim().toLowerCase() == order.reference.trim().toLowerCase(),
      orElse: () => Product(
        id: '',
        title: '',
        description: '',
        imageUrl: '',
        prixDeBase: 0,
        createdAt: '',
      ),
    );

    return widget.affiliate.calculateEarnings(product.prixDeBase, order.prix);
  }

  void _filterOrders(String filter) {
    setState(() {
      _selectedFilter = filter;
      if (filter == 'all') {
        _filteredOrders = _affiliateOrders;
      } else if (filter == 'delivered') {
        _filteredOrders = _affiliateOrders.where((o) =>
            o.situation.toLowerCase().contains('livré')
        ).toList();
      } else if (filter == 'pending') {
        _filteredOrders = _affiliateOrders.where((o) =>
            o.situation.toLowerCase().contains('mise')
        ).toList();
      } else if (filter == 'cancelled') {
        _filteredOrders = _affiliateOrders.where((o) =>
        o.situation.toLowerCase().contains('refus') ||
            o.situation.toLowerCase().contains('injoignable')
        ).toList();
      }
    });
  }

  String _getStatusArabic(String situation) {
    if (situation.toLowerCase().contains('livré')) {
      return '✅ مكتمل';
    } else if (situation.toLowerCase().contains('mise')) {
      return '🚚 قيد التوصيل';
    } else if (situation.toLowerCase().contains('refus')) {
      return '❌ مرفوض';
    } else if (situation.toLowerCase().contains('injoignable')) {
      return '📵 غير قابل للاتصال';
    }
    return '⏳ قيد المعالجة';
  }

  Color _getStatusColor(String situation) {
    if (situation.toLowerCase().contains('livré')) {
      return Colors.green;
    } else if (situation.toLowerCase().contains('mise')) {
      return Colors.blue;
    } else if (situation.toLowerCase().contains('refus') ||
        situation.toLowerCase().contains('injoignable')) {
      return Colors.red;
    }
    return Colors.orange;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text('إحصائيات ${widget.affiliate.clientName}'),
          backgroundColor: Colors.white,
          elevation: 0,
          actions: [
            // زر الأرشيف
            IconButton(
              icon: const Icon(Icons.archive, color: Colors.purple),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PaymentArchiveScreen(affiliate: widget.affiliate),
                  ),
                );
              },
            ),
            // زر الدفع (يظهر فقط إذا كان هناك أرباح غير مدفوعة)
            if (_unpaidEarnings > 0)
              IconButton(
                icon: const Icon(Icons.payment, color: Colors.green),
                onPressed: () async {
                  final unpaidOrders = _affiliateOrders.where((order) =>
                  order.situation.toLowerCase().contains('livré') &&
                      order.paye == 'Non'
                  ).toList();

                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PaymentScreen(
                        affiliate: widget.affiliate,
                        unpaidOrders: unpaidOrders,
                        totalAmount: _unpaidEarnings,
                      ),
                    ),
                  );

                  if (result == true) {
                    _loadData();
                  }
                },
              ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
          onRefresh: _loadData,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // بطاقة الأرباح المقسمة
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.blue.shade400, Colors.blue.shade600],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.shade200,
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // إجمالي الأرباح
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'إجمالي الأرباح',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            '${_totalEarnings.toStringAsFixed(0)} د.م',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // نظام العمولة
                      Text(
                        widget.affiliate.commissionType == 'fixed'
                            ? '💰 نظام ثابت: ${widget.affiliate.fixedAmount} درهم/طلب'
                            : '📈 نظام ربح: الفرق كاملاً',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),

                      const SizedBox(height: 16),

                      // تقسيم الأرباح (مدفوع / غير مدفوع)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          children: [
                            // الأرباح المدفوعة
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.check_circle, size: 16, color: Colors.green.shade300),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'المدفوع:',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '${_paidEarnings.toStringAsFixed(0)} د.م',
                                  style: TextStyle(
                                    color: Colors.green.shade300,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            // الأرباح غير المدفوعة (المستحقة)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.hourglass_empty, size: 16, color: Colors.orange.shade300),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'المستحق (غير مدفوع):',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '${_unpaidEarnings.toStringAsFixed(0)} د.م',
                                  style: TextStyle(
                                    color: Colors.orange.shade300,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // بطاقات الإحصائيات السريعة
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _buildStatCard(
                        title: '📦 الكلي',
                        value: _totalOrders.toString(),
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 8),
                      _buildStatCard(
                        title: '✅ المكتمل',
                        value: _deliveredOrders.toString(),
                        color: Colors.green,
                      ),
                      const SizedBox(width: 8),
                      _buildStatCard(
                        title: '🚚 قيد التوصيل',
                        value: _pendingOrders.toString(),
                        color: Colors.blue,
                      ),
                      const SizedBox(width: 8),
                      _buildStatCard(
                        title: '❌ الملغى',
                        value: _cancelledOrders.toString(),
                        color: Colors.red,
                      ),
                    ],
                  ),
                ),
              ),

              // أزرار الفلترة
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      _buildFilterChip('الكل', 'all', Colors.grey),
                      const SizedBox(width: 8),
                      _buildFilterChip('المكتمل', 'delivered', Colors.green),
                      const SizedBox(width: 8),
                      _buildFilterChip('قيد التوصيل', 'pending', Colors.blue),
                      const SizedBox(width: 8),
                      _buildFilterChip('الملغى', 'cancelled', Colors.red),
                    ],
                  ),
                ),
              ),

              // عنوان القائمة
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'الطلبات',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      Text(
                        '${_filteredOrders.length} طلب',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 8)),

              // قائمة الطلبات
              _filteredOrders.isEmpty
                  ? SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.inbox,
                        size: 80,
                        color: Colors.grey.shade300,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'لا توجد طلبات',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'لم يقم هذا المسوق بإضافة طلبات بعد',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
              )
                  : SliverList(
                delegate: SliverChildBuilderDelegate(
                      (context, index) {
                    final order = _filteredOrders[index];
                    final earning = _calculateOrderEarning(order);

                    return Container(
                      margin: const EdgeInsets.only(
                        bottom: 8,
                        left: 16,
                        right: 16,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.shade100,
                            blurRadius: 5,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: _getStatusColor(order.situation).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.shopping_bag,
                                    size: 16,
                                    color: _getStatusColor(order.situation),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        order.destinataire,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        order.ville,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // علامة مدفوع/غير مدفوع
                                if (order.paye == 'Oui')
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade50,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: Colors.green.shade200),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.check_circle, size: 12, color: Colors.green.shade700),
                                        const SizedBox(width: 4),
                                        Text(
                                          'مدفوع',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.green.shade700,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.orange.shade50,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: Colors.orange.shade200),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.hourglass_empty, size: 12, color: Colors.orange.shade700),
                                        const SizedBox(width: 4),
                                        Text(
                                          'غير مدفوع',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.orange.shade700,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Divider(color: Colors.grey.shade100),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Icon(Icons.phone, size: 14, color: Colors.grey.shade500),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          order.telephone,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Row(
                                    children: [
                                      Icon(Icons.production_quantity_limits, size: 14, color: Colors.grey.shade500),
                                      const SizedBox(width: 4),
                                      Text(
                                        'الكمية: ${order.qteProduit}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'السعر: ${order.prix.toStringAsFixed(0)} د.م',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue.shade700,
                                  ),
                                ),
                                if (order.situation.toLowerCase().contains('livré'))
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade50,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'الربح: +${earning.toStringAsFixed(0)} د.م',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.green.shade700,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  childCount: _filteredOrders.length,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required MaterialColor color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.shade200, width: 1),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color.shade700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 11,
                color: color.shade600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, MaterialColor color) {
    return Expanded(
      child: FilterChip(
        label: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: _selectedFilter == value ? Colors.white : color.shade700,
          ),
        ),
        selected: _selectedFilter == value,
        onSelected: (selected) => _filterOrders(value),
        backgroundColor: Colors.white,
        selectedColor: color,
        checkmarkColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: color.shade200),
        ),
      ),
    );
  }
}