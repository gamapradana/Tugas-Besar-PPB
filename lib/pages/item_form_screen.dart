import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/cyclefy_item.dart';
import '../models/item_form_data.dart';
import '../services/item_service.dart';
import 'app_theme.dart';
import 'components/item_card.dart';
import 'components/item_image.dart';
import 'shared/app_button.dart';
import 'shared/app_snackbar.dart';
import 'shared/app_text_field.dart';
import 'shared/responsive_container.dart';

class ItemFormScreen extends StatefulWidget {
  const ItemFormScreen({
    super.key,
    required this.onSave,
    this.initialType = ItemType.donation,
    this.existingItem,
    this.isDonation = false,
  });

  final ItemType initialType;
  final bool isDonation;
  final Future<void> Function(ItemFormData data) onSave;
  final CyclefyItem? existingItem;

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  static const _categories = [
    'Buku',
    'Elektronik',
    'Pakaian',
    'Aksesoris',
    'Rumah Tangga',
    'Lainnya',
  ];
  static const _conditions = ['Sangat baik', 'Baik', 'Cukup baik'];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _pickupController = TextEditingController();
  final _wantedController = TextEditingController();
  final _durationController = TextEditingController();
  final _termsController = TextEditingController();
  final _priceController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  late ItemType _type;
  String _category = _categories.first;
  String _condition = 'Baik';
  XFile? _selectedImage;
  Uint8List? _previewBytes;
  String? _existingImageUrl;
  bool _saving = false;

  bool get _isEditing => widget.existingItem != null;

