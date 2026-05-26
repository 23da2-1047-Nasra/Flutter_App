import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import '../models/product.dart';
import '../services/product_service.dart';
import '../services/storage_service.dart';
import '../utils/constants.dart';

class AdminProductScreen extends StatefulWidget {
  final Product? product;

  const AdminProductScreen({super.key, this.product});

  @override
  State<AdminProductScreen> createState() => _AdminProductScreenState();
}

class _AdminProductScreenState extends State<AdminProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  final _categoryController = TextEditingController();
  final _tagsController = TextEditingController();
  final _brandIdController = TextEditingController();
  final _brandNameController = TextEditingController();
  final List<TextEditingController> _subImageUrlControllers = [];

  String _selectedCategory = 'Women';
  String _imageUrl = '';
  bool _isLoading = false;
  bool _isUploading = false;

  final List<String> _categories = [
    'Women',
    'Men',
    'Accessories',
    'Footwear',
    'Bags',
    'Electronics',
    'Home & Garden',
    'Beauty',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _ensureSubImageControllers();
    if (widget.product != null) {
      _populateFields(widget.product!);
    } else {
      _imageUrl = Constants.defaultProductImage;
    }
  }

  void _ensureSubImageControllers({int min = 4}) {
    while (_subImageUrlControllers.length < min) {
      _subImageUrlControllers.add(TextEditingController());
    }
  }

  void _populateFields(Product product) {
    _nameController.text = product.name;
    _descriptionController.text = product.description;
    _priceController.text = product.price.toString();
    _stockController.text = product.stock.toString();
    _selectedCategory = product.category;
    _tagsController.text = product.tags.join(', ');
    _imageUrl = product.imageUrl;
    _brandIdController.text = product.brandId;
    _brandNameController.text = product.brandName;

    _ensureSubImageControllers(min: 4);
    for (var i = 0; i < 4; i++) {
      _subImageUrlControllers[i].text =
          i < product.subImageUrls.length ? product.subImageUrls[i] : '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _categoryController.dispose();
    _tagsController.dispose();
    _brandIdController.dispose();
    _brandNameController.dispose();
    for (final c in _subImageUrlControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.product == null ? 'Add Product' : 'Edit Product'),
        actions: [
          if (widget.product != null)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: _deleteProduct,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        height: 200,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: _isUploading
                            ? const Center(child: CircularProgressIndicator())
                            : _imageUrl.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: _imageUrl,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) => const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                    errorWidget: (context, url, error) => const Center(
                                      child: Icon(Icons.image_not_supported),
                                    ),
                                  )
                                : const Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.add_photo_alternate, size: 50),
                                        Text('Tap to add image'),
                                      ],
                                    ),
                                  ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Product Name',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter product name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter description';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _priceController,
                            decoration: const InputDecoration(
                              labelText: 'Price',
                              border: OutlineInputBorder(),
                              prefixText: '\$',
                            ),
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter price';
                              }
                              if (double.tryParse(value) == null) {
                                return 'Please enter valid price';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextFormField(
                            controller: _stockController,
                            decoration: const InputDecoration(
                              labelText: 'Stock',
                              border: OutlineInputBorder(),
                            ),
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter stock';
                              }
                              if (int.tryParse(value) == null) {
                                return 'Please enter valid stock';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        border: OutlineInputBorder(),
                      ),
                      items: _categories.map((category) {
                        return DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedCategory = value!;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _brandIdController,
                      decoration: const InputDecoration(
                        labelText: 'Brand ID (Firestore brands document id)',
                        border: OutlineInputBorder(),
                        hintText: 'Optional — links product to Store brand cards',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _brandNameController,
                      decoration: const InputDecoration(
                        labelText: 'Brand name (display)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Sub-images (up to 4)',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 10),
                    ...List.generate(4, (i) {
                      final controller = _subImageUrlControllers[i];
                      final url = controller.text.trim();
                      return Padding(
                        padding: EdgeInsets.only(bottom: i == 3 ? 0 : 12),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 56,
                              height: 56,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: url.isEmpty
                                    ? Container(
                                        color: Colors.grey.shade200,
                                        child: Icon(
                                          Icons.image_outlined,
                                          color: Colors.grey.shade500,
                                        ),
                                      )
                                    : CachedNetworkImage(
                                        imageUrl: url,
                                        fit: BoxFit.cover,
                                        placeholder: (_, __) => Container(
                                          color: Colors.grey.shade200,
                                        ),
                                        errorWidget: (_, __, ___) => Container(
                                          color: Colors.grey.shade200,
                                          child: Icon(
                                            Icons.broken_image_outlined,
                                            color: Colors.grey.shade500,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: controller,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  labelText: 'Sub-image URL ${i + 1}',
                                  border: const OutlineInputBorder(),
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Clear',
                              onPressed: controller.text.trim().isEmpty
                                  ? null
                                  : () {
                                      setState(() {
                                        controller.clear();
                                      });
                                    },
                              icon: const Icon(Icons.clear_rounded),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _tagsController,
                      decoration: const InputDecoration(
                        labelText: 'Tags (comma separated)',
                        border: OutlineInputBorder(),
                        hintText: 'tag1, tag2, tag3',
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _saveProduct,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: Text(widget.product == null ? 'Add Product' : 'Update Product'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Future<void> _pickImage() async {
    final storageService = StorageService();
    final XFile? image = await storageService.pickImageFromGallery();
    
    if (image != null) {
      setState(() {
        _isUploading = true;
      });

      try {
        final productId = widget.product?.id ?? DateTime.now().millisecondsSinceEpoch.toString();
        final imageUrl = await storageService.uploadProductImage(image, productId);
        
        if (imageUrl != null) {
          setState(() {
            _imageUrl = imageUrl;
          });
        }
      } finally {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final productService = ProductService();
      final tags = _tagsController.text
          .split(',')
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty)
          .toList();

      final existing = widget.product;
      final subImages = _subImageUrlControllers
          .map((c) => c.text.trim())
          .where((u) => u.isNotEmpty)
          .toList(growable: false);
      final product = Product(
        id: existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        price: double.parse(_priceController.text),
        stock: int.parse(_stockController.text),
        category: _selectedCategory,
        tags: tags,
        imageUrl: _imageUrl,
        subImageUrls: subImages,
        createdAt: existing?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
        brandId: _brandIdController.text.trim(),
        brandName: _brandNameController.text.trim(),
        compareAtPrice: existing?.compareAtPrice,
        priceMax: existing?.priceMax,
        discountPercent: existing?.discountPercent ?? 0,
        recommended: existing?.recommended ?? false,
        brandVerified: existing?.brandVerified ?? false,
      );

      bool success;
      if (widget.product == null) {
        success = await productService.addProduct(product);
      } else {
        success = await productService.updateProduct(product);
      }

      if (success && mounted) {
        Navigator.of(context).pop(true);
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteProduct() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Product'),
        content: const Text('Are you sure you want to delete this product?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() {
        _isLoading = true;
      });

      try {
        final productService = ProductService();
        final success = await productService.deleteProduct(widget.product!.id);
        
        if (success && mounted) {
          Navigator.of(context).pop(true);
        }
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
