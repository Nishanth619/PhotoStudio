/// Quotation PDF template — stores every visual customisation a photographer
/// needs: logo, background colours, hero images, and editable terms.
library;

import 'dart:convert';

// ─── Logo alignment options ─────────────────────────────────────────────────
enum LogoAlignment { left, center, right }

// ─── Template model ─────────────────────────────────────────────────────────
class QuotationTemplate {
  final String id;
  final String name;

  // Branding
  final String? logoPath;                  // absolute file path on device
  final LogoAlignment logoAlignment;

  // Cover page
  final String coverBgColor;               // hex string e.g. "#FFF9F5"
  final String? coverHeroImagePath;        // file path to cover hero photo

  // Page 2 header
  final String? page2HeaderImagePath;      // full‑stretch header photo

  // Terms
  final List<String> termsAndConditions;

  // Metadata
  final DateTime createdAt;
  final DateTime updatedAt;

  const QuotationTemplate({
    required this.id,
    required this.name,
    this.logoPath,
    this.logoAlignment = LogoAlignment.left,
    this.coverBgColor = '#FFF9F5',
    this.coverHeroImagePath,
    this.page2HeaderImagePath,
    this.termsAndConditions = _defaultTerms,
    required this.createdAt,
    required this.updatedAt,
  });

  // ── JSON serialisation ──────────────────────────────────────────────────
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'logoPath': logoPath,
    'logoAlignment': logoAlignment.name,
    'coverBgColor': coverBgColor,
    'coverHeroImagePath': coverHeroImagePath,
    'page2HeaderImagePath': page2HeaderImagePath,
    'termsAndConditions': termsAndConditions,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory QuotationTemplate.fromJson(Map<String, dynamic> json) =>
      QuotationTemplate(
        id: json['id'] as String,
        name: json['name'] as String,
        logoPath: json['logoPath'] as String?,
        logoAlignment: LogoAlignment.values.firstWhere(
          (e) => e.name == json['logoAlignment'],
          orElse: () => LogoAlignment.left,
        ),
        coverBgColor: json['coverBgColor'] as String? ?? '#FFF9F5',
        coverHeroImagePath: json['coverHeroImagePath'] as String?,
        page2HeaderImagePath: json['page2HeaderImagePath'] as String?,
        termsAndConditions: (json['termsAndConditions'] as List<dynamic>?)
                ?.cast<String>() ??
            _defaultTerms,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );

  // List‑level JSON helpers (for the whole templates file)
  static List<QuotationTemplate> listFromJson(String raw) {
    final parsed = jsonDecode(raw) as List<dynamic>;
    return parsed
        .map((e) => QuotationTemplate.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static String listToJson(List<QuotationTemplate> templates) =>
      jsonEncode(templates.map((t) => t.toJson()).toList());

  // ── copyWith ────────────────────────────────────────────────────────────
  QuotationTemplate copyWith({
    String? id,
    String? name,
    String? logoPath,
    LogoAlignment? logoAlignment,
    String? coverBgColor,
    String? coverHeroImagePath,
    String? page2HeaderImagePath,
    List<String>? termsAndConditions,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) =>
      QuotationTemplate(
        id: id ?? this.id,
        name: name ?? this.name,
        logoPath: logoPath ?? this.logoPath,
        logoAlignment: logoAlignment ?? this.logoAlignment,
        coverBgColor: coverBgColor ?? this.coverBgColor,
        coverHeroImagePath: coverHeroImagePath ?? this.coverHeroImagePath,
        page2HeaderImagePath: page2HeaderImagePath ?? this.page2HeaderImagePath,
        termsAndConditions: termsAndConditions ?? this.termsAndConditions,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}

// ─── Default terms ──────────────────────────────────────────────────────────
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
