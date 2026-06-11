import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/models/quotation_template.dart';
import '../providers/template_provider.dart';
import 'quotation_preview_screen.dart';
import 'template_designer_screen.dart';

// ─── Pricing catalogue ────────────────────────────────────────────────────────
class QuotationPackage {
  final int price;
  final int deliveryDays;
  final List<String> items;
  const QuotationPackage({
    required this.price,
    required this.deliveryDays,
    required this.items,
  });
}

const _categories = [
  'Wedding', 'Pre-Wedding', 'Engagement', 'Baby Shower',
  'Model Photoshoot', 'Product Photoshoot', 'Corporate',
];

const _packageTiers = ['Standard', 'Gold', 'Diamond'];

const Map<String, Map<String, QuotationPackage>> kPricing = {
  'Wedding': {
    'Standard': QuotationPackage(price: 35000, deliveryDays: 15, items: [
      '6-hour coverage', '200 edited photos',
      '1 premium album', 'Online gallery access',
    ]),
    'Gold': QuotationPackage(price: 65000, deliveryDays: 20, items: [
      '10-hour coverage', '400 edited photos',
      '2 premium albums', 'Highlights reel (5 min)',
      'Candid + traditional shoot', 'Online gallery access',
    ]),
    'Diamond': QuotationPackage(price: 120000, deliveryDays: 30, items: [
      '2-day full coverage', 'Unlimited edited photos',
      '3 premium albums', 'Cinematic wedding film (20 min)',
      'Drone footage', 'Pre-wedding shoot included',
      'Same-day edit (teaser)', 'Online gallery access',
    ]),
  },
  'Pre-Wedding': {
    'Standard': QuotationPackage(price: 12000, deliveryDays: 7, items: [
      '4-hour outdoor shoot', '80 edited photos',
      '1 location', 'Online gallery',
    ]),
    'Gold': QuotationPackage(price: 25000, deliveryDays: 10, items: [
      '8-hour shoot', '200 edited photos',
      '2 locations', 'Highlights reel (3 min)', 'Online gallery',
    ]),
    'Diamond': QuotationPackage(price: 50000, deliveryDays: 14, items: [
      'Full-day shoot', '400 edited photos',
      'Multiple locations + theme setups',
      'Cinematic short film', 'Drone shots', 'Online gallery',
    ]),
  },
  'Engagement': {
    'Standard': QuotationPackage(price: 8000, deliveryDays: 5, items: [
      '3-hour coverage', '60 edited photos', 'Online gallery',
    ]),
    'Gold': QuotationPackage(price: 15000, deliveryDays: 7, items: [
      '5-hour coverage', '120 edited photos',
      'Highlights reel (2 min)', 'Online gallery',
    ]),
    'Diamond': QuotationPackage(price: 28000, deliveryDays: 10, items: [
      'Full-day coverage', '250 edited photos',
      'Cinematic film', 'Drone shots', 'Online gallery',
    ]),
  },
  'Baby Shower': {
    'Standard': QuotationPackage(price: 6000, deliveryDays: 5, items: [
      '3-hour event coverage', '60 edited photos', 'Online gallery',
    ]),
    'Gold': QuotationPackage(price: 12000, deliveryDays: 7, items: [
      'Full event coverage', '120 edited photos',
      'Highlights reel', 'Online gallery',
    ]),
    'Diamond': QuotationPackage(price: 20000, deliveryDays: 10, items: [
      'Full event + venue decoration photos',
      '200 edited photos', 'Cinematic video', 'Online gallery',
    ]),
  },
  'Model Photoshoot': {
    'Standard': QuotationPackage(price: 8000, deliveryDays: 5, items: [
      '3-hour studio shoot', '50 edited photos', 'Online gallery',
    ]),
    'Gold': QuotationPackage(price: 18000, deliveryDays: 7, items: [
      'Full-day studio/outdoor', '150 edited photos',
      'Video reel (1 min)', 'Online gallery',
    ]),
    'Diamond': QuotationPackage(price: 35000, deliveryDays: 10, items: [
      '2-day shoot, multiple setups', '300 edited photos',
      'Professional video reel (3 min)', 'Online gallery',
    ]),
  },
  'Product Photoshoot': {
    'Standard': QuotationPackage(price: 5000, deliveryDays: 3, items: [
      '20 product shots', '10 edited final images',
      'White & lifestyle backgrounds',
    ]),
    'Gold': QuotationPackage(price: 12000, deliveryDays: 5, items: [
      '50 product shots', '30 edited final images',
      'Multiple backgrounds', '360° product shots',
    ]),
    'Diamond': QuotationPackage(price: 25000, deliveryDays: 7, items: [
      '100 product shots', '60 edited final images',
      'Lifestyle + white + video content',
    ]),
  },
  'Corporate': {
    'Standard': QuotationPackage(price: 10000, deliveryDays: 5, items: [
      'Half-day corporate shoot', '80 edited photos', 'Online gallery',
    ]),
    'Gold': QuotationPackage(price: 20000, deliveryDays: 7, items: [
      'Full-day shoot', '200 edited photos',
      'Headshots + event coverage', 'Online gallery',
    ]),
    'Diamond': QuotationPackage(price: 40000, deliveryDays: 10, items: [
      '2-day coverage', '400 edited photos',
      'Video highlights (3 min)',
      'Corporate headshot package', 'Online gallery',
    ]),
  },
};

