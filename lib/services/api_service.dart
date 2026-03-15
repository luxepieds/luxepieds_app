import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/order.dart';
import '../models/user.dart';
import '../models/product.dart';
import '../models/payment_model.dart';

class ApiService {
  static const String scriptUrl =
      'https://script.google.com/macros/s/AKfycbyQNAO6OFcRiW1_yygPNo-yPAMDYIuICg55LjxrQo4r3ZSI83yKtXxGm1FgLaY5Nofs/exec';

  // التخزين المؤقت
  List<Order>? _cachedOrders;
  List<Product>? _cachedProducts;
  List<User>? _cachedUsers;
  DateTime? _lastOrdersFetch;
  DateTime? _lastProductsFetch;
  DateTime? _lastUsersFetch;
  final Duration _cacheDuration = const Duration(minutes: 5);

  // ================== تحديث شامل لكل شيء ==================
  Future<void> refreshAll() async {
    print('🔄 ===== بداية التحديث الشامل =====');

    _lastOrdersFetch = null;
    _cachedOrders = null;
    print('✅ تم إلغاء تخزين الطلبات');

    _lastProductsFetch = null;
    _cachedProducts = null;
    print('✅ تم إلغاء تخزين المنتجات');

    _lastUsersFetch = null;
    _cachedUsers = null;
    print('✅ تم إلغاء تخزين المستخدمين');

    print('🔄 ===== انتهى التحديث الشامل =====');
  }

  // ================== المستخدمين ==================
  Future<List<User>> getUsers({bool forceRefresh = false}) async {
    if (forceRefresh) {
      print('🔄 forceRefresh = true - جلب المستخدمين من الإنترنت مباشرة');
      _lastUsersFetch = null;
      _cachedUsers = null;
    }

    if (!forceRefresh &&
        _cachedUsers != null &&
        _lastUsersFetch != null &&
        DateTime.now().difference(_lastUsersFetch!) < _cacheDuration) {
      print('📦 جلب المستخدمين من الذاكرة المؤقتة...');
      return _cachedUsers!;
    }

    try {
      print('📡 جلب المستخدمين من الإنترنت...');
      final response = await http.get(Uri.parse('$scriptUrl?sheet=users'));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print('👥 عدد المستخدمين: ${data.length}');

        _cachedUsers = data.map((e) => User.fromJson(e)).toList();
        _lastUsersFetch = DateTime.now();

        return _cachedUsers!;
      }
    } catch (e) {
      print('❌ خطأ في جلب المستخدمين: $e');
    }

    if (_cachedUsers != null) {
      print('⚠️ استخدام البيانات المخزنة مؤقتاً (قديمة)');
      return _cachedUsers!;
    }

