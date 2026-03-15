import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../models/user.dart';
import '../services/settings_service.dart';

class DynamicHeader extends StatefulWidget {
  final User? user;
  final VoidCallback? onUpdate;

  const DynamicHeader({super.key, this.user, this.onUpdate});

  @override
  State<DynamicHeader> createState() => _DynamicHeaderState();
}

class _DynamicHeaderState extends State<DynamicHeader> {
  String _logoUrl = '';
  String _message = '';
  bool _isLoading = true;
  bool _isEditingMessage = false;

  final TextEditingController _messageController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void didUpdateWidget(DynamicHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onUpdate != null) {
      _loadSettings();
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    try {
      final logo = await SettingsService.getLogo();
      final message = await SettingsService.getMessage();

      // ✅ التحقق من أن الـ Widget لا يزال موجوداً قبل تحديث الحالة
      if (mounted) {
        setState(() {
          _logoUrl = logo;
          _message = message;
          _messageController.text = message;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('خطأ في تحميل الإعدادات: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ========== رفع الصورة وتحويلها إلى Base64 ==========
  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 70,
      );

      if (image != null) {
        if (mounted) {
          setState(() => _isLoading = true);
        }

        final bytes = await image.readAsBytes();
        final base64Image = base64Encode(bytes);
        final mimeType = _getMimeType(image.path);
        final dataUrl = 'data:$mimeType;base64,$base64Image';

        await SettingsService.saveLogo(dataUrl);

        if (mounted) {
          setState(() {
            _logoUrl = dataUrl;
            _isLoading = false;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ تم رفع الصورة بنجاح')),
          );
        }

        if (widget.onUpdate != null) {
          widget.onUpdate!();
        }
      }
    } catch (e) {
      print('خطأ في رفع الصورة: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('❌ فشل في رفع الصورة')),
        );
      }
    }
  }

  String _getMimeType(String path) {
    if (path.endsWith('.jpg') || path.endsWith('.jpeg')) {
      return 'image/jpeg';
    } else if (path.endsWith('.png')) {
      return 'image/png';
    } else if (path.endsWith('.gif')) {
      return 'image/gif';
    }
    return 'image/jpeg';
  }

  Future<void> _saveMessage() async {
    final newMessage = _messageController.text.trim();
    if (newMessage.isEmpty) return;

    if (mounted) {
      setState(() => _isLoading = true);
    }

    await SettingsService.saveMessage(newMessage);

    if (mounted) {
      setState(() {
        _message = newMessage;
        _isEditingMessage = false;
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ تم حفظ الرسالة بنجاح')),
      );
    }

    if (widget.onUpdate != null) {
      widget.onUpdate!();
    }
  }

  bool get _isAdmin => widget.user?.clientName == 'Luxepieds';

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        // ========== قسم الشعار ==========
        Stack(
          children: [
            // الشعار
            Container(
              width: double.infinity,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.5),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade100),
              ),
              child: _logoUrl.startsWith('data:image')
                  ? Image.memory(
                base64Decode(_logoUrl.split(',').last),
                fit: BoxFit.contain,
                cacheWidth: 200,
                cacheHeight: 100,
                errorBuilder: (context, error, stackTrace) =>
                const Center(child: Text('لوكس بيي')),
              )
                  : _logoUrl.isNotEmpty
                  ? Image.network(
                _logoUrl,
                fit: BoxFit.contain,
                cacheWidth: 200,
                cacheHeight: 100,
                errorBuilder: (context, error, stackTrace) =>
                const Center(child: Text('لوكس بيي')),
              )
                  : const Center(child: Text('لوكس بيي')),
            ),

            // زر التعديل (يظهر فقط للمدير)
            if (_isAdmin)
              Positioned(
                top: 8,
                right: 8,
                child: Material(
                  color: Colors.white,
                  elevation: 4,
                  shape: const CircleBorder(),
                  child: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit_logo') {
                        _pickImage();
                      } else if (value == 'edit_message') {
                        if (mounted) {
                          setState(() {
                            _isEditingMessage = true;
                          });
                        }
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit_logo',
                        child: Row(
                          children: [
                            Icon(Icons.image, size: 18),
                            SizedBox(width: 8),
                            Text('تغيير الشعار'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'edit_message',
                        child: Row(
                          children: [
                            Icon(Icons.message, size: 18),
                            SizedBox(width: 8),
                            Text('تعديل الرسالة'),
                          ],
                        ),
                      ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      child: Icon(Icons.edit, size: 16, color: Colors.grey.shade600),
                    ),
                  ),
                ),
              ),
          ],
        ),

        const SizedBox(height: 16),

        // ========== قسم الرسالة ==========
        if (_isEditingMessage && _isAdmin)
        // وضع التعديل (يظهر فقط للمدير)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Column(
              children: [
                TextField(
                  controller: _messageController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'اكتب رسالتك هنا...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(
                      onPressed: _saveMessage,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade700,
                      ),
                      child: const Text('حفظ'),
                    ),
                    const SizedBox(width: 12),
                    TextButton(
                      onPressed: () {
                        if (mounted) {
                          setState(() {
                            _isEditingMessage = false;
                            _messageController.text = _message;
                          });
                        }
                      },
                      child: const Text('إلغاء'),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
        // عرض الرسالة مع إمكانية التعديل للمدير
          GestureDetector(
            onTap: _isAdmin ? () {
              if (mounted) {
                setState(() {
                  _isEditingMessage = true;
                });
              }
            } : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
                border: _isAdmin ? Border.all(color: Colors.blue.shade200) : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      _message,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  if (_isAdmin) ...[
                    const SizedBox(width: 8),
                    Icon(Icons.edit, size: 16, color: Colors.blue.shade400),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}