// ─── Design tokens ────────────────────────────────────────────────────────────
const _blue       = Color(0xFF1565C0);
const _blueDark   = Color(0xFF0D47A1);
const _blueLight  = Color(0xFFE3F0FF);
const _surface    = Color(0xFFF7F9FC);
const _cardBg     = Colors.white;
const _border     = Color(0xFFDDE3ED);
const _textPri    = Color(0xFF0F1C2E);
const _textSec    = Color(0xFF5B6E8A);
const _textHint   = Color(0xFFADB8C9);
const _divClr     = Color(0xFFF0F3F8);

// ─── Screen ───────────────────────────────────────────────────────────────────
class QuotationScreen extends ConsumerStatefulWidget {
  const QuotationScreen({super.key});

  @override
  ConsumerState<QuotationScreen> createState() => _QuotationScreenState();
}

class _QuotationScreenState extends ConsumerState<QuotationScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl     = TextEditingController();
  final _phoneCtrl    = TextEditingController();
  final _emailCtrl    = TextEditingController();
  final _addressCtrl  = TextEditingController();
  DateTime? _eventDate;

  String? _category;
  String? _package;

  final _taglineCtrl    = TextEditingController(text: 'Capturing moments that last forever.');
  final _studioAddrCtrl = TextEditingController();
  final _instagramCtrl  = TextEditingController();
  final _facebookCtrl   = TextEditingController();
  final _websiteCtrl    = TextEditingController();

  String? _selectedTemplateId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final p = ref.read(photographerProvider).valueOrNull;
      if (p != null) _studioAddrCtrl.text = p.phone ?? '';
    });
  }

  @override
  void dispose() {
    for (final c in [
      _nameCtrl, _phoneCtrl, _emailCtrl, _addressCtrl,
      _taglineCtrl, _studioAddrCtrl, _instagramCtrl,
      _facebookCtrl, _websiteCtrl,
    ]) { c.dispose(); }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 730)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: _blue),
        ),
        child: child!,
      ),
    );
    if (d != null) setState(() => _eventDate = d);
  }

  void _generate() {
    if (!_formKey.currentState!.validate()) return;
    if (_eventDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(children: [
            Icon(Icons.calendar_today_rounded, color: Colors.white, size: 16),
            SizedBox(width: 8),
            Text('Please pick the event date.'),
          ]),
          backgroundColor: const Color(0xFFE53935),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(12),
        ),
      );
      return;
    }

    final photographer = ref.read(photographerProvider).valueOrNull;
    final pkg = kPricing[_category!]![_package!]!;

    QuotationTemplate? selectedTemplate;
    if (_selectedTemplateId != null) {
      final templates = ref.read(templatesProvider).valueOrNull ?? [];
      try {
        selectedTemplate = templates.firstWhere((t) => t.id == _selectedTemplateId);
      } catch (_) {}
    }

    Navigator.push(context, MaterialPageRoute(
      builder: (_) => QuotationPreviewScreen(
        clientName:       _nameCtrl.text.trim(),
        clientPhone:      _phoneCtrl.text.trim(),
        clientEmail:      _emailCtrl.text.trim(),
        clientAddress:    _addressCtrl.text.trim(),
        eventDate:        _eventDate!,
        category:         _category!,
        packageTier:      _package!,
        package:          pkg,
        studioName:       photographer?.studioName ?? 'My Studio',
        photographerName: photographer?.fullName ?? '',
        logoUrl:          photographer?.logoUrl,
        tagline:          _taglineCtrl.text.trim(),
        studioAddress:    _studioAddrCtrl.text.trim(),
        instagram:        _instagramCtrl.text.trim(),
        facebook:         _facebookCtrl.text.trim(),
        website:          _websiteCtrl.text.trim(),
        template:         selectedTemplate,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    QuotationPackage? pkg;
    if (_category != null && _package != null) {
      pkg = kPricing[_category!]![_package!];
    }

    return Scaffold(
      backgroundColor: _surface,
      appBar: _buildAppBar(),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
          children: [

            // ── Client Details ──────────────────────────────────────
            _SectionHeader(
              icon: Icons.person_rounded,
              title: 'Client Details',
              subtitle: 'Who is this quotation for?',
            ),
            const SizedBox(height: 12),
            _FormCard(children: [
              _InputField(
                controller: _nameCtrl,
                label: 'Client Name',
                hint: 'e.g. Rahul Sharma',
                icon: Icons.person_outline_rounded,
                required: true,
                validator: (v) => (v?.trim().isEmpty ?? true) ? 'Name is required' : null,
              ),
              _InputField(
                controller: _phoneCtrl,
                label: 'Phone Number',
                hint: 'e.g. +91 98765 43210',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                required: true,
                validator: (v) => (v?.trim().isEmpty ?? true) ? 'Phone is required' : null,
              ),
              _InputField(
                controller: _emailCtrl,
                label: 'Email Address',
                hint: 'e.g. rahul@email.com',
                icon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
              ),
              _InputField(
                controller: _addressCtrl,
                label: 'Client Address',
                hint: 'Street, City, State',
                icon: Icons.location_on_outlined,
                maxLines: 3,
              ),
              _DatePickerField(
                date: _eventDate,
                onTap: _pickDate,
              ),
            ]),

            const SizedBox(height: 24),

            // ── Template ────────────────────────────────────────────
            _SectionHeader(
              icon: Icons.style_rounded,
              title: 'Quotation Template',
              subtitle: 'Choose a visual style',
            ),
            const SizedBox(height: 12),
            _TemplateSelector(
              selectedId: _selectedTemplateId,
              onSelected: (id) => setState(() => _selectedTemplateId = id),
            ),

            const SizedBox(height: 24),

            // ── Shoot Details ───────────────────────────────────────
            _SectionHeader(
              icon: Icons.camera_alt_rounded,
              title: 'Shoot Details',
              subtitle: 'Select category and package',
            ),
            const SizedBox(height: 12),
            _FormCard(children: [
              _DropdownField<String>(
                label: 'Category',
                hint: 'Select shoot type',
                icon: Icons.category_outlined,
                required: true,
                value: _category,
                items: _categories.map((c) => DropdownMenuItem(
                  value: c,
                  child: Text(c, style: const TextStyle(fontSize: 15, color: _textPri)),
                )).toList(),
                onChanged: (v) => setState(() { _category = v; _package = null; }),
                validator: (v) => v == null ? 'Please select a category' : null,
              ),
              _DropdownField<String>(
                label: 'Package',
                hint: _category == null ? 'Select category first' : 'Choose your package',
                icon: Icons.workspace_premium_outlined,
                required: true,
                value: _package,
                items: _packageTiers.map((t) {
                  final price = _category != null ? (kPricing[_category!]?[t]?.price) : null;
                  return DropdownMenuItem(
                    value: t,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(t, style: const TextStyle(fontSize: 15, color: _textPri)),
                        if (price != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: _blueLight,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '₹${NumberFormat('#,##,###').format(price)}',
                              style: const TextStyle(
                                color: _blue, fontSize: 12, fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: _category == null ? null : (v) => setState(() => _package = v),
                validator: (v) => v == null ? 'Please select a package' : null,
              ),
            ]),

            if (pkg != null) ...[
              const SizedBox(height: 12),
              _PackagePreview(pkg: pkg, tier: _package!),
            ],

            const SizedBox(height: 24),

            // ── Studio Details ──────────────────────────────────────
            _SectionHeader(
              icon: Icons.business_rounded,
              title: 'Studio Details',
              subtitle: 'Appears on the quotation cover page',
            ),
            const SizedBox(height: 12),
            _FormCard(children: [
              _InputField(
                controller: _taglineCtrl,
                label: 'Studio Tagline',
                hint: 'Your brand motto',
                icon: Icons.format_quote_rounded,
                maxLines: 2,
              ),
              _InputField(
                controller: _studioAddrCtrl,
                label: 'Studio Address',
                hint: 'Full studio address',
                icon: Icons.location_city_outlined,
                maxLines: 2,
              ),
              _InputField(
                controller: _instagramCtrl,
                label: 'Instagram Handle',
                hint: '@yourstudio',
                icon: Icons.camera_alt_outlined,
              ),
              _InputField(
                controller: _facebookCtrl,
                label: 'Facebook Page',
                hint: 'facebook.com/yourstudio',
                icon: Icons.facebook_rounded,
              ),
              _InputField(
                controller: _websiteCtrl,
                label: 'Website / Portfolio',
                hint: 'https://yourstudio.com',
                icon: Icons.language_rounded,
                keyboardType: TextInputType.url,
                isLast: true,
              ),
            ]),

            const SizedBox(height: 32),

            // ── Generate button ─────────────────────────────────────
            _GenerateButton(onPressed: _generate),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() => AppBar(
    backgroundColor: _blue,
    foregroundColor: Colors.white,
    elevation: 0,
    centerTitle: false,
    leading: IconButton(
      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
      onPressed: () => context.pop(),
    ),
    title: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('New Quotation',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, letterSpacing: -0.3)),
        Text('Fill in the details below',
          style: TextStyle(fontSize: 11, color: Colors.white60, fontWeight: FontWeight.w400)),
      ],
    ),
    flexibleSpace: Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_blueDark, _blue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    ),
  );
}

// ─── Section Header ────────────────────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _SectionHeader({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: _blueLight,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: _blue),
      ),
      const SizedBox(width: 10),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(
            fontSize: 15, fontWeight: FontWeight.w800,
            color: _textPri, letterSpacing: -0.2,
          )),
          Text(subtitle, style: const TextStyle(
            fontSize: 12, color: _textSec,
          )),
        ],
      ),
    ],
  );
}