    return _mockUsers;
  }

  // ================== الطلبات ==================
  Future<List<Order>> getOrders({bool forceRefresh = false}) async {
    if (forceRefresh) {
      print('🔄 forceRefresh = true - جلب الطلبات من الإنترنت مباشرة');
      _lastOrdersFetch = null;
      _cachedOrders = null;
    }

    if (!forceRefresh &&
        _cachedOrders != null &&
        _lastOrdersFetch != null &&
        DateTime.now().difference(_lastOrdersFetch!) < _cacheDuration) {
      print('📦 جلب الطلبات من الذاكرة المؤقتة...');
      return _cachedOrders!;
    }

    try {
      print('📡 جلب الطلبات من الإنترنت...');
      final response = await http.get(Uri.parse('$scriptUrl?sheet=drop'));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print('📊 عدد الطلبات: ${data.length}');

        _cachedOrders = data.map((e) => Order.fromJson(e)).toList();
        _lastOrdersFetch = DateTime.now();

        return _cachedOrders!;
      }
    } catch (e) {
      print('❌ خطأ في جلب الطلبات: $e');
    }

    if (_cachedOrders != null) {
      print('⚠️ استخدام الطلبات المخزنة مؤقتاً (قديمة)');
      return _cachedOrders!;
    }

    return _mockOrders;
  }

  // ================== إضافة طلب ==================
  Future<bool> addOrder(Order order) async {
    try {
      print('=' * 50);
      print('🚀 بداية عملية إضافة طلب جديد');
      print('=' * 50);

      final orderJson = order.toJson();
      print('📦 البيانات المرسلة: $orderJson');

      final jsonBody = json.encode(orderJson);
      print('📤 JSON النهائي: $jsonBody');

      print('🌐 الرابط: $scriptUrl');

      final response = await http.post(
        Uri.parse(scriptUrl),
        headers: {'Content-Type': 'text/plain;charset=utf-8'},
        body: jsonBody,
      );

      print('📨 حالة الاستجابة: ${response.statusCode}');
      print('📨 محتوى الاستجابة: ${response.body}');

      if (response.statusCode == 200) {
        _lastOrdersFetch = null;
        _cachedOrders = null;
        print('🔄 تم إلغاء التخزين المؤقت للطلبات');
      }

      return response.statusCode == 200;
    } catch (e) {
      print('❌ خطأ في إضافة الطلب: $e');
      return false;
    }
  }

  // ================== المنتجات ==================
  Future<List<Product>> getProducts({bool forceRefresh = false}) async {
    if (forceRefresh) {
      print('🔄 forceRefresh = true - جلب المنتجات من الإنترنت مباشرة');
      _lastProductsFetch = null;
      _cachedProducts = null;
    }

    if (!forceRefresh &&
        _cachedProducts != null &&
        _lastProductsFetch != null &&
        DateTime.now().difference(_lastProductsFetch!) < _cacheDuration) {
      print('📦 جلب المنتجات من الذاكرة المؤقتة...');
      return _cachedProducts!;
    }

    try {
      print('📡 جلب المنتجات من الإنترنت...');
      final response = await http.get(Uri.parse('$scriptUrl?sheet=products'));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print('📦 عدد المنتجات: ${data.length}');

        _cachedProducts = data.map((e) => Product.fromJson(e)).toList();
        _lastProductsFetch = DateTime.now();

        return _cachedProducts!;
      }
    } catch (e) {
      print('❌ خطأ في جلب المنتجات: $e');
    }

    if (_cachedProducts != null) {
      print('⚠️ استخدام المنتجات المخزنة مؤقتاً (قديمة)');
      return _cachedProducts!;
    }

    return _mockProducts;
  }

  Future<bool> addProduct(Product product) async {
    try {
      print('📤 إضافة منتج جديد...');

      final Map<String, dynamic> data = {
        'action': 'addProduct',
        'id': product.id,
        'title': product.title,
        'description': product.description,
        'imageUrl': product.imageUrl,
        'prixDeBase': product.prixDeBase,
      };

      final response = await http.post(
        Uri.parse(scriptUrl),
        headers: {'Content-Type': 'text/plain;charset=utf-8'},
        body: json.encode(data),
      );

      if (response.statusCode == 200) {
        _lastProductsFetch = null;
        _cachedProducts = null;
      }

      return response.statusCode == 200;
    } catch (e) {
      print('❌ خطأ في إضافة المنتج: $e');
      return false;
    }
  }

  Future<bool> deleteProduct(String id) async {
    try {
      final response = await http.post(
        Uri.parse(scriptUrl),
        headers: {'Content-Type': 'text/plain;charset=utf-8'},
        body: json.encode({'action': 'deleteProduct', 'id': id}),
      );

      if (response.statusCode == 200) {
        _lastProductsFetch = null;
        _cachedProducts = null;
      }

      return response.statusCode == 200;
    } catch (e) {
      print('❌ خطأ في حذف المنتج: $e');
      return false;
    }
  }

  // ================== إضافة مسوق جديد ==================
  Future<bool> addAffiliate(User affiliate) async {
    try {
      print('📤 إضافة مسوق جديد: ${affiliate.clientName}');

      final Map<String, dynamic> data = {
        'action': 'addAffiliate',
        'client_name': affiliate.clientName,
        'code': affiliate.code,
        'role': affiliate.role,
        'commission_type': affiliate.commissionType,
        'fixed_amount': affiliate.fixedAmount,
      };

      final response = await http.post(
        Uri.parse(scriptUrl),
        headers: {'Content-Type': 'text/plain;charset=utf-8'},
        body: json.encode(data),
      );

      if (response.statusCode == 200) {
        _lastUsersFetch = null;
        _cachedUsers = null;
      }

      return response.statusCode == 200;
    } catch (e) {
      print('❌ خطأ في إضافة المسوق: $e');
      return false;
    }
  }

  // ================== تحديث بيانات مسوق ==================
  Future<bool> updateAffiliate(User affiliate) async {
    try {
      print('📤 تحديث بيانات المسوق: ${affiliate.clientName}');

      final Map<String, dynamic> data = {
        'action': 'updateAffiliate',
        'client_name': affiliate.clientName,
        'code': affiliate.code,
        'role': affiliate.role,
        'commission_type': affiliate.commissionType,
        'fixed_amount': affiliate.fixedAmount,
      };

      final response = await http.post(
        Uri.parse(scriptUrl),
        headers: {'Content-Type': 'text/plain;charset=utf-8'},
        body: json.encode(data),
      );

      if (response.statusCode == 200) {
        _lastUsersFetch = null;
        _cachedUsers = null;
      }

      return response.statusCode == 200;
    } catch (e) {
      print('❌ خطأ في تحديث المسوق: $e');
      return false;
    }
  }

  // ================== تحديث حالة دفع طلب ==================
  Future<bool> updateOrderPayment(Order order, String payeStatus) async {
    try {
      print('📤 تحديث حالة دفع الطلب...');

      final Map<String, dynamic> data = {
        'action': 'updateOrderPayment',
        'destinataire': order.destinataire,
        'client_name': order.clientName,
        'paye': payeStatus,
      };

      final response = await http.post(
        Uri.parse(scriptUrl),
        headers: {'Content-Type': 'text/plain;charset=utf-8'},
        body: json.encode(data),
      );

      if (response.statusCode == 200) {
        _lastOrdersFetch = null;
        _cachedOrders = null;
      }

      return response.statusCode == 200;
    } catch (e) {
      print('❌ خطأ في تحديث الدفع: $e');
      return false;
    }
  }

  // ================== تسجيل دفعة جديدة ==================
  Future<bool> recordPayment(Payment payment) async {
    try {
      print('📤 تسجيل دفعة جديدة...');

      final Map<String, dynamic> data = {
        'action': 'recordPayment',
        'id': payment.id,
        'client_name': payment.clientName,
        'amount': payment.amount,
        'date': payment.date.toIso8601String(),
        'method': payment.method,
        'note': payment.note,
        'orders_count': payment.ordersCount,
      };

      print('📦 البيانات المرسلة: $data');

      final response = await http.post(
        Uri.parse(scriptUrl),
        headers: {'Content-Type': 'text/plain;charset=utf-8'},
        body: json.encode(data),
      );

      print('📨 حالة الاستجابة: ${response.statusCode}');
      print('📨 محتوى الاستجابة: ${response.body}');

      return response.statusCode == 200;
    } catch (e) {
      print('❌ خطأ في تسجيل الدفعة: $e');
      return false;
    }
  }

  // ================== جلب كل المدفوعات ==================
  Future<List<Payment>> getAllPayments({bool forceRefresh = false}) async {
    try {
      print('📡 جلب كل المدفوعات...');
      final response = await http.get(Uri.parse('$scriptUrl?sheet=payments'));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print('📊 عدد المدفوعات: ${data.length}');
        return data.map((e) => Payment.fromJson(e)).toList();
      }
    } catch (e) {
      print('❌ خطأ في جلب المدفوعات: $e');
    }
    return [];
  }

  // ================== جلب مدفوعات مسوق معين ==================
  Future<List<Payment>> getAffiliatePayments(String clientName) async {
    try {
      print('📡 جلب مدفوعات المسوق: $clientName');
      final allPayments = await getAllPayments(forceRefresh: true);

      final filtered = allPayments.where((p) =>
      p.clientName.trim().toLowerCase() == clientName.trim().toLowerCase()
      ).toList();

      print('📊 عدد مدفوعات ${clientName}: ${filtered.length}');
      return filtered;
    } catch (e) {
      print('❌ خطأ في جلب مدفوعات المسوق: $e');
      return [];
    }
  }

  // ================== الإعدادات ==================
  Future<Map<String, String>> getSettings() async {
    try {
      final response = await http.get(Uri.parse('$scriptUrl?sheet=settings'));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        if (data.isNotEmpty) {
          return {
            'logo_url': data.last['logoUrl']?.toString() ?? _defaultLogo,
            'message': data.last['tagline']?.toString() ?? _defaultMessage,
          };
        }
      }
    } catch (e) {
      print('❌ خطأ في جلب الإعدادات: $e');
    }

    return {
      'logo_url': _defaultLogo,
      'message': _defaultMessage,
    };
  }

  Future<bool> updateSettings(String logoUrl, String message) async {
    try {
      final response = await http.post(
        Uri.parse(scriptUrl),
        headers: {'Content-Type': 'text/plain;charset=utf-8'},
        body: json.encode({
          'action': 'updateSettings',
          'logoUrl': logoUrl,
          'tagline': message,
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      print('❌ خطأ في تحديث الإعدادات: $e');
      return false;
    }
  }

  // ========== بيانات تجريبية احتياطية ==========
  final List<User> _mockUsers = [
    User(clientName: 'jamal', code: '1234'),
    User(clientName: 'Luxepieds', code: 'admin', role: 'admin'),
  ];

  final List<Order> _mockOrders = [];
  final List<Product> _mockProducts = [];

  static const String _defaultLogo = 'https://drive.google.com/uc?export=view&id=1gv3eNvAeRsFCUpLOP5_C4MBRa356fbDK';
  static const String _defaultMessage = 'أهلاً بكم في لوكس بيي';
}