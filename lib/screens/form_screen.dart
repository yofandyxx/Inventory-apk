import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../database/db_helper.dart';
import '../models/product.dart';
import '../widgets/rupiah_formatter.dart';

class FormScreen extends StatefulWidget {
  final Product? product;

  const FormScreen({super.key, this.product});

  @override
  State<FormScreen> createState() => _FormScreenState();
}

class _FormScreenState extends State<FormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  final _picker = ImagePicker();

  String _category = 'Makanan';
  String? _imagePath;
  bool _isSaving = false;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    if (product != null) {
      _nameController.text = product.name;
      _priceController.text = product.price.toString();
      _stockController.text = product.stock.toString();
      _category = product.category;
      _imagePath = product.imagePath;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final image = await _picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;
    setState(() => _imagePath = image.path);
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final product = Product(
      id: widget.product?.id,
      name: _nameController.text.trim(),
      price: int.parse(_priceController.text),
      stock: int.parse(_stockController.text),
      category: _category,
      imagePath: _imagePath,
    );

    if (_isEditing) {
      await DBHelper.instance.update(product);
    } else {
      await DBHelper.instance.insert(product);
    }

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  String? _requiredText(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Wajib diisi';
    }
    return null;
  }

  String? _positiveNumber(String? value) {
    final requiredError = _requiredText(value);
    if (requiredError != null) return requiredError;

    final number = int.tryParse(value!);
    if (number == null || number < 0) {
      return 'Masukkan angka valid';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final imagePath = _imagePath;

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Produk' : 'Tambah Produk')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 160,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                ),
                clipBehavior: Clip.antiAlias,
                child: imagePath != null && File(imagePath).existsSync()
                    ? Image.file(File(imagePath), fit: BoxFit.cover)
                    : const Center(child: Icon(Icons.add_a_photo, size: 40)),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Nama produk',
              ),
              textInputAction: TextInputAction.next,
              validator: _requiredText,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _priceController,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                labelText: 'Harga',
                helperText: _priceController.text.isEmpty
                    ? null
                    : RupiahFormatter.format(
                        int.tryParse(_priceController.text) ?? 0,
                      ),
              ),
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              validator: _positiveNumber,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _stockController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Stok',
              ),
              keyboardType: TextInputType.number,
              validator: _positiveNumber,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Kategori',
              ),
              items: const [
                DropdownMenuItem(value: 'Makanan', child: Text('Makanan')),
                DropdownMenuItem(value: 'Minuman', child: Text('Minuman')),
                DropdownMenuItem(value: 'Lainnya', child: Text('Lainnya')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _category = value);
              },
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _isSaving ? null : _saveProduct,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(_isEditing ? 'Simpan Perubahan' : 'Simpan Produk'),
            ),
          ],
        ),
      ),
    );
  }
}
