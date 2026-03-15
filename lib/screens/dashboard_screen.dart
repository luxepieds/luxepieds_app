import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../models/user.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../widgets/dynamic_header.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _apiService = ApiService();
  final _storageService = StorageService();

  User? _user;
  List<Order> _orders = [];
  List<Product> _products = [];
  List<Order> _filteredOrders = [];
  List<Order> _displayedOrders = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _page = 0;
  final int _pageSize = 20;
  String _searchQuery = '';
  String _activeFilter = 'all';
  final ScrollController _scrollController = ScrollController();

  // الأرباح المقسمة للمسوق
  double _totalEarnings = 0;      // إجمالي الأرباح (كل الطلبات المكتملة)
  double _paidEarnings = 0;       // الأرباح المدفوعة
  double _unpaidEarnings = 0;     // الأرباح غير المدفوعة (المستحقة)

  final List<String> _validStatuses = [
    'livré', 'livre',
    'mise en distribution', 'mise',
    'refuser', 'refuse',
    'client injoignable', 'injoignable'
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  Future<void> _loadData({bool forceRefresh = false}) async {
    setState(() => _isLoading = true);

    try {
      final user = await _storageService.getUser();
      if (user == null) {
        Navigator.pushReplacementNamed(context, '/login');
        return;
      }

      _user = user;

      final allOrders = await _apiService.getOrders(forceRefresh: forceRefresh);
      final allProducts = await _apiService.getProducts(forceRefresh: forceRefresh);

      final userOrders = allOrders
          .where((order) =>
      order.clientName.trim().toLowerCase() == user.clientName.trim().toLowerCase())
          .toList();

      setState(() {
        _orders = userOrders;
        _products = allProducts;
        _filteredOrders = userOrders;
        _activeFilter = 'all';
        _isLoading = false;
        _resetPagination();
      });

      print('📦 عدد المنتجات: ${_products.length}');
      print('📋 عدد الطلبات: ${_orders.length}');

      // حساب الأرباح المقسمة
      _calculateEarnings();

    } catch (e) {
      print('❌ خطأ في تحميل البيانات: $e');
      setState(() => _isLoading = false);
    }
  }

  // دالة حساب الأرباح المقسمة
  void _calculateEarnings() {
    _totalEarnings = 0;
    _paidEarnings = 0;
    _unpaidEarnings = 0;

    for (var order in _orders) {
      if (order.situation.toLowerCase().contains('livré')) {
        final earning = _calculateMarge(order);
        _totalEarnings += earning;

        if (order.paye == 'Oui') {
          _paidEarnings += earning;
        } else {
          _unpaidEarnings += earning;
        }
      }
    }
  }

  void _resetPagination() {
    _page = 0;
    _hasMore = true;
    _displayedOrders = [];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadMore();
      }
    });
  }

  void _loadMore() {
    if (_isLoadingMore || !_hasMore || !mounted) return;

    int start = _page * _pageSize;
    int end = start + _pageSize;

    if (start >= _filteredOrders.length) {
      setState(() {
        _hasMore = false;
      });
      return;
    }

    if (end > _filteredOrders.length) {
      end = _filteredOrders.length;
    }

    Future.microtask(() {
      if (mounted) {
        setState(() {
          _isLoadingMore = true;
        });

        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            setState(() {
              _displayedOrders.addAll(_filteredOrders.sublist(start, end));
              _page++;
              _isLoadingMore = false;
            });
          }
        });
      }
    });
  }

  double _calculateMarge(Order order) {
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

    if (_user != null) {
      return _user!.calculateEarnings(product.prixDeBase, order.prix);
    }

    return 0;
  }

  void _filterOrders(String filter) {
    if (_orders.isEmpty) {
      setState(() {
        _filteredOrders = [];
        _activeFilter = filter;
        _resetPagination();
      });
      return;
    }

    List<Order> filteredList = [];

    if (filter == 'all') {
      filteredList = List.from(_orders);
    } else if (filter == 'pending') {
      filteredList = _orders.where((o) {
        final status = (o.situation ?? '').toLowerCase();
        return status.contains('mise');
      }).toList();
    } else if (filter == 'failed') {
      filteredList = _orders.where((o) {
        final status = (o.situation ?? '').toLowerCase();
        return status.contains('refus') || status.contains('injoignable');
      }).toList();
    } else if (filter == 'delivered') {
      filteredList = _orders.where((o) {
        final status = (o.situation ?? '').toLowerCase();
        return status.contains('livré');
      }).toList();
    }

    if (_searchQuery.isNotEmpty && filteredList.isNotEmpty) {
      final query = _searchQuery.toLowerCase().trim();
      filteredList = filteredList.where((order) {
        return (order.destinataire?.toLowerCase() ?? '').contains(query) ||
            (order.ville?.toLowerCase() ?? '').contains(query) ||
            (order.reference?.toLowerCase() ?? '').contains(query);
      }).toList();
    }

    setState(() {
      _filteredOrders = filteredList;
      _activeFilter = filter;
      _resetPagination();
    });
  }

  void _updateSearch(String value) {
    setState(() {
      _searchQuery = value;
    });
    _filterOrders(_activeFilter);
  }

  Future<void> _logout() async {
    await _storageService.removeUser();
    if (mounted) {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  String _getDisplayStatus(String situation) {
    if (situation == null || situation.isEmpty) return 'قيد المعالجة';
    final trimmed = situation.trim();
    if (trimmed.isEmpty) return 'قيد المعالجة';

    for (String valid in _validStatuses) {
      if (trimmed.toLowerCase().contains(valid.toLowerCase())) {
        return trimmed;
      }
    }
    return 'قيد المعالجة';
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 24, color: Colors.grey.shade700),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 11),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentOrders = _orders;

    int totalOrders = currentOrders.length;
    int pendingOrders = 0;
    int deliveredOrders = 0;
    int failedOrders = 0;

    if (currentOrders.isNotEmpty) {
      pendingOrders = currentOrders.where((o) {
        final status = (o.situation ?? '').toLowerCase();
        return status.contains('mise');
      }).length;

      deliveredOrders = currentOrders.where((o) {
        final status = (o.situation ?? '').toLowerCase();
        return status.contains('livré');
      }).length;

      failedOrders = currentOrders.where((o) {
        final status = (o.situation ?? '').toLowerCase();
        return status.contains('refus') || status.contains('injoignable');
      }).length;
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: Colors.white,
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.shopping_bag,
                    color: Colors.blue.shade700, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'مرحباً ${_user?.clientName ?? ''}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      _user?.clientName == 'Luxepieds'
                          ? 'مدير النظام'
                          : 'مسوق معتمد',
                      style: TextStyle(
                        fontSize: 12,
                        color: _user?.clientName == 'Luxepieds'
                            ? Colors.amber.shade800
                            : Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.refresh, color: Colors.grey.shade700),
              onPressed: () async {
                print('🔄 الضغط على زر التحديث الشامل');
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('جاري تحديث البيانات...'),
                    duration: Duration(seconds: 1),
                  ),
                );
                await _apiService.refreshAll();
                await _loadData(forceRefresh: true);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('✅ تم تحديث كل البيانات'),
                      backgroundColor: Colors.green,
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              },
            ),
            IconButton(
              icon: Icon(Icons.logout, color: Colors.grey.shade700),
              onPressed: _logout,
            ),
          ],
        ),
        body: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
            onRefresh: () => _loadData(forceRefresh: true),
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: DynamicHeader(
                    user: _user,
                    onUpdate: () {
                      setState(() {});
                    },
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 8)),

                // بطاقة الأرباح المقسمة (للمسوقين والمدير)
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.green.shade400, Colors.green.shade600],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.green.shade200,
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
                              'إجمالي أرباحك',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              '${_totalEarnings.toStringAsFixed(0)} د.م',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // نظام العمولة
                        Text(
                          _user?.clientName == 'Luxepieds'
                              ? '👑 مدير النظام'
                              : (_user?.commissionType == 'fixed'
                              ? '💰 نظام ثابت: ${_user?.fixedAmount} درهم/طلب'
                              : '📈 نظام ربح: الفرق كاملاً'),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),

                        const SizedBox(height: 12),

                        // تقسيم الأرباح (مدفوع / غير مدفوع)
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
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
                                      Icon(Icons.check_circle, size: 16, color: Colors.green.shade200),
                                      const SizedBox(width: 6),
                                      const Text(
                                        'المدفوع:',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '${_paidEarnings.toStringAsFixed(0)} د.م',
                                    style: TextStyle(
                                      color: Colors.green.shade200,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),

                              // الأرباح غير المدفوعة (المستحقة)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.hourglass_empty, size: 16, color: Colors.orange.shade200),
                                      const SizedBox(width: 6),
                                      const Text(
                                        'المستحق:',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '${_unpaidEarnings.toStringAsFixed(0)} د.م',
                                    style: TextStyle(
                                      color: Colors.orange.shade200,
                                      fontSize: 16,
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

                SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        _buildStatCard(
                          title: '📦 إجمالي الطلبات',
                          value: totalOrders.toString(),
                          icon: Icons.receipt_long,
                          filter: 'all',
                          isActive: _activeFilter == 'all',
                          color: Colors.grey,
                          onTap: _filterOrders,
                        ),
                        const SizedBox(width: 8),
                        _buildStatCard(
                          title: '🚚 قيد التوصيل',
                          value: pendingOrders.toString(),
                          icon: Icons.local_shipping,
                          filter: 'pending',
                          isActive: _activeFilter == 'pending',
                          color: Colors.blue,
                          onTap: _filterOrders,
                        ),
                        const SizedBox(width: 8),
                        _buildStatCard(
                          title: '❌ فشل في التوصيل',
                          value: failedOrders.toString(),
                          icon: Icons.error_outline,
                          filter: 'failed',
                          isActive: _activeFilter == 'failed',
                          color: Colors.orange,
                          onTap: _filterOrders,
                        ),
                        const SizedBox(width: 8),
                        _buildStatCard(
                          title: '✅ مكتمل',
                          value: deliveredOrders.toString(),
                          icon: Icons.check_circle,
                          filter: 'delivered',
                          isActive: _activeFilter == 'delivered',
                          color: Colors.green,
                          onTap: _filterOrders,
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.shade200,
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: TextField(
                        onChanged: _updateSearch,
                        decoration: InputDecoration(
                          hintText: 'بحث عن طلب...',
                          prefixIcon: Icon(Icons.search,
                              color: Colors.grey.shade400),
                          border: InputBorder.none,
                          contentPadding:
                          const EdgeInsets.symmetric(vertical: 15),
                        ),
                      ),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 16)),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _activeFilter == 'all'
                              ? 'جميع الطلبات'
                              : _activeFilter == 'pending'
                              ? '🚚 طلبات قيد التوصيل'
                              : _activeFilter == 'failed'
                              ? '❌ الطلبات الفاشلة'
                              : '✅ الطلبات المكتملة',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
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

                _filteredOrders.isEmpty
                    ? SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 80,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _activeFilter == 'all'
                              ? 'لا توجد طلبات'
                              : _activeFilter == 'pending'
                              ? 'لا توجد طلبات قيد التوصيل'
                              : _activeFilter == 'failed'
                              ? 'لا توجد طلبات فاشلة'
                              : 'لا توجد طلبات مكتملة',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'جرب فلتر آخر',
                          style: TextStyle(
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
                      if (index >= _displayedOrders.length) {
                        return null;
                      }

                      final order = _displayedOrders[index];
                      final marge = _calculateMarge(order);

                      return Container(
                        margin: const EdgeInsets.only(
                          bottom: 12,
                          left: 16,
                          right: 16,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.shade100,
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding:
                                    const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade100,
                                      borderRadius:
                                      BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.person,
                                      size: 18,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          order.destinataire,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight:
                                            FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          order.ville,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: Colors
                                                .grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding:
                                    const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade200,
                                      borderRadius:
                                      BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      _getDisplayStatus(
                                          order.situation),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey.shade800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Divider(color: Colors.grey.shade100),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  _buildInfoItem(
                                    icon: Icons.phone,
                                    value: order.telephone,
                                  ),
                                  const SizedBox(width: 16),
                                  _buildInfoItem(
                                    icon: Icons.qr_code_scanner,
                                    value: order.reference.isEmpty
                                        ? 'بدون مرجع'
                                        : order.reference,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  _buildInfoItem(
                                    icon: Icons
                                        .production_quantity_limits,
                                    value:
                                    'الكمية: ${order.qteProduit}',
                                  ),
                                  const SizedBox(width: 16),
                                  _buildInfoItem(
                                    icon: Icons.attach_money,
                                    value:
                                    '${order.prix.toStringAsFixed(0)} د.م',
                                    isPrice: true,
                                  ),
                                ],
                              ),

                              // ✅ التعديل هنا: الربح يظهر فقط للطلبات المكتملة
                              if (order.situation.toLowerCase().contains('livré') && marge != 0) ...[
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: marge > 0
                                        ? Colors.green.shade50
                                        : Colors.red.shade50,
                                    borderRadius:
                                    BorderRadius.circular(8),
                                    border: Border.all(
                                      color: marge > 0
                                          ? Colors.green.shade200
                                          : Colors.red.shade200,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment
                                        .spaceBetween,
                                    children: [
                                      Text(
                                        marge > 0
                                            ? 'الربح:'
                                            : 'الخسارة:',
                                        style: TextStyle(
                                          fontWeight:
                                          FontWeight.bold,
                                          color: marge > 0
                                              ? Colors.green
                                              : Colors.red,
                                        ),
                                      ),
                                      Text(
                                        '${marge.abs().toStringAsFixed(0)} د.م',
                                        style: TextStyle(
                                          fontWeight:
                                          FontWeight.bold,
                                          color: marge > 0
                                              ? Colors.green
                                              : Colors.red,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              // علامة مدفوع/غير مدفوع
                              if (order.paye == 'Oui')
                                Container(
                                  margin:
                                  const EdgeInsets.only(top: 8),
                                  padding: const EdgeInsets
                                      .symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.green.shade50,
                                    borderRadius:
                                    BorderRadius.circular(8),
                                    border: Border.all(
                                        color:
                                        Colors.green.shade200),
                                  ),
                                  child: Row(
                                    mainAxisSize:
                                    MainAxisSize.min,
                                    children: [
                                      Icon(Icons.check_circle,
                                          size: 16,
                                          color: Colors
                                              .green.shade700),
                                      const SizedBox(width: 4),
                                      Text(
                                        'مدفوع',
                                        style: TextStyle(
                                          color:
                                          Colors.green.shade700,
                                          fontWeight:
                                          FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                Container(
                                  margin:
                                  const EdgeInsets.only(top: 8),
                                  padding: const EdgeInsets
                                      .symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.shade50,
                                    borderRadius:
                                    BorderRadius.circular(8),
                                    border: Border.all(
                                        color: Colors
                                            .orange.shade200),
                                  ),
                                  child: Row(
                                    mainAxisSize:
                                    MainAxisSize.min,
                                    children: [
                                      Icon(Icons.hourglass_empty,
                                          size: 16,
                                          color: Colors
                                              .orange.shade700),
                                      const SizedBox(width: 4),
                                      Text(
                                        'غير مدفوع',
                                        style: TextStyle(
                                          color: Colors
                                              .orange.shade700,
                                          fontWeight:
                                          FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                              if (order.commentaire.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade50,
                                    borderRadius:
                                    BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.comment,
                                        size: 14,
                                        color: Colors.grey.shade500,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          order.commentaire,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors
                                                .grey.shade700,
                                            fontStyle:
                                            FontStyle.italic,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                    childCount: _displayedOrders.length,
                  ),
                ),

                if (_isLoadingMore)
                  SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: const Center(
                        child: CircularProgressIndicator(),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: BottomAppBar(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildNavItem(
                  icon: Icons.image,
                  label: 'المنتجات',
                  onTap: () => Navigator.pushNamed(context, '/gallery'),
                ),
                _buildNavItem(
                  icon: Icons.add,
                  label: 'طلب جديد',
                  onTap: () => Navigator.pushNamed(context, '/add-order'),
                ),
                _buildNavItem(
                  icon: Icons.bar_chart,
                  label: 'الإحصائيات',
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('قريبًا')),
                    );
                  },
                ),
                if (_user?.clientName == 'Luxepieds')
                  _buildNavItem(
                    icon: Icons.settings,
                    label: 'إدارة المسوقين',
                    onTap: () => Navigator.pushNamed(context, '/manage-affiliates'),
                  ),
              ],
            ),
          ),
        ),
        floatingActionButton: null,
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required String filter,
    required bool isActive,
    required MaterialColor color,
    required Function(String) onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(filter),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isActive ? color.shade50 : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive ? color.shade200 : Colors.transparent,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.shade100,
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: isActive ? color.shade100 : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  color: isActive ? color.shade700 : Colors.grey.shade700,
                  size: 16,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isActive ? color.shade700 : Colors.black87,
                ),
              ),
              Text(
                title,
                style: TextStyle(
                  fontSize: 8,
                  color: isActive ? color.shade600 : Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String value,
    bool isPrice = false,
  }) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, size: 14, color: Colors.grey.shade500),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                color: isPrice ? Colors.blue.shade700 : Colors.grey.shade800,
                fontWeight: isPrice ? FontWeight.bold : FontWeight.normal,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}