// ─── Form Card ─────────────────────────────────────────────────────────────────
class _FormCard extends StatelessWidget {
  final List<Widget> children;
  const _FormCard({required this.children});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: _cardBg,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _border, width: 1),
      boxShadow: const [
        BoxShadow(color: Color(0x08000000), blurRadius: 12, offset: Offset(0, 4)),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    ),
  );
}

// ─── Input Field ──────────────────────────────────────────────────────────────
class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType keyboardType;
  final int maxLines;
  final bool required;
  final bool isLast;
  final String? Function(String?)? validator;

  const _InputField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.required = false,
    this.isLast = false,
    this.validator,
  });

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Label row
            Row(children: [
              Icon(icon, size: 16, color: _blue),
              const SizedBox(width: 6),
              Text(
                required ? '$label *' : label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _textSec,
                  letterSpacing: 0.3,
                ),
              ),
            ]),
            const SizedBox(height: 6),
            // The actual text field — full width, no icon competing
            TextFormField(
              controller: controller,
              keyboardType: keyboardType,
              maxLines: maxLines,
              validator: validator,
              style: const TextStyle(
                fontSize: 15,
                color: _textPri,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(
                  fontSize: 14,
                  color: _textHint,
                  fontWeight: FontWeight.w400,
                ),
                filled: true,
                fillColor: _surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _blue, width: 1.8),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFE53935)),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFE53935), width: 1.8),
                ),
                errorStyle: const TextStyle(fontSize: 11.5),
              ),
            ),
          ],
        ),
      ),
      if (!isLast) const Divider(height: 1, color: _divClr),
    ],
  );
}

