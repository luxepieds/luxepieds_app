import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/user.dart';

class AddAffiliateScreen extends StatefulWidget {
  const AddAffiliateScreen({super.key});

  @override
  State<AddAffiliateScreen> createState() => _AddAffiliateScreenState();
}

class _AddAffiliateScreenState extends State<AddAffiliateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _apiService = ApiService();

  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  String _commissionType = 'profit';
  final _fixedAmountController = TextEditingController();

  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _fixedAmountController.dispose();
    super.dispose();
  }

  Future<void> _saveAffiliate() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final affiliate = User(
        clientName: _nameController.text.trim(),
        code: _codeController.text.trim(),
        commissionType: _commissionType,
        fixedAmount: double.tryParse(_fixedAmountController.text) ?? 0,
      );

      final success = await _apiService.addAffiliate(affiliate);

      if (success && mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ تم إضافة المسوق بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        throw Exception('فشل الإضافة');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ خطأ: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إضافة مسوق جديد'),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'اسم المسوق',
                    border: OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.person),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'يرجى إدخال اسم المسوق';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _codeController,
                  decoration: InputDecoration(
                    labelText: 'الكود السري',
                    border: OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.lock),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'يرجى إدخال الكود السري';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _commissionType,
                  decoration: InputDecoration(
                    labelText: 'نظام الأرباح',
                    border: OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.money),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'profit', child: Text('نظام الربح (الفرق كاملاً)')),
                    DropdownMenuItem(value: 'fixed', child: Text('نظام ثابت (مبلغ لكل طلب)')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _commissionType = value!;
                    });
                  },
                ),
                const SizedBox(height: 16),
                if (_commissionType == 'fixed')
                  TextFormField(
                    controller: _fixedAmountController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'المبلغ الثابت لكل طلب ناجح (درهم)',
                      border: OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.money),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'يرجى إدخال المبلغ الثابت';
                      }
                      if (double.tryParse(value) == null) {
                        return 'يرجى إدخال رقم صحيح';
                      }
                      return null;
                    },
                  ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _saveAffiliate,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E1E1E),
                      foregroundColor: Colors.white,
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('إضافة المسوق'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}