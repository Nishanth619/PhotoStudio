/// Template Designer — lets photographers create / edit a branded quotation
/// template with custom logo, images, colours, and terms & conditions.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/models/quotation_template.dart';
import '../providers/template_provider.dart';

// ─── Preset color palette ───────────────────────────────────────────────────
const _presetColors = <_PresetColor>[
  _PresetColor('Cream',     Color(0xFFFFF9F5)),
  _PresetColor('White',     Color(0xFFFFFFFF)),
  _PresetColor('Ivory',     Color(0xFFFFFFF0)),
  _PresetColor('Blush',     Color(0xFFFFF0F0)),
  _PresetColor('Rose',      Color(0xFFF8E8E8)),
  _PresetColor('Sage',      Color(0xFFF0F5F0)),
  _PresetColor('Slate',     Color(0xFFF0F2F5)),
  _PresetColor('Charcoal',  Color(0xFF2D2D32)),
  _PresetColor('Midnight',  Color(0xFF1A1A2E)),
  _PresetColor('Forest',    Color(0xFF0A4F3E)),
  _PresetColor('Navy',      Color(0xFF1B2838)),
  _PresetColor('Espresso',  Color(0xFF2C1810)),
];

class _PresetColor {
  final String label;
  final Color color;
  const _PresetColor(this.label, this.color);
}

// ─── Screen ─────────────────────────────────────────────────────────────────
class TemplateDesignerScreen extends ConsumerStatefulWidget {
  /// Pass an existing template id to edit; null to create new.
  final String? templateId;
  const TemplateDesignerScreen({super.key, this.templateId});

  @override
  ConsumerState<TemplateDesignerScreen> createState() =>
      _TemplateDesignerScreenState();
}

