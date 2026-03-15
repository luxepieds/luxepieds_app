import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../models/user.dart';
import 'add_affiliate_screen.dart';
import 'affiliate_stats_screen.dart'; // ✅ إضافة هذا السطر

class ManageAffiliatesScreen extends StatefulWidget {
  const ManageAffiliatesScreen({super.key});

  @override
  State<ManageAffiliatesScreen> createState() => _ManageAffiliatesScreenState();
}

class _ManageAffiliatesScreenState extends State<ManageAffiliatesScreen> {
  final _apiService = ApiService();
  final _storageService = StorageService();

  List<User> _affiliates = [];
  bool _isLoading = true;
  bool _isSaving = false;
  User? _currentUser;
  String? _selectedAffiliateId;

  String _selectedCommissionType = 'profit';
  final _fixedAmountController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _fixedAmountController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    final currentUser = await _storageService.getUser();
    if (currentUser == null || !currentUser.isAdmin) {
      Navigator.pop(context);
      return;
    }

    _currentUser = currentUser;

    final users = await _apiService.getUsers();
    setState(() {
      _affiliates = users.where((u) => u.clientName != 'Luxepieds').toList();
      _isLoading = false;
    });
  }

  void _openEditPanel(User affiliate) {
    setState(() {
      _selectedAffiliateId = affiliate.clientName;
      _selectedCommissionType = affiliate.commissionType;
      _fixedAmountController.text = affiliate.fixedAmount.toString();
    });
  }

  void _closeEditPanel() {
    setState(() {
      _selectedAffiliateId = null;
      _fixedAmountController.clear();
    });
  }

  Future<void> _saveChanges(User affiliate) async {
    setState(() => _isSaving = true);

    try {
      affiliate.commissionType = _selectedCommissionType;
      if (_selectedCommissionType == 'fixed') {
        affiliate.fixedAmount = double.tryParse(_fixedAmountController.text) ?? 0;
      } else {
        affiliate.fixedAmount = 0;
      }

      final success = await _apiService.updateAffiliate(affiliate);

      if (success) {
        setState(() {
          _selectedAffiliateId = null;
          _isSaving = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ تم تحديث نظام أرباح ${affiliate.clientName} بنجاح'),
            backgroundColor: Colors.green,
          ),
        );

        _loadData();
      } else {
        throw Exception('فشل الحفظ');
      }
    } catch (e) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ فشل في حفظ التغييرات: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _getCommissionText(User affiliate) {
    if (affiliate.commissionType == 'fixed') {
      return '💰 ثابت: ${affiliate.fixedAmount} درهم/طلب';
    } else {
      return '📈 ربح: الفرق كاملاً';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إدارة أنظمة أرباح المسوقين'),
          backgroundColor: Colors.white,
          elevation: 0,
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _affiliates.isEmpty
            ? Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.people_outline, size: 80, color: Colors.grey.shade300),
              const SizedBox(height: 16),
              Text(
                'لا يوجد مسوقين بعد',
                style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const AddAffiliateScreen()),
                  );
                  if (result == true) {
                    _loadData();
                  }
                },
                child: const Text('إضافة أول مسوق'),
              ),
            ],
          ),
        )
            : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _affiliates.length,
          itemBuilder: (context, index) {
            final affiliate = _affiliates[index];
            final isEditing = _selectedAffiliateId == affiliate.clientName;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: isEditing ? 4 : 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: isEditing
                    ? BorderSide(color: Colors.blue.shade400, width: 2)
                    : BorderSide.none,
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
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(Icons.person, color: Colors.blue.shade700),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                affiliate.clientName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '🔑 الكود: ${affiliate.code}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isEditing) ...[
                          // ✅ زر الإحصائيات (جديد)
                          IconButton(
                            icon: Icon(Icons.bar_chart, color: Colors.green.shade700),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => AffiliateStatsScreen(affiliate: affiliate),
                                ),
                              );
                            },
                          ),
                          // ✅ زر التعديل
                          IconButton(
                            icon: Icon(Icons.edit, color: Colors.blue.shade700),
                            onPressed: () => _openEditPanel(affiliate),
                          ),
                        ],
                      ],
                    ),

                    const SizedBox(height: 12),
                    Divider(color: Colors.grey.shade200),
                    const SizedBox(height: 12),

                    if (!isEditing)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              affiliate.commissionType == 'fixed'
                                  ? Icons.money
                                  : Icons.trending_up,
                              size: 16,
                              color: affiliate.commissionType == 'fixed'
                                  ? Colors.green
                                  : Colors.orange,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _getCommissionText(affiliate),
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: affiliate.commissionType == 'fixed'
                                      ? Colors.green.shade700
                                      : Colors.orange.shade700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    if (isEditing) ...[
                      const Text(
                        'تعديل نظام الأرباح:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),

                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          children: [
                            InkWell(
                              onTap: () {
                                setState(() {
                                  _selectedCommissionType = 'profit';
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(8),
                                  ),
                                  color: _selectedCommissionType == 'profit'
                                      ? Colors.orange.shade50
                                      : null,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.check_circle,
                                      size: 20,
                                      color: _selectedCommissionType == 'profit'
                                          ? Colors.orange
                                          : Colors.grey.shade400,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'نظام الربح',
                                            style: TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                          Text(
                                            'يأخذ الفرق كاملاً بين سعر البيع وسعر المنتج',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            Divider(height: 1, color: Colors.grey.shade300),

                            InkWell(
                              onTap: () {
                                setState(() {
                                  _selectedCommissionType = 'fixed';
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  borderRadius: const BorderRadius.vertical(
                                    bottom: Radius.circular(8),
                                  ),
                                  color: _selectedCommissionType == 'fixed'
                                      ? Colors.green.shade50
                                      : null,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.check_circle,
                                      size: 20,
                                      color: _selectedCommissionType == 'fixed'
                                          ? Colors.green
                                          : Colors.grey.shade400,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'نظام ثابت',
                                            style: TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                          Text(
                                            'يأخذ مبلغاً محدداً عن كل طلب ناجح',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      if (_selectedCommissionType == 'fixed')
                        TextField(
                          controller: _fixedAmountController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'المبلغ الثابت (درهم)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            prefixIcon: const Icon(Icons.money, size: 20),
                          ),
                        ),

                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _isSaving ? null : () => _saveChanges(affiliate),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 45),
                              ),
                              child: _isSaving
                                  ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                                  : const Text('حفظ التغييرات'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _isSaving ? null : _closeEditPanel,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 45),
                              ),
                              child: const Text('إلغاء'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () async {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const AddAffiliateScreen()),
            );
            if (result == true) {
              _loadData();
            }
          },
          child: const Icon(Icons.person_add),
        ),
      ),
    );
  }
}