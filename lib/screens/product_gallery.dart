import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:convert';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../models/user.dart';
import '../models/product.dart';

class ProductGallery extends StatefulWidget {
  const ProductGallery({super.key});

  @override
  State<ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends State<ProductGallery> {
  final _apiService = ApiService();
  final _storageService = StorageService();
  final _picker = ImagePicker();

  User? _user;
  List<Product> _products = [];
  bool _isLoading = true;

  // متغيرات لإضافة منتج جديد
  bool _showAddForm = false;
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _prixDeBaseController = TextEditingController();
  String? _selectedImageBase64;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _prixDeBaseController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final user = await _storageService.getUser();
    if (user == null) {
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }
    _user = user;
    _products = await _apiService.getProducts();
    setState(() => _isLoading = false);
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _selectedImageBase64 = base64Encode(bytes);
      });
    }
  }

  Future<void> _addProduct() async {
    if (_titleController.text.isEmpty ||
        _descController.text.isEmpty ||
        _prixDeBaseController.text.isEmpty ||
        _selectedImageBase64 == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ يرجى ملء جميع الحقول واختيار صورة')),
      );
      return;
    }

    // تحويل السعر إلى رقم
    double prix = double.tryParse(_prixDeBaseController.text) ?? 0;

    print('💰 السعر المدخل: ${_prixDeBaseController.text}');
    print('💰 السعر كرقم: $prix');

    final product = Product(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: _titleController.text,
      description: _descController.text,
      imageUrl: 'data:image/jpeg;base64,$_selectedImageBase64',
      prixDeBase: prix,
      createdAt: '',  // نرسل فارغاً
    );

    print('📦 المنتج قبل الإرسال: ${product.toJson()}');

    final success = await _apiService.addProduct(product);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ تمت إضافة المنتج')),
      );
      _titleController.clear();
      _descController.clear();
      _prixDeBaseController.clear();
      setState(() {
        _showAddForm = false;
        _selectedImageBase64 = null;
      });
      _loadData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ فشلت الإضافة')),
      );
    }
  }

  Future<void> _deleteProduct(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: const Text('هل أنت متأكد من حذف هذا المنتج؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
        ],
      ),
    );
    if (confirm == true) {
      final success = await _apiService.deleteProduct(id);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ تم الحذف')),
        );
        _loadData();
      }
    }
  }

  bool get isAdmin => _user?.clientName == 'Luxepieds';

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('معرض المنتجات'),
          actions: [
            IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
          children: [
            if (_showAddForm && isAdmin) ...[
              Padding(
                padding: const EdgeInsets.all(16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: _pickImage,
                          child: Container(
                            height: 100,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: _selectedImageBase64 == null
                                ? const Center(child: Text('اضغط لاختيار صورة'))
                                : Image.memory(
                              base64Decode(_selectedImageBase64!),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _titleController,
                          decoration: const InputDecoration(
                            labelText: 'اسم المنتج',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _descController,
                          decoration: const InputDecoration(
                            labelText: 'الوصف',
                            border: OutlineInputBorder(),
                          ),
                          maxLines: 3,
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _prixDeBaseController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'السعر الأساسي (درهم)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _addProduct,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 45),
                          ),
                          child: const Text('حفظ المنتج'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            Expanded(
              child: _products.isEmpty
                  ? const Center(child: Text('لا توجد منتجات بعد'))
                  : GridView.builder(
                padding: const EdgeInsets.all(10),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.7,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: _products.length,
                itemBuilder: (context, index) {
                  final p = _products[index];
                  return Stack(
                    children: [
                      Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: p.imageUrl.startsWith('data:image')
                                  ? Image.memory(
                                base64Decode(p.imageUrl.split(',').last),
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    color: Colors.grey.shade300,
                                    child: const Center(child: Text('خطأ في الصورة')),
                                  );
                                },
                              )
                                  : Image.network(
                                p.imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    color: Colors.grey.shade300,
                                    child: const Center(child: Text('لا توجد صورة')),
                                  );
                                },
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.title,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    p.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${p.prixDeBase.toStringAsFixed(0)} درهم',
                                    style: const TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isAdmin)
                        Positioned(
                          top: 4,
                          left: 4,
                          child: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deleteProduct(p.id),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
        floatingActionButton: isAdmin && !_showAddForm
            ? FloatingActionButton(
          onPressed: () => setState(() => _showAddForm = true),
          child: const Icon(Icons.add),
        )
            : null,
      ),
    );
  }
}