class _TemplateDesignerScreenState
    extends ConsumerState<TemplateDesignerScreen> {
  final _nameCtrl = TextEditingController();
  final _picker   = ImagePicker();

  bool _loading = true;
  bool _saving  = false;

  // State
  String?        _id;
  String?        _logoPath;
  LogoAlignment  _logoAlign      = LogoAlignment.left;
  Color          _coverBgColor   = const Color(0xFFFFF9F5);
  String?        _coverHeroPath;
  String?        _page2HeaderPath;
  List<String>   _terms          = List.from(_defaultTerms);

  // Editing terms
  final _termCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _id = widget.templateId;
    if (_id != null) {
      _loadExisting();
    } else {
      _loading = false;
    }
  }

  Future<void> _loadExisting() async {
    final repo = ref.read(templateRepositoryProvider);
    final t = await repo.getById(_id!);
    if (t != null && mounted) {
      setState(() {
        _nameCtrl.text   = t.name;
        _logoPath        = t.logoPath;
        _logoAlign       = t.logoAlignment;
        _coverBgColor    = _hexToColor(t.coverBgColor);
        _coverHeroPath   = t.coverHeroImagePath;
        _page2HeaderPath = t.page2HeaderImagePath;
        _terms           = List.from(t.termsAndConditions);
        _loading         = false;
      });
    } else {
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _termCtrl.dispose();
    super.dispose();
  }

  // ── Image picking ─────────────────────────────────────────────────────────
  Future<void> _pickImage(String slot) async {
    final xf = await _picker.pickImage(
      source: ImageSource.gallery, imageQuality: 85);
    if (xf == null) return;

    final tempId = _id ?? const Uuid().v4();
    _id ??= tempId;

    final repo = ref.read(templateRepositoryProvider);
    final stored = await repo.storeImage(tempId, xf.path, slot);

    setState(() {
      switch (slot) {
        case 'logo':        _logoPath        = stored;
        case 'cover_hero':  _coverHeroPath   = stored;
        case 'page2_header': _page2HeaderPath = stored;
      }
    });
  }

  // ── Save / Discard ────────────────────────────────────────────────────────
  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a template name.')));
      return;
    }

    setState(() => _saving = true);

    final now = DateTime.now();
    final template = QuotationTemplate(
      id: _id ?? const Uuid().v4(),
      name: name,
      logoPath: _logoPath,
      logoAlignment: _logoAlign,
      coverBgColor: _colorToHex(_coverBgColor),
      coverHeroImagePath: _coverHeroPath,
      page2HeaderImagePath: _page2HeaderPath,
      termsAndConditions: _terms,
      createdAt: now,
      updatedAt: now,
    );

    await ref.read(templatesProvider.notifier).save(template);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Template "${template.name}" saved ✓'),
          backgroundColor: AppColors.primary,
        ),
      );
      Navigator.pop(context, template);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isEdit = widget.templateId != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F6FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0.5,
        title: Text(
          isEdit ? 'Edit Template' : 'Create Template',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        actions: [
          if (!_saving)
            TextButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded, size: 18),
              label: const Text('Discard'),
              style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── 1. Template Name ────────────────────────────────
                  _SectionHeader(
                    icon: Icons.badge_outlined,
                    title: 'Template Name',
                    subtitle: 'Give this template a recognisable name',
                  ),
                  const SizedBox(height: 10),
                  _Card(
                    child: TextField(
                      controller: _nameCtrl,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600),
                      decoration: const InputDecoration(
                        hintText: 'e.g. Wedding Elegant, Corporate Pro…',
                        border: InputBorder.none,
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ── 2. Logo ─────────────────────────────────────────
                  _SectionHeader(
                    icon: Icons.image_rounded,
                    title: 'Studio Logo',
                    subtitle: 'Upload your brand logo for the cover page',
                  ),
                  const SizedBox(height: 10),
                  _Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(children: [
                        // Logo preview / pick
                        GestureDetector(
                          onTap: () => _pickImage('logo'),
                          child: Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0F0F5),
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: AppColors.border, width: 1.5),
                              image: _logoPath != null
                                  ? DecorationImage(
                                      image: FileImage(File(_logoPath!)),
                                      fit: BoxFit.cover)
                                  : null,
                            ),
                            child: _logoPath == null
                                ? const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.add_a_photo_rounded,
                                          color: AppColors.textHint, size: 24),
                                      SizedBox(height: 4),
                                      Text('Upload',
                                          style: TextStyle(
                                              fontSize: 10,
                                              color: AppColors.textHint)),
                                    ],
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Alignment selector
                        const Text('Logo Placement',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.textSecondary)),
                        const SizedBox(height: 8),
                        _AlignmentToggle(
                          value: _logoAlign,
                          onChanged: (a) =>
                              setState(() => _logoAlign = a),
                        ),
                      ]),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ── 3. Cover Page Setup ─────────────────────────────
                  _SectionHeader(
                    icon: Icons.palette_rounded,
                    title: 'Cover Page',
                    subtitle: 'Background colour & hero image',
                  ),
                  const SizedBox(height: 10),
                  _Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        const Text('Background Colour',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 10),
                        _ColorPalette(
                          selected: _coverBgColor,
                          onSelected: (c) =>
                              setState(() => _coverBgColor = c),
                        ),
                        const SizedBox(height: 20),
                        const Divider(height: 1),
                        const SizedBox(height: 16),
                        const Text('Hero Image',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        const Text(
                            'This image appears on the first page of your quotation PDF.',
                            style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textHint)),
                        const SizedBox(height: 10),
                        _ImagePickerBox(
                          imagePath: _coverHeroPath,
                          height: 180,
                          onTap: () => _pickImage('cover_hero'),
                          label: 'Tap to select cover photo',
                        ),
                      ]),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ── 4. Page 2 Header ────────────────────────────────
                  _SectionHeader(
                    icon: Icons.photo_library_rounded,
                    title: 'Package Page Header',
                    subtitle: 'Full-width photo for the quotation page',
                  ),
                  const SizedBox(height: 10),
                  _Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        const Text(
                            'This image stretches across the top of page 2 behind the package category title.',
                            style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textHint)),
                        const SizedBox(height: 10),
                        _ImagePickerBox(
                          imagePath: _page2HeaderPath,
                          height: 160,
                          onTap: () => _pickImage('page2_header'),
                          label: 'Tap to select header photo',
                        ),
                      ]),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ── 5. Terms & Conditions ───────────────────────────
                  _SectionHeader(
                    icon: Icons.gavel_rounded,
                    title: 'Terms & Conditions',
                    subtitle:
                        'Customise the terms shown on page 3 of the PDF',
                  ),
                  const SizedBox(height: 10),
                  _Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(children: [
                        // Existing items
                        ...List.generate(_terms.length, (i) => _TermTile(
                          index: i,
                          text: _terms[i],
                          onDelete: () =>
                              setState(() => _terms.removeAt(i)),
                          onEdit: () => _editTerm(i),
                        )),
                        const SizedBox(height: 8),
                        // Add new
                        Row(children: [
                          Expanded(
                            child: TextField(
                              controller: _termCtrl,
                              style: const TextStyle(fontSize: 13),
                              decoration: InputDecoration(
                                hintText: 'Add a new term…',
                                hintStyle: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textHint),
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(
                                        color: AppColors.border)),
                                contentPadding:
                                    const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 10),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            onPressed: () {
                              final t = _termCtrl.text.trim();
                              if (t.isEmpty) return;
                              setState(() => _terms.add(t));
                              _termCtrl.clear();
                            },
                            icon: const Icon(Icons.add_rounded, size: 20),
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ]),
                      ]),
                    ),
                  ),
                ],
              ),
            ),

      // ── Save FAB ──────────────────────────────────────────────────────
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: ElevatedButton.icon(
            onPressed: _saving ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 54),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              elevation: 3,
            ),
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.save_rounded),
            label: Text(
              _saving
                  ? 'Saving…'
                  : isEdit
                      ? 'Update Template'
                      : 'Save Template',
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
    );
  }

  // ── Edit a term inline via bottom sheet ────────────────────────────────────
  void _editTerm(int index) {
    final ctrl = TextEditingController(text: _terms[index]);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Edit Term',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            maxLines: 4,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10)),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () {
              setState(() => _terms[index] = ctrl.text.trim());
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 44),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Save'),
          ),
        ]),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  static Color _hexToColor(String hex) {
    hex = hex.replaceAll('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return Color(int.parse(hex, radix: 16));
  }

  static String _colorToHex(Color c) =>
      '#${c.value.toRadixString(16).substring(2).toUpperCase()}';
}