// ─── Dropdown Field ──────────────────────────────────────────────────────────
class _DropdownField<T> extends StatelessWidget {
  final String label;
  final String hint;
  final IconData icon;
  final bool required;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? Function(T?)? validator;

  const _DropdownField({
    required this.label,
    required this.hint,
    required this.icon,
    required this.items,
    this.required = false,
    this.value,
    this.onChanged,
    this.validator,
  });

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              Icon(icon, size: 16, color: _blue),
              const SizedBox(width: 6),
              Text(
                required ? '$label *' : label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _textSec,
                  letterSpacing: 0.3,
                ),
              ),
            ]),
            const SizedBox(height: 6),
            DropdownButtonFormField<T>(
              value: value,
              isExpanded: true,
              validator: validator,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(fontSize: 14, color: _textHint),
                filled: true,
                fillColor: onChanged == null ? const Color(0xFFF0F3F8) : _surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _blue, width: 1.8),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFE53935)),
                ),
                errorStyle: const TextStyle(fontSize: 11.5),
              ),
              icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _textSec),
              style: const TextStyle(fontSize: 15, color: _textPri, fontWeight: FontWeight.w500),
              items: items,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
      const Divider(height: 1, color: _divClr),
    ],
  );
}

// ─── Date Picker Field ────────────────────────────────────────────────────────
class _DatePickerField extends StatelessWidget {
  final DateTime? date;
  final VoidCallback onTap;
  const _DatePickerField({required this.date, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Row(children: [
          Icon(Icons.event_rounded, size: 16, color: _blue),
          SizedBox(width: 6),
          Text('Event Date *',
            style: TextStyle(
              fontSize: 11.5, fontWeight: FontWeight.w700,
              color: _textSec, letterSpacing: 0.3,
            )),
        ]),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: date != null ? _blue.withOpacity(0.4) : _border),
            ),
            child: Row(children: [
              Icon(
                Icons.calendar_month_rounded,
                size: 18,
                color: date != null ? _blue : _textHint,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  date != null
                      ? DateFormat('EEEE, dd MMM yyyy').format(date!)
                      : 'Tap to select date',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: date != null ? FontWeight.w600 : FontWeight.w400,
                    color: date != null ? _textPri : _textHint,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              if (date != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _blueLight,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    DateFormat('MMM yyyy').format(date!),
                    style: const TextStyle(
                      color: _blue, fontSize: 11, fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                const Icon(Icons.chevron_right_rounded, color: _textHint, size: 18),
            ]),
          ),
        ),
      ],
    ),
  );
}

