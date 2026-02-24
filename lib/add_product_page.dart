import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ✅ ADD THESE
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:typed_data';

class AddProductPage extends StatefulWidget {
  final DocumentSnapshot? doc; // null = add, not null = edit
  const AddProductPage({super.key, this.doc});

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _category = TextEditingController();
  final _imageUrl = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController(text: "0");
  final _stock = TextEditingController(text: "0");

  bool _isActive = true;
  bool _saving = false;

  bool get _isEdit => widget.doc != null;

  @override
  void initState() {
    super.initState();

    // Prefill when editing
    final data = widget.doc?.data() as Map<String, dynamic>?;
    if (data != null) {
      _name.text = (data['name'] ?? '').toString();
      _category.text = (data['category'] ?? '').toString();
      _price.text = (data['price'] ?? '0').toString();
      _stock.text = (data['stock'] ?? '0').toString();
      _imageUrl.text = (data['imageUrl'] ?? '').toString();
      _description.text = (data['description'] ?? '').toString();
      _isActive = (data['isActive'] as bool?) ?? true;
    }

    // refresh preview when url changes
    _imageUrl.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _imageUrl.dispose();
    _description.dispose();
    _price.dispose();
    _stock.dispose();
    super.dispose();
  }

  String normalizeCategory(String s) {
    final t = s.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (t.isEmpty) return '';
    return t[0].toUpperCase() + t.substring(1).toLowerCase();
  }

  Future<void> _pickAndUploadImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true, // important for web
    );
    if (result == null) return;

    final file = result.files.single;
    final Uint8List? bytes = file.bytes;
    if (bytes == null) return;

    final ext = (file.extension ?? 'jpg').toLowerCase();
    final path = 'product_images/${DateTime.now().millisecondsSinceEpoch}.$ext';

    final ref = FirebaseStorage.instance.ref().child(path);
    final contentType =
        (ext == 'jpg' || ext == 'jpeg') ? 'image/jpeg' : 'image/$ext';
    final meta = SettableMetadata(contentType: contentType);

    await ref.putData(bytes, meta);
    final url = await ref.getDownloadURL();

    if (!mounted) return;
    setState(() {
      _imageUrl.text = url; // writes into your Image URL field
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final priceValue = num.parse(_price.text.trim());
      final stockValue = int.parse(_stock.text.trim());

      final payload = <String, dynamic>{
        'name': _name.text.trim(),
        'price': priceValue,
        'stock': stockValue,
        'category': normalizeCategory(_category.text),
        'imageUrl': _imageUrl.text.trim(),
        'description': _description.text.trim(),
        'isActive': _isActive,
      };

      if (!_isEdit) {
        payload['createdAt'] = FieldValue.serverTimestamp();
        await FirebaseFirestore.instance.collection('products').add(payload);
      } else {
        await widget.doc!.reference.update(payload);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = _imageUrl.text.trim();

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Product' : 'Add Product')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // ✅ Image preview
              Container(
                height: 160,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.black12),
                ),
                child: url.isEmpty
                    ? const Icon(Icons.image_outlined, size: 48)
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          url,
                          width: double.infinity,
                          height: 160,
                          fit: BoxFit.contain, // ✅ no crop
                          errorBuilder: (_, __, ___) => const Center(
                            child: Icon(Icons.broken_image_outlined, size: 48),
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 12),

              // ✅ ADD THIS BUTTON HERE
              ElevatedButton.icon(
                onPressed: _pickAndUploadImage,
                icon: const Icon(Icons.upload),
                label: const Text('Upload image'),
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter name' : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter category' : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _price,
                decoration: const InputDecoration(labelText: 'Price (number)'),
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Enter price';
                  final n = num.tryParse(v.trim());
                  if (n == null) return 'Price must be a number';
                  if (n < 0) return 'Price must be >= 0';
                  return null;
                },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _stock,
                decoration: const InputDecoration(labelText: 'Stock (integer)'),
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Enter stock';
                  final n = int.tryParse(v.trim());
                  if (n == null) return 'Stock must be an integer';
                  if (n < 0) return 'Stock must be >= 0';
                  return null;
                },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _imageUrl,
                decoration: const InputDecoration(labelText: 'Image URL'),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _description,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 3,
              ),
              const SizedBox(height: 12),

              SwitchListTile(
                value: _isActive,
                onChanged: (v) => setState(() => _isActive = v),
                title: const Text('isActive'),
              ),
              const SizedBox(height: 12),

              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: Text(
                  _saving
                      ? 'Saving...'
                      : (_isEdit ? 'Update Product' : 'Save Product'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