// ═══════════════════════════════════════════════════════════════════════════════
// SUB-WIDGETS
// ═══════════════════════════════════════════════════════════════════════════════

// ── Section Header ──────────────────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _SectionHeader(
      {required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 18, color: AppColors.primary),
            const SizedBox(width: 7),
            Text(title, style: AppTextStyles.labelLarge),
          ]),
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.only(left: 25),
            child: Text(subtitle,
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textHint)),
          ),
        ],
      );
}

// ── Card wrapper ────────────────────────────────────────────────────────────
class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0D000000), blurRadius: 8, offset: Offset(0, 2))
          ],
        ),
        child:
            ClipRRect(borderRadius: BorderRadius.circular(14), child: child),
      );
}

// ── Logo alignment toggle ───────────────────────────────────────────────────
class _AlignmentToggle extends StatelessWidget {
  final LogoAlignment value;
  final ValueChanged<LogoAlignment> onChanged;
  const _AlignmentToggle({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: LogoAlignment.values.map((a) {
          final selected = a == value;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ChoiceChip(
              label: Text(a.name[0].toUpperCase() + a.name.substring(1)),
              selected: selected,
              onSelected: (_) => onChanged(a),
              selectedColor: AppColors.primary,
              labelStyle: TextStyle(
                color: selected ? Colors.white : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
            ),
          );
        }).toList(),
      );
}

// ── Colour palette ──────────────────────────────────────────────────────────
class _ColorPalette extends StatelessWidget {
  final Color selected;
  final ValueChanged<Color> onSelected;
  const _ColorPalette({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 10,
        runSpacing: 10,
        children: _presetColors.map((pc) {
          final isSelected = pc.color.value == selected.value;
          return GestureDetector(
            onTap: () => onSelected(pc.color),
            child: Column(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: pc.color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.border,
                    width: isSelected ? 2.5 : 1,
                  ),
                  boxShadow: isSelected
                      ? [BoxShadow(
                          color: AppColors.primary.withOpacity(0.3),
                          blurRadius: 6)]
                      : null,
                ),
                child: isSelected
                    ? Icon(Icons.check_rounded,
                        size: 18,
                        color: pc.color.computeLuminance() > 0.5
                            ? AppColors.primary
                            : Colors.white)
                    : null,
              ),
              const SizedBox(height: 4),
              Text(pc.label,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.w400,
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textHint,
                  )),
            ]),
          );
        }).toList(),
      );
}