  @override
  void initState() {
    super.initState();
    final item = widget.existingItem;
    _type = item?.type ??
        (widget.isDonation ? ItemType.donation : widget.initialType);
    if (item != null) {
      _nameController.text = item.name;
      _descriptionController.text = item.description;
      _pickupController.text = item.pickupLocation ?? '';
      _wantedController.text = item.wantedItem ?? '';
      _durationController.text = item.maxDurationDays?.toString() ?? '';
      _termsController.text = item.borrowTerms ?? '';
      _priceController.text = item.price?.toString() ?? '';
      if (_categories.contains(item.category)) _category = item.category;
      if (_conditions.contains(item.condition)) _condition = item.condition;
      _existingImageUrl = item.imageUrl;
      _previewBytes = item.previewBytes;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _pickupController.dispose();
    _wantedController.dispose();
    _durationController.dispose();
    _termsController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final image = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() {
        _selectedImage = image;
        _previewBytes = bytes;
      });
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Tidak dapat mengambil gambar. Periksa izin kamera/galeri.',
        type: AppSnackType.error,
      );
    }
  }

  void _showImageOptions() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(
                  LucideIcons.camera,
                  color: AppColors.green700,
                  size: AppSizes.iconSize,
                ),
                title: const Text('Ambil dari Kamera'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(
                  LucideIcons.image,
                  color: AppColors.green700,
                  size: AppSizes.iconSize,
                ),
                title: const Text('Pilih dari Galeri'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.onSave(
        ItemFormData(
          name: _nameController.text.trim(),
          category: _category,
          description: _descriptionController.text.trim(),
          condition: _condition,
          type: _type,
          pickupLocation: _pickupController.text.trim().isEmpty
              ? null
              : _pickupController.text.trim(),
          wantedItem: _type == ItemType.barter
              ? _wantedController.text.trim()
              : null,
          maxDurationDays: _type == ItemType.borrow
              ? int.tryParse(_durationController.text.trim())
              : null,
          borrowTerms: _type == ItemType.borrow
              ? _termsController.text.trim()
              : null,
          price: _type == ItemType.sale
              ? int.tryParse(_priceController.text.trim())
              : null,
          image: _selectedImage,
          previewBytes: _previewBytes,
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnackBar(
        context,
        e is ApiException ? e.message : 'Terjadi kesalahan saat menyimpan.',
        type: AppSnackType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final margin = AppSizes.sideMargin(MediaQuery.sizeOf(context).width);
    final title = _isEditing ? 'Edit Barang' : 'Publikasikan Barang';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ResponsiveContainer(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: EdgeInsets.symmetric(
              horizontal: margin,
              vertical: AppSpacing.lg,
            ),
            children: [
              _dropdownLabel(textTheme, 'Jenis Penawaran', isRequired: true),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: ItemType.values.map((t) {
                  final selected = _type == t;
                  return ChoiceChip(
                    avatar: Icon(
                      itemTypeIcon(t),
                      size: 16,
                      color: selected ? AppColors.green700 : AppColors.gray600,
                    ),
                    label: Text(t.label),
                    selected: selected,
                    showCheckmark: false,
                    side: BorderSide(
                      color: selected ? AppColors.green700 : AppColors.gray300,
                    ),
                    onSelected: (_) => setState(() => _type = t),
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Foto Barang', style: textTheme.labelMedium),
              const SizedBox(height: AppSpacing.sm),
              InkWell(
                onTap: _saving ? null : _showImageOptions,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: Container(
                  height: 176,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.green100,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: AppColors.gray300),
                  ),
                  child: _buildImagePreview(textTheme),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppTextField(
                label: 'Nama Barang',
                hint: 'Masukkan nama barang',
                isRequired: true,
                controller: _nameController,
                maxLength: 150,
                textInputAction: TextInputAction.next,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nama barang wajib diisi'
                    : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              _dropdownLabel(textTheme, 'Kategori', isRequired: true),
              DropdownButtonFormField<String>(
                initialValue: _category,
                items: _categories
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (value) => setState(() => _category = value!),
              ),
              const SizedBox(height: AppSpacing.lg),
              _dropdownLabel(textTheme, 'Kondisi Barang', isRequired: true),
              DropdownButtonFormField<String>(
                initialValue: _condition,
                items: _conditions
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (value) => setState(() => _condition = value!),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                label: 'Deskripsi',
                hint: 'Jelaskan kondisi dan informasi barang',
                isRequired: true,
                controller: _descriptionController,
                minLines: 3,
                maxLines: 5,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Deskripsi wajib diisi'
                    : null,
              ),
              if (_type == ItemType.barter) ...[
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: 'Barang yang Diinginkan',
                  hint: 'Contoh: Tas Ransel atau Buku Desain',
                  isRequired: true,
                  controller: _wantedController,
                  prefixIcon: LucideIcons.repeat,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Barang yang diinginkan wajib diisi'
                      : null,
                ),
              ],
              if (_type == ItemType.borrow) ...[
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: 'Durasi Maksimal Peminjaman',
                  hint: 'Contoh: 3',
                  isRequired: true,
                  controller: _durationController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  prefixIcon: LucideIcons.calendarClock,
                  suffixText: 'hari',
                  validator: (value) {
                    final n = int.tryParse((value ?? '').trim());
                    if (n == null || n <= 0) {
                      return 'Durasi minimal 1 hari';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: 'Syarat & Ketentuan Peminjaman',
                  hint: 'Contoh: Dikembalikan bersih & aksesori lengkap',
                  isRequired: true,
                  controller: _termsController,
                  minLines: 2,
                  maxLines: 3,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Ketentuan peminjaman wajib diisi'
                      : null,
                ),
              ],
              if (_type == ItemType.sale) ...[
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: 'Harga Jual (Rp)',
                  hint: 'Contoh: 75000',
                  isRequired: true,
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  prefixIcon: LucideIcons.tag,
                  validator: (value) {
                    final n = int.tryParse((value ?? '').trim());
                    if (n == null || n <= 0) {
                      return 'Harga jual wajib diisi';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                label: 'Lokasi Pengambilan / COD',
                hint: 'Contoh: Gedung TULT, Bojongsoang',
                isRequired: _type == ItemType.donation,
                controller: _pickupController,
                maxLength: 255,
                prefixIcon: LucideIcons.mapPin,
                validator: _type == ItemType.donation
                    ? (value) => value == null || value.trim().isEmpty
                        ? 'Lokasi pengambilan wajib diisi'
                        : null
                    : null,
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: _saving
                    ? 'Menyimpan...'
                    : _isEditing
                        ? 'Simpan Perubahan'
                        : 'Publikasikan (${_type.label})',
                icon: LucideIcons.save,
                isLoading: _saving,
                onPressed: _submitForm,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImagePreview(TextTheme textTheme) {
    if (_previewBytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Image.memory(_previewBytes!, fit: BoxFit.cover),
      );
    }
    if (_existingImageUrl != null) {
      return ItemImage(
        url: _existingImageUrl,
        width: double.infinity,
        height: 176,
        borderRadius: AppRadius.lg,
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(LucideIcons.camera, size: 36, color: AppColors.green700),
        const SizedBox(height: AppSpacing.sm),
        Text('Ketuk untuk memilih foto', style: textTheme.labelMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Format JPG/PNG, maks. 5 MB (Kamera atau Galeri)',
          style: textTheme.labelSmall?.copyWith(color: AppColors.gray600),
        ),
      ],
    );
  }

  Widget _dropdownLabel(
    TextTheme textTheme,
    String value, {
    bool isRequired = false,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Row(
          children: [
            Text(value, style: textTheme.labelMedium),
            if (isRequired)
              Padding(
                padding: const EdgeInsets.only(left: AppSpacing.xs),
                child: Text(
                  '*',
                  style: textTheme.labelMedium?.copyWith(
                    color: AppColors.error,
                  ),
                ),
              ),
          ],
        ),
      );
}
