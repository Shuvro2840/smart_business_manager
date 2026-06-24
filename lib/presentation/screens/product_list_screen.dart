import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../repository/business_repository.dart';
import '../../domain/models/models.dart';
import '../app_theme.dart';
import 'dart:io';

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final _repo = BusinessRepository();
  List<Product> _products = [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = _searchQuery.isEmpty ? await _repo.getProducts() : await _repo.searchProducts(_searchQuery);
    setState(() => _products = list);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('প্রোডাক্ট লিস্ট'),
        actions: [
          IconButton(icon: const Icon(Icons.filter_list), onPressed: () {}),
          IconButton(icon: const Icon(Icons.grid_view), onPressed: () {}),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'পণ্যের নাম খুঁজুন',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) {
                _searchQuery = v;
                _load();
              },
            ),
          ),
          Expanded(
            child: _products.isEmpty
                ? const Center(child: Text('কোনো পণ্য নেই', style: TextStyle(color: AppTheme.textSecondary)))
                : ListView.builder(
                    itemCount: _products.length,
                    itemBuilder: (_, i) => _productTile(_products[i]),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddProductScreen()))
            .then((_) => _load()),
        backgroundColor: AppTheme.primary,
        label: const Text('প্রোডাক্ট যুক্ত করুন'),
        icon: const Icon(Icons.add),
      ),
    );
  }

  Widget _productTile(Product p) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundImage: p.imagePath != null ? FileImage(File(p.imagePath!)) : null,
          child: p.imagePath == null ? const Icon(Icons.inventory_2) : null,
          backgroundColor: AppTheme.bgGrey,
        ),
        title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('ক্রয়: ${formatTaka(p.costPrice)} | বিক্রয়: ${formatTaka(p.sellPrice)}'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('${p.stockQty}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Text('স্টক', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          ],
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => AddProductScreen(product: p)),
        ).then((_) => _load()),
      ),
    );
  }
}

// ─── Add / Edit Product ─────────────────────────────────────
class AddProductScreen extends StatefulWidget {
  final Product? product;
  const AddProductScreen({super.key, this.product});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repo = BusinessRepository();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _catCtrl;
  late final TextEditingController _costCtrl;
  late final TextEditingController _sellCtrl;
  late final TextEditingController _stockCtrl;
  String? _imagePath;

  final List<String> _categories = ['সাধারণ', '-খাদ্যদ্রব্য-', 'ইলেকট্রনিক্স', 'পোশাক', 'গৃহস্থালি', 'অন্যান্য'];
  String _selectedCategory = 'সাধারণ';

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _catCtrl = TextEditingController(text: p?.category ?? '');
    _costCtrl = TextEditingController(text: p != null ? p.costPrice.toStringAsFixed(0) : '');
    _sellCtrl = TextEditingController(text: p != null ? p.sellPrice.toStringAsFixed(0) : '');
    _stockCtrl = TextEditingController(text: p != null ? p.stockQty.toString() : '0');
    _selectedCategory = _categories.contains(p?.category) ? p!.category : 'সাধারণ';
    _imagePath = p?.imagePath;
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _catCtrl.dispose(); _costCtrl.dispose();
    _sellCtrl.dispose(); _stockCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final img = await picker.pickImage(source: ImageSource.gallery);
    if (img != null) setState(() => _imagePath = img.path);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final product = Product(
      id: widget.product?.id,
      name: _nameCtrl.text.trim(),
      category: _selectedCategory,
      costPrice: double.parse(_costCtrl.text),
      sellPrice: double.parse(_sellCtrl.text),
      stockQty: int.tryParse(_stockCtrl.text) ?? 0,
      imagePath: _imagePath,
    );
    if (_isEdit) {
      await _repo.updateProduct(product);
    } else {
      await _repo.addProduct(product);
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('মুছে ফেলবেন?'),
        content: Text('${widget.product!.name} মুছে ফেলা হবে'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('না')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('হ্যাঁ', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok == true) {
      await _repo.deleteProduct(widget.product!.id!);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'প্রোডাক্ট সম্পাদনা' : 'প্রোডাক্ট যুক্ত করুন'),
        actions: [
          if (_isEdit) IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: _delete),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Image picker
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 120,
                decoration: BoxDecoration(
                  color: AppTheme.bgGrey,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: _imagePath != null
                    ? ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(File(_imagePath!), fit: BoxFit.cover))
                    : const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.camera_alt_outlined, size: 40, color: Colors.grey),
                        Text('ছবি যুক্ত করুন', style: TextStyle(color: Colors.grey)),
                      ]),
              ),
            ),
            const SizedBox(height: 16),
            const Text('পণ্যের বিবরণ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 8),
            // Category dropdown
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: const InputDecoration(labelText: 'ক্যাটাগরি'),
              items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setState(() => _selectedCategory = v!),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'পণ্যের নাম'),
              validator: (v) => v!.isEmpty ? 'নাম প্রয়োজন' : null,
            ),
            const SizedBox(height: 12),
            const Text('পণ্যের বিক্রয়', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: TextFormField(
                controller: _costCtrl,
                decoration: const InputDecoration(labelText: 'ক্রয় মূল্য (৳)'),
                keyboardType: TextInputType.number,
                validator: (v) => v!.isEmpty ? 'মূল্য দিন' : null,
              )),
              const SizedBox(width: 12),
              Expanded(child: TextFormField(
                controller: _sellCtrl,
                decoration: const InputDecoration(labelText: 'বিক্রয় মূল্য (৳)'),
                keyboardType: TextInputType.number,
                validator: (v) => v!.isEmpty ? 'মূল্য দিন' : null,
              )),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextFormField(
                controller: _stockCtrl,
                decoration: const InputDecoration(labelText: 'স্টক পরিমাণ'),
                keyboardType: TextInputType.number,
              )),
              const SizedBox(width: 12),
              // spacer
              const Expanded(child: SizedBox()),
            ]),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: _save, child: Text(_isEdit ? 'আপডেট করুন' : 'প্রোডাক্ট যুক্ত করুন')),
          ],
        ),
      ),
    );
  }
}