// ── Image picker box ────────────────────────────────────────────────────────
class _ImagePickerBox extends StatelessWidget {
  final String? imagePath;
  final double height;
  final VoidCallback onTap;
  final String label;
  const _ImagePickerBox(
      {required this.imagePath,
      required this.height,
      required this.onTap,
      required this.label});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          height: height,
          decoration: BoxDecoration(
            color: const Color(0xFFF5F5FA),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
            image: imagePath != null
                ? DecorationImage(
                    image: FileImage(File(imagePath!)), fit: BoxFit.cover)
                : null,
          ),
          child: imagePath == null
              ? Center(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                    const Icon(Icons.add_photo_alternate_rounded,
                        size: 36, color: AppColors.textHint),
                    const SizedBox(height: 6),
                    Text(label,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textHint)),
                  ]))
              : Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.edit_rounded,
                            size: 14, color: Colors.white),
                        SizedBox(width: 4),
                        Text('Change',
                            style: TextStyle(
                                color: Colors.white, fontSize: 11)),
                      ]),
                    ),
                  ),
                ),
        ),
      );
}

// ── Term tile ───────────────────────────────────────────────────────────────
class _TermTile extends StatelessWidget {
  final int index;
  final String text;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  const _TermTile(
      {required this.index,
      required this.text,
      required this.onDelete,
      required this.onEdit});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8F8FC),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE8E8EE)),
          ),
          child: ListTile(
            dense: true,
            leading: CircleAvatar(
              radius: 12,
              backgroundColor: AppColors.primarySurface,
              child: Text('${index + 1}',
                  style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary)),
            ),
            title: Text(text,
                style: const TextStyle(fontSize: 12, height: 1.4)),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              InkWell(
                onTap: onEdit,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.edit_rounded,
                      size: 16, color: AppColors.textHint),
                ),
              ),
              InkWell(
                onTap: onDelete,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.delete_outline_rounded,
                      size: 16, color: Colors.redAccent),
                ),
              ),
            ]),
          ),
        ),
      );
}

// ─── Default terms (same as the model default) ──────────────────────────────
const _defaultTerms = [
  '50% advance payment is required to confirm the booking. The remaining balance must be cleared before the event date.',
  'Cancellation by the client within 7 days of the event will result in forfeiture of the advance. Cancellation more than 7 days prior may receive a partial refund at the studio\'s discretion.',
  'The studio retains the right to use final photographs for portfolio, website, and social media purposes unless a privacy agreement is signed.',
  'Edited photographs will be delivered within the agreed working days after the event. Rush delivery may be available at an additional charge.',
  'Raw unedited files are the exclusive property of the studio and will not be shared under any circumstances.',
  'The studio is not liable for loss or damage to photographs caused by circumstances beyond its control (natural disasters, equipment failure, etc.). In such cases, liability is limited to a refund of the advance paid.',
  'Any additional hours or services requested on the day of the event will be billed at the studio\'s current hourly rate.',
  'This quotation is valid for 30 days from the date of issue.',
];
