import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../models/user.dart';
import '../models/order.dart';
import '../models/product.dart';

class AddOrderScreen extends StatefulWidget {
  const AddOrderScreen({super.key});

  @override
  State<AddOrderScreen> createState() => _AddOrderScreenState();
}

class _AddOrderScreenState extends State<AddOrderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _apiService = ApiService();
  final _storageService = StorageService();

  User? _user;
  List<Product> _products = [];
  Product? _selectedProduct;

  bool _isLoading = false;
  bool _isSuccess = false;
  String? _errorMessage;

  final _destinataireController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _adresseController = TextEditingController();
  final _prixVenteController = TextEditingController();
  final _villeController = TextEditingController();
  final _commentaireController = TextEditingController();
  final _referenceController = TextEditingController();
  final _qteController = TextEditingController(text: '1');

  double _prixDeBase = 0;
  double _marge = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = await _storageService.getUser();
    if (user == null) {
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }
    _user = user;
    _products = await _apiService.getProducts();
    setState(() {});
  }

  @override
  void dispose() {
    _destinataireController.dispose();
    _telephoneController.dispose();
    _adresseController.dispose();
    _prixVenteController.dispose();
    _villeController.dispose();
    _commentaireController.dispose();
    _referenceController.dispose();
    _qteController.dispose();
    super.dispose();
  }

  void _selectProduct(Product? product) {
    setState(() {
      _selectedProduct = product;
      if (product != null) {
        _prixDeBase = product.prixDeBase;
        _referenceController.text = product.title;
      } else {
        _prixDeBase = 0;
        _referenceController.clear();
      }
      _calculateMarge();
    });
  }

  void _calculateMarge() {
    double prixVente = double.tryParse(_prixVenteController.text) ?? 0;
    setState(() {
      _marge = prixVente - _prixDeBase;
    });
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate() || _user == null || _selectedProduct == null) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final order = Order(
        destinataire: _destinataireController.text,
        telephone: _telephoneController.text,
        adresse: _adresseController.text,
        prix: double.tryParse(_prixVenteController.text) ?? 0,
        ville: _villeController.text,
        commentaire: _commentaireController.text,
        reference: _selectedProduct!.title,
        qteProduit: int.tryParse(_qteController.text) ?? 1,
        clientName: _user!.clientName,
      );

      final success = await _apiService.addOrder(order);

      if (success && mounted) {
        setState(() => _isSuccess = true);
        Future.delayed(const Duration(seconds: 2), () {
          Navigator.pop(context);
        });
      } else {
        setState(() => _errorMessage = 'حدث خطأ أثناء إضافة الطلب');
      }
    } catch (e) {
      setState(() => _errorMessage = 'خطأ في الاتصال بالخادم');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_isSuccess) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: Color(0xFFE8F5E9),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle,
                  size: 48,
                  color: Color(0xFF2E7D32),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'تمت إضافة الطلب بنجاح',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'جاري العودة للرئيسية...',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('إضافة طلب جديد'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              DropdownButtonFormField<Product>(
                decoration: const InputDecoration(
                  labelText: 'اختر المنتج *',
                  border: OutlineInputBorder(),
                ),
                value: _selectedProduct,
                items: _products.map((product) {
                  return DropdownMenuItem<Product>(
                    value: product,
                    child: Text('${product.title} - ${product.prixDeBase} د.م'),
                  );
                }).toList(),
                onChanged: _selectProduct,
                validator: (value) => value == null ? 'اختر منتجاً' : null,
              ),
              const SizedBox(height: 12),
              if (_selectedProduct != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('السعر الأساسي:', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text('${_prixDeBase.toStringAsFixed(0)} د.م'),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _prixVenteController,
                keyboardType: TextInputType.number,
                onChanged: (value) => _calculateMarge(),
                decoration: const InputDecoration(
                  labelText: 'سعر البيع *',
                  prefixIcon: Icon(Icons.attach_money),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'أدخل سعر البيع';
                  if (double.tryParse(value) == null) return 'أدخل رقماً صحيحاً';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              if (_marge > 0)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('هامش الربح:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                      Text('+${_marge.toStringAsFixed(0)} د.م', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                    ],
                  ),
                )
              else if (_marge < 0)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('خسارة:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                      Text('${_marge.toStringAsFixed(0)} د.م', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _destinataireController,
                label: 'اسم المستلم',
                icon: Icons.person,
                required: true,
              ),
              const SizedBox(height: 12),
              _buildTextField(
                controller: _telephoneController,
                label: 'رقم الهاتف',
                icon: Icons.phone,
                keyboardType: TextInputType.phone,
                required: true,
              ),
              const SizedBox(height: 12),
              _buildTextField(
                controller: _villeController,
                label: 'المدينة',
                icon: Icons.location_on,
                required: true,
              ),
              const SizedBox(height: 12),
              _buildTextField(
                controller: _adresseController,
                label: 'العنوان الكامل',
                icon: Icons.map,
                maxLines: 3,
                required: true,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _qteController,
                      label: 'الكمية',
                      icon: Icons.tag,
                      keyboardType: TextInputType.number,
                      required: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildTextField(
                controller: _commentaireController,
                label: 'ملاحظة',
                icon: Icons.message,
                maxLines: 2,
              ),
              const SizedBox(height: 24),
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E1E1E),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : const Text('حفظ الطلب'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    bool required = false,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: required ? '$label *' : label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
      ),
      validator: required ? (value) {
        if (value == null || value.isEmpty) {
          return 'هذا الحقل مطلوب';
        }
        return null;
      } : null,
    );
  }
}