// ─── Package Preview ──────────────────────────────────────────────────────────
class _PackagePreview extends StatelessWidget {
  final QuotationPackage pkg;
  final String tier;
  const _PackagePreview({required this.pkg, required this.tier});

  static const _tierData = {
    'Standard': (color: Color(0xFF546E7A), icon: Icons.star_border_rounded),
    'Gold':     (color: Color(0xFFF59E0B), icon: Icons.star_half_rounded),
    'Diamond':  (color: Color(0xFF7C3AED), icon: Icons.diamond_outlined),
  };

  @override
  Widget build(BuildContext context) {
    final data = _tierData[tier];
    final color = data?.color ?? _blue;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.06), color.withOpacity(0.02)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.25), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(data?.icon ?? Icons.workspace_premium_rounded, color: color, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text('$tier Package',
                style: TextStyle(
                  fontWeight: FontWeight.w800, color: color,
                  fontSize: 14, letterSpacing: -0.2,
                )),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '₹${NumberFormat('#,##,###').format(pkg.price)} + GST',
                style: TextStyle(
                  fontWeight: FontWeight.w800, color: color, fontSize: 13,
                ),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: pkg.items.map((item) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: color.withOpacity(0.2)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.check_rounded, size: 12, color: color),
                const SizedBox(width: 4),
                Text(item, style: TextStyle(fontSize: 11.5, color: color.withOpacity(0.85),
                    fontWeight: FontWeight.w500)),
              ]),
            )).toList(),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Icon(Icons.schedule_rounded, size: 13, color: color.withOpacity(0.7)),
            const SizedBox(width: 4),
            Text(
              'Delivery in ${pkg.deliveryDays} working days',
              style: TextStyle(fontSize: 11.5, color: color.withOpacity(0.8),
                  fontStyle: FontStyle.italic),
            ),
          ]),
        ],
      ),
    );
  }
}

// ─── Generate Button ──────────────────────────────────────────────────────────
class _GenerateButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _GenerateButton({required this.onPressed});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      gradient: const LinearGradient(
        colors: [_blueDark, _blue],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      boxShadow: [
        BoxShadow(
          color: _blue.withOpacity(0.35),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: ElevatedButton.icon(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.transparent,
        shadowColor: Colors.transparent,
        minimumSize: const Size(double.infinity, 58),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.symmetric(horizontal: 24),
      ),
      icon: const Icon(Icons.auto_awesome_rounded, size: 20),
      label: const Text('Generate Quotation',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
        )),
    ),
  );
}

// ─── Template Selector ────────────────────────────────────────────────────────
class _TemplateSelector extends ConsumerWidget {
  final String? selectedId;
  final ValueChanged<String?> onSelected;
  const _TemplateSelector({required this.selectedId, required this.onSelected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final templatesAsync = ref.watch(templatesProvider);

    return Container(
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: const [
          BoxShadow(color: Color(0x08000000), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(children: [
          templatesAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: _blue)),
            ),
            error: (_, __) => const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Failed to load templates',
                  style: TextStyle(color: Color(0xFFE53935), fontSize: 13)),
            ),
            data: (templates) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Row(children: [
                    Icon(Icons.style_outlined, size: 16, color: _blue),
                    SizedBox(width: 6),
                    Text('Select Template',
                      style: TextStyle(
                        fontSize: 11.5, fontWeight: FontWeight.w700,
                        color: _textSec, letterSpacing: 0.3,
                      )),
                  ]),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String?>(
                    value: selectedId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: _surface,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: _border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: _border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: _blue, width: 1.8),
                      ),
                    ),
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _textSec),
                    hint: const Text('Default (built-in)',
                        style: TextStyle(fontSize: 14, color: _textHint)),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Default (built-in)',
                            style: TextStyle(fontSize: 15, color: _textPri)),
                      ),
                      ...templates.map((t) => DropdownMenuItem<String?>(
                        value: t.id,
                        child: Row(children: [
                          const Icon(Icons.palette_outlined, size: 16, color: _blue),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(t.name,
                                style: const TextStyle(fontSize: 15, color: _textPri),
                                overflow: TextOverflow.ellipsis),
                          ),
                        ]),
                      )),
                    ],
                    onChanged: onSelected,
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: _divClr),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final result = await Navigator.push<QuotationTemplate>(
                      context,
                      MaterialPageRoute(builder: (_) => const TemplateDesignerScreen()),
                    );
                    if (result != null) onSelected(result.id);
                  },
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Create New',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _blue,
                    side: const BorderSide(color: _blue),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              if (selectedId != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TemplateDesignerScreen(templateId: selectedId),
                      ),
                    ),
                    icon: const Icon(Icons.edit_rounded, size: 16),
                    label: const Text('Edit',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _textSec,
                      side: BorderSide(color: _textSec.withOpacity(0.4)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}
