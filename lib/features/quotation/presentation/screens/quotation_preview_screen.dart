import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/models/quotation_template.dart';
import 'quotation_screen.dart' show QuotationPackage;

// ─── Data ─────────────────────────────────────────────────────────────────────
class QuotationPreviewScreen extends StatefulWidget {
  final String clientName;
  final String clientPhone;
  final String clientEmail;
  final String clientAddress;
  final DateTime eventDate;
  final String category;
  final String packageTier;
  final QuotationPackage package;
  final String studioName;
  final String photographerName;
  final String? logoUrl;
  final String tagline;
  final String studioAddress;
  final String instagram;
  final String facebook;
  final String website;
  final QuotationTemplate? template;

  const QuotationPreviewScreen({
    super.key,
    required this.clientName,
    required this.clientPhone,
    required this.clientEmail,
    required this.clientAddress,
    required this.eventDate,
    required this.category,
    required this.packageTier,
    required this.package,
    required this.studioName,
    required this.photographerName,
    required this.logoUrl,
    required this.tagline,
    required this.studioAddress,
    required this.instagram,
    required this.facebook,
    required this.website,
    this.template,
  });

  @override
  State<QuotationPreviewScreen> createState() => _QuotationPreviewScreenState();
}

class _QuotationPreviewScreenState extends State<QuotationPreviewScreen> {
  final _pageCtrl = PageController();
  int _page = 0;

  Uint8List? _logoBytes;
  Uint8List? _coverHeroBytes;
  Uint8List? _page2HeaderBytes;

  static const double _gstRate = 0.18;
  double get _base  => widget.package.price.toDouble();
  double get _gst   => _base * _gstRate;
  double get _total => _base + _gst;

  @override
  void initState() {
    super.initState();
    _preloadImageBytes();
  }

  Future<void> _preloadImageBytes() async {
    final tpl = widget.template;
    if (tpl == null) return;

    Uint8List? logo;
    Uint8List? hero;
    Uint8List? p2header;

    if (tpl.logoPath != null) {
      try {
        final f = File(tpl.logoPath!);
        if (await f.exists()) logo = await f.readAsBytes();
      } catch (_) {}
    }

    if (tpl.coverHeroImagePath != null) {
      try {
        final f = File(tpl.coverHeroImagePath!);
        if (await f.exists()) hero = await f.readAsBytes();
      } catch (_) {}
    }

    if (tpl.page2HeaderImagePath != null) {
      try {
        final f = File(tpl.page2HeaderImagePath!);
        if (await f.exists()) p2header = await f.readAsBytes();
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _logoBytes        = logo;
        _coverHeroBytes   = hero;
        _page2HeaderBytes = p2header;
      });
    }
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    _pageCtrl.animateToPage(page,
        duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
  }

  // ── Derive theme colors from template ────────────────────────────────────
  Color get _themeBgColor {
    final tpl = widget.template;
    if (tpl == null) return const Color(0xFFFFF9F5);
    return _hexToColor(tpl.coverBgColor);
  }

  Color get _themeAccentColor {
    final tpl = widget.template;
    if (tpl == null) return const Color(0xFFD19999);
    // Derive accent: if bg is dark use a lighter shade, else darken it
    final bg = _hexToColor(tpl.coverBgColor);
    final luminance = bg.computeLuminance();
    if (luminance < 0.35) {
      // Dark bg → use a warm light accent
      return Colors.white.withOpacity(0.85);
    } else {
      // Light bg → use the primary color
      return AppColors.primary;
    }
  }

  bool get _isDarkTheme => _themeBgColor.computeLuminance() < 0.35;

  Color get _themeTextColor =>
      _isDarkTheme ? Colors.white : const Color(0xFF1A1A1A);

  Color get _themeSubtextColor =>
      _isDarkTheme ? Colors.white70 : const Color(0xFF555555);

  // ── PDF builder ─────────────────────────────────────────────────────────────
  Future<Uint8List> _buildPdf(PdfPageFormat format) async {
    final doc     = pw.Document();
    final fmt     = NumberFormat('#,##,###');
    final dateFmt = DateFormat('dd MMM yyyy');

    final tpl = widget.template;

    // ── Colors: derive from template bg ─────────────────────────────────────
    final creamBg = tpl != null
        ? _hexToPdfColor(tpl.coverBgColor)
        : const PdfColor(1.0, 0.976, 0.961);

    // Determine if bg is dark
    final bgLuminance = tpl != null
        ? (() {
            final c = _hexToColor(tpl.coverBgColor);
            return c.computeLuminance();
          })()
        : 1.0;
    final isDarkBg = bgLuminance < 0.35;

    // Text colors that work on the chosen bg
    final textDark  = isDarkBg
        ? PdfColors.white
        : const PdfColor(0.12, 0.12, 0.12);
    final textMid   = isDarkBg
        ? const PdfColor(0.85, 0.85, 0.85)
        : const PdfColor(0.42, 0.42, 0.42);
    final textLight = isDarkBg
        ? const PdfColor(0.70, 0.70, 0.70)
        : const PdfColor(0.70, 0.70, 0.70);

    // Accent: always visible rose/brand on light, white-tinted on dark
    final roseAccent = isDarkBg
        ? const PdfColor(0.9, 0.85, 0.85)
        : const PdfColor(0.72, 0.45, 0.45);
    final rosePale   = isDarkBg
        ? PdfColor(1, 1, 1, 0.08)
        : const PdfColor(0.98, 0.94, 0.94);

    // Page 2 / 3 background — slightly lighter/darker variant of chosen bg
    final page2Bg = isDarkBg
        ? PdfColor(
            (creamBg.red + 0.05).clamp(0.0, 1.0),
            (creamBg.green + 0.05).clamp(0.0, 1.0),
            (creamBg.blue + 0.05).clamp(0.0, 1.0),
          )
        : PdfColor(
            (creamBg.red - 0.03).clamp(0.0, 1.0),
            (creamBg.green - 0.03).clamp(0.0, 1.0),
            (creamBg.blue - 0.03).clamp(0.0, 1.0),
          );

    final serif     = pw.Font.times();
    final serifBold = pw.Font.timesBold();
    final serifItal = pw.Font.timesItalic();

    pw.ImageProvider? logoImage =
        _logoBytes != null ? pw.MemoryImage(_logoBytes!) : null;
    pw.ImageProvider? coverHeroImage =
        _coverHeroBytes != null ? pw.MemoryImage(_coverHeroBytes!) : null;
    pw.ImageProvider? page2HdrImage =
        _page2HeaderBytes != null ? pw.MemoryImage(_page2HeaderBytes!) : null;

    final logoAlign = tpl?.logoAlignment ?? LogoAlignment.left;
    final terms     = tpl?.termsAndConditions ?? _termsItems;

    final pageW = format.width;   // use full page width (not availableWidth)
    final pageH = format.height;  // use full page height

    // ──────────────────────────────────────────────────────────────────────
    // PAGE 1 · COVER
    // ──────────────────────────────────────────────────────────────────────
    doc.addPage(pw.Page(
      pageFormat: format,
      margin: pw.EdgeInsets.zero,
      build: (ctx) => pw.Stack(children: [

        // ① Full-page cream/theme background (Unpositioned to give stack size)
        pw.Container(
          width: pageW, height: pageH, color: creamBg,
        ),

        // ② Hero image — TRULY full-page (behind everything except overlays)
        if (coverHeroImage != null)
          pw.Positioned(
            left: 0, top: 0, right: 0, bottom: 0,
            child: pw.Image(
              coverHeroImage,
              fit: pw.BoxFit.cover,
              width: pageW,
              height: pageH,
            ),
          ),

        // ③ Dark gradient overlay so text stays readable on any photo
        if (coverHeroImage != null)
          pw.Positioned(
            left: 0, top: 0, right: 0, bottom: 0,
            child: pw.Opacity(
              opacity: 0.45,
              child: pw.Container(
                width: pageW,
                height: pageH,
                color: PdfColors.black,
              ),
            ),
          ),

        // ④ Top: logo circle + studio name
        pw.Positioned(
          left: 24, top: 24, right: 24,
          child: pw.Row(
            mainAxisAlignment: logoAlign == LogoAlignment.center
                ? pw.MainAxisAlignment.center
                : logoAlign == LogoAlignment.right
                    ? pw.MainAxisAlignment.end
                    : pw.MainAxisAlignment.start,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Container(
                width: 44, height: 44,
                decoration: pw.BoxDecoration(
                  shape: pw.BoxShape.circle,
                  border: pw.Border.all(color: PdfColors.white, width: 1.5),
                ),
                child: pw.ClipOval(
                  child: logoImage != null
                      ? pw.Image(logoImage,
                          fit: pw.BoxFit.cover, width: 44, height: 44)
                      : pw.Container(
                          color: const PdfColor(0.3, 0.3, 0.3),
                          child: pw.Center(
                            child: pw.Text(
                              widget.studioName.isNotEmpty
                                  ? widget.studioName[0].toUpperCase()
                                  : 'S',
                              style: pw.TextStyle(
                                font: serifBold,
                                fontSize: 22,
                                color: PdfColors.white,
                              ),
                            ),
                          ),
                        ),
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Text(
                widget.studioName.toUpperCase(),
                style: pw.TextStyle(
                  font: serifBold,
                  fontSize: 11,
                  letterSpacing: 1.8,
                  color: coverHeroImage != null ? PdfColors.white : textDark,
                ),
              ),
            ],
          ),
        ),

        // ⑤ Center content: PRICE LIST + category
          pw.Positioned(
          left: 32, right: 32,
          top: pageH * 0.38,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text(
                'PRICE LIST',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  font: serif,
                  fontSize: 11,
                  letterSpacing: 5,
                  color: coverHeroImage != null ? PdfColors.white : textDark,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                widget.category.toUpperCase(),
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  font: serifBold,
                  fontSize: 52,
                  letterSpacing: 2,
                  color: coverHeroImage != null ? PdfColors.white : textDark,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Container(width: 60, height: 1.5, color: roseAccent),
              if (widget.tagline.isNotEmpty) ...[
                pw.SizedBox(height: 10),
                pw.Text(
                  widget.tagline,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    font: serifItal,
                    fontSize: 10,
                    color: coverHeroImage != null
                        ? const PdfColor(0.9, 0.9, 0.9)
                        : textMid,
                    lineSpacing: 3,
                  ),
                ),
              ],
            ],
          ),
        ),

        // ⑥ Bottom strip: divider + website + address
        // REMOVE entire ⑥ Positioned bottom strip and REPLACE WITH:
        pw.Positioned(
          left: 0, right: 0, bottom: 0,
          child: pw.Opacity(
            opacity: coverHeroImage != null ? 0.75 : 0.06,
            child: pw.Container(
              color: PdfColors.black,
              padding: const pw.EdgeInsets.fromLTRB(28, 12, 28, 18),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Container(height: 0.5, color: PdfColors.white),
                  pw.SizedBox(height: 8),
                  if (widget.website.isNotEmpty)
                    pw.Text(
                      widget.website,
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                          font: serifItal, fontSize: 9,
                          color: PdfColors.white),
                    ),
                  if (widget.studioAddress.isNotEmpty) ...[
                    pw.SizedBox(height: 3),
                    pw.Text(
                      widget.studioAddress,
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                          font: serifItal, fontSize: 9,
                          color: PdfColors.white),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      
        ]),
    ));   

    // ──────────────────────────────────────────────────────────────────────
    // PAGE 2 · SELECTED PACKAGE — uses page2Bg (derived from template)
    // ──────────────────────────────────────────────────────────────────────
    doc.addPage(pw.Page(
      pageFormat: format,
      margin: pw.EdgeInsets.zero,
      build: (ctx) => pw.Stack(children: [

        // Full page background using derived theme color
        // Full page background using derived theme color (Unpositioned to give stack size)
        pw.Container(
          width: pageW, height: pageH, color: page2Bg,
        ),

        pw.Positioned(
          left: 0, top: 0, right: 0, bottom: 0,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [

              // Dark photo header — always dark so text shows
              pw.Container(
                height: pageH * 0.34,
                color: const PdfColor(0.10, 0.10, 0.13),
                child: pw.Stack(children: [
                  if (page2HdrImage != null)
                    pw.Positioned.fill(
                      child: pw.Opacity(
                        opacity: 0.55,
                        child: pw.Image(page2HdrImage, fit: pw.BoxFit.cover),
                      ),
                    ),
                  pw.Positioned(
                    left: 32, right: 32, bottom: 24,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Container(width: 40, height: 1.5, color: roseAccent),
                        pw.SizedBox(height: 8),
                        pw.Text(
                          '${widget.category.toUpperCase()} PACKAGE',
                          style: pw.TextStyle(
                            font: serifBold, fontSize: 20,
                            letterSpacing: 2.5, color: PdfColors.white,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          widget.packageTier.toUpperCase(),
                          style: pw.TextStyle(
                            font: serifItal, fontSize: 11,
                            color: const PdfColor(0.85, 0.85, 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                ]),
              ),

              pw.Expanded(
                child: pw.Padding(
                  padding: const pw.EdgeInsets.fromLTRB(32, 20, 32, 20),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [

                      // Client info row
                      pw.Row(
                        children: [
                          pw.Expanded(child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text('PREPARED FOR',
                                style: pw.TextStyle(font: serif, fontSize: 7,
                                  letterSpacing: 2, color: textMid)),
                              pw.SizedBox(height: 3),
                              pw.Text(widget.clientName,
                                style: pw.TextStyle(font: serifBold,
                                  fontSize: 13, color: textDark)),
                              pw.Text(widget.clientPhone,
                                style: pw.TextStyle(font: serif,
                                  fontSize: 8, color: textMid)),
                            ],
                          )),
                          pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.end,
                            children: [
                              pw.Text('EVENT DATE',
                                style: pw.TextStyle(font: serif, fontSize: 7,
                                  letterSpacing: 2, color: textMid)),
                              pw.SizedBox(height: 3),
                              pw.Text(dateFmt.format(widget.eventDate),
                                style: pw.TextStyle(font: serifBold,
                                  fontSize: 11, color: textDark)),
                            ],
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 14),
                      pw.Container(height: 0.5, color: roseAccent),
                      pw.SizedBox(height: 14),

                      // Package inclusions
                      pw.Text('WHAT\'S INCLUDED',
                        style: pw.TextStyle(font: serifBold, fontSize: 8,
                          letterSpacing: 2, color: roseAccent)),
                      pw.SizedBox(height: 8),
                      ...widget.package.items.map((item) => pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 5),
                        child: pw.Row(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Container(
                              width: 5, height: 5,
                              margin: const pw.EdgeInsets.only(top: 2, right: 8),
                              decoration: pw.BoxDecoration(
                                color: roseAccent,
                                shape: pw.BoxShape.circle,
                              ),
                            ),
                            pw.Expanded(child: pw.Text(item,
                              style: pw.TextStyle(font: serif,
                                fontSize: 9, color: textDark, lineSpacing: 2))),
                          ],
                        ),
                      )),
                      pw.SizedBox(height: 6),
                      pw.Text(
                        'Deliverables within ${widget.package.deliveryDays} working days after shoot.',
                        style: pw.TextStyle(font: serifItal,
                          fontSize: 8, color: textLight)),
                      pw.Spacer(),

                      // Pricing box
                      pw.Container(
                        padding: const pw.EdgeInsets.all(16),
                        decoration: pw.BoxDecoration(
                          color: rosePale,
                          border: pw.Border.all(color: roseAccent, width: 0.8),
                          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                        ),
                        child: pw.Column(
                          children: [
                            _pdfPriceRow('Package Price',
                              'Rs. ${fmt.format(widget.package.price)}',
                              serif, serifBold, textMid, textDark, bold: false),
                            pw.SizedBox(height: 6),
                            _pdfPriceRow('GST (18%)',
                              'Rs. ${fmt.format(_gst.toInt())}',
                              serif, serifBold, textMid, textMid, bold: false),
                            pw.SizedBox(height: 6),
                            pw.Container(height: 0.5, color: roseAccent),
                            pw.SizedBox(height: 8),
                            _pdfPriceRow('GRAND TOTAL',
                              'Rs. ${fmt.format(_total.toInt())}',
                              serifBold, serifBold, textDark, textDark, bold: true),
                          ],
                        ),
                      ),
                      pw.SizedBox(height: 12),
                      pw.Text(
                        '"Choose excellence. Choose artistry. Choose us — '
                        'and let your moments live beautifully forever."',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(font: serifItal, fontSize: 8.5,
                          color: textMid, lineSpacing: 3),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ]),
    ));

    // ──────────────────────────────────────────────────────────────────────
    // PAGE 3 · TERMS & CONDITIONS — also uses theme bg
    // ──────────────────────────────────────────────────────────────────────
    doc.addPage(pw.Page(
      pageFormat: format,
      margin: pw.EdgeInsets.zero,
      build: (ctx) => pw.Stack(children: [

        // Full page background
        // Full page background (Unpositioned to give stack size)
        pw.Container(
          width: pageW, height: pageH, color: creamBg,
        ),

        pw.Positioned(
          left: 0, top: 0, right: 0, bottom: 0,
          child: pw.Padding(
            padding: const pw.EdgeInsets.fromLTRB(40, 36, 40, 24),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Header
                pw.Row(
                  children: [
                    pw.Container(width: 3, height: 18, color: roseAccent),
                    pw.SizedBox(width: 10),
                    pw.Text('TERMS AND CONDITIONS',
                      style: pw.TextStyle(font: serifBold, fontSize: 14,
                        letterSpacing: 1.5, color: textDark)),
                  ],
                ),
                pw.SizedBox(height: 4),
                pw.Text(widget.studioName,
                  style: pw.TextStyle(font: serifItal,
                    fontSize: 9, color: textMid)),
                pw.SizedBox(height: 16),
                pw.Container(height: 0.5, color: roseAccent),
                pw.SizedBox(height: 14),
                ...terms.asMap().entries.map((e) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 9),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.SizedBox(
                        width: 22,
                        child: pw.Text('${e.key + 1}.',
                          style: pw.TextStyle(font: serifBold,
                            fontSize: 9, color: roseAccent)),
                      ),
                      pw.Expanded(child: pw.Text(e.value,
                        style: pw.TextStyle(font: serif, fontSize: 8.5,
                          color: textMid, lineSpacing: 3))),
                    ],
                  ),
                )),
                pw.Spacer(),

                // Signature block
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: roseAccent, width: 0.5),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                    children: [
                      pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
                        pw.Text('CLIENT SIGNATURE',
                          style: pw.TextStyle(font: serifBold, fontSize: 8,
                            letterSpacing: 1, color: textMid)),
                        pw.SizedBox(height: 36),
                        pw.Container(width: 160, height: 1.2, color: textDark),
                        pw.SizedBox(height: 6),
                        pw.Text(widget.clientName,
                          style: pw.TextStyle(font: serifBold,
                            fontSize: 10, color: textDark)),
                        pw.Text('Client',
                          style: pw.TextStyle(font: serifItal,
                            fontSize: 8, color: textMid)),
                      ]),
                      pw.Container(width: 0.5, height: 80, color: roseAccent),
                      pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
                        pw.Text('STUDIO SIGNATURE',
                          style: pw.TextStyle(font: serifBold, fontSize: 8,
                            letterSpacing: 1, color: textMid)),
                        pw.SizedBox(height: 36),
                        pw.Container(width: 160, height: 1.2, color: textDark),
                        pw.SizedBox(height: 6),
                        pw.Text(widget.studioName,
                          style: pw.TextStyle(font: serifBold,
                            fontSize: 10, color: textDark)),
                        pw.Text('Authorized Signatory',
                          style: pw.TextStyle(font: serifItal,
                            fontSize: 8, color: textMid)),
                      ]),
                    ],
                  ),
                ),
                pw.SizedBox(height: 14),
                pw.Text(
                  'Feel free to reach us at any time — we look forward to capturing '
                  'memories you\'ll cherish forever.',
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(font: serifItal, fontSize: 8.5,
                    color: textMid, lineSpacing: 3),
                ),
                pw.SizedBox(height: 12),
                pw.Container(height: 0.5, color: roseAccent),
                pw.SizedBox(height: 8),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
                  children: [
                    if (widget.website.isNotEmpty)
                      pw.Text(widget.website,
                        style: pw.TextStyle(font: serif,
                          fontSize: 8.5, color: textMid)),
                    pw.Text('·',
                      style: pw.TextStyle(font: serif, color: textLight)),
                    if (widget.studioAddress.isNotEmpty)
                      pw.Text(widget.studioAddress,
                        style: pw.TextStyle(font: serif,
                          fontSize: 8.5, color: textMid)),
                    pw.Text('·',
                      style: pw.TextStyle(font: serif, color: textLight)),
                    if (widget.instagram.isNotEmpty)
                      pw.Text('@${widget.instagram.replaceAll('@', '')}',
                        style: pw.TextStyle(font: serif,
                          fontSize: 8.5, color: textMid)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ]),
    ));

    return doc.save();
  }

  // ─── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          ['Studio Cover', 'Quotation', 'Terms & PDF'][_page],
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Row(
              children: List.generate(3, (i) => GestureDetector(
                onTap: () => _goTo(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _page == i ? 20 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _page == i ? Colors.white : Colors.white30,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              )),
            ),
          ),
        ],
      ),
      body: PageView(
        controller: _pageCtrl,
        onPageChanged: (i) => setState(() => _page = i),
        children: [
          _CoverPage(
            widget: widget,
            logoBytes: _logoBytes,
            heroBytes: _coverHeroBytes,
            themeBgColor: _themeBgColor,
            themeTextColor: _themeTextColor,
            themeSubtextColor: _themeSubtextColor,
            isDark: _isDarkTheme,
          ),
          _QuotePage(
            widget: widget,
            base: _base,
            gst: _gst,
            total: _total,
            // FIX #3: pass template-derived colors so preview matches PDF
            themeBgColor: _themeBgColor,
            themeTextColor: _themeTextColor,
            themeSubtextColor: _themeSubtextColor,
            accentColor: _themeAccentColor,
            isDark: _isDarkTheme,
            page2HeroBytes: _page2HeaderBytes,
          ),
          _TermsPage(
            widget: widget,
            onSavePdf: _openPdfPreview,
            themeBgColor: _themeBgColor,
            themeTextColor: _themeTextColor,
            themeSubtextColor: _themeSubtextColor,
            accentColor: _themeAccentColor,
            isDark: _isDarkTheme,
          ),
        ],
      ),
      bottomNavigationBar: _BottomNav(
        page: _page,
        onPrev: _page > 0 ? () => _goTo(_page - 1) : null,
        onNext: _page < 2 ? () => _goTo(_page + 1) : null,
      ),
    );
  }

  void _openPdfPreview() {
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(
          title: const Text('Quotation PDF'),
          backgroundColor: const Color(0xFF0A4F3E),
          foregroundColor: Colors.white,
        ),
        body: PdfPreview(
          build: _buildPdf,
          canChangePageFormat: false,
          canDebug: false,
        ),
      ),
    ));
  }
}

// ─── Page 1: Studio Cover ─────────────────────────────────────────────────────
class _CoverPage extends StatelessWidget {
  final QuotationPreviewScreen widget;
  final Uint8List? logoBytes;
  final Uint8List? heroBytes;
  final Color themeBgColor;
  final Color themeTextColor;
  final Color themeSubtextColor;
  final bool isDark;

  const _CoverPage({
    required this.widget,
    this.logoBytes,
    this.heroBytes,
    required this.themeBgColor,
    required this.themeTextColor,
    required this.themeSubtextColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    Widget logoWidget;
    if (logoBytes != null) {
      logoWidget = Image.memory(logoBytes!, fit: BoxFit.cover);
    } else if (widget.logoUrl != null) {
      logoWidget = Image.network(
        widget.logoUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            Icon(Icons.camera_alt_rounded, color: Colors.white, size: 36),
      );
    } else {
      logoWidget = const Icon(Icons.camera_alt_rounded,
          color: Colors.white, size: 36);
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // BG color
        Container(color: themeBgColor),

        // FIX #1 — Hero fills entire screen
        if (heroBytes != null)
          Image.memory(heroBytes!, fit: BoxFit.cover),

        // Gradient overlay for readability
        if (heroBytes != null)
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x99000000),
                  Color(0x33000000),
                  Color(0x99000000),
                ],
                stops: [0.0, 0.5, 1.0],
              ),
            ),
          ),

        SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 36, 28, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Logo circle
                Center(child: Container(
                  width: 90, height: 90,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(0.6), width: 2),
                  ),
                  child: ClipOval(child: logoWidget),
                )),
                const SizedBox(height: 20),
                Center(child: Text(widget.studioName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: heroBytes != null ? Colors.white : themeTextColor,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ))),
                const SizedBox(height: 8),
                Center(child: Text(widget.tagline,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: heroBytes != null ? Colors.white70 : themeSubtextColor,
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                  ))),
                const SizedBox(height: 40),

                // Divider
                Divider(color: (heroBytes != null ? Colors.white : themeTextColor).withOpacity(0.25)),
                const SizedBox(height: 16),
                Text('PREPARED FOR',
                  style: TextStyle(
                    color: heroBytes != null ? Colors.white54 : themeSubtextColor,
                    fontSize: 10, letterSpacing: 1.5,
                  )),
                const SizedBox(height: 8),
                Text(widget.clientName,
                  style: TextStyle(
                    color: heroBytes != null ? Colors.white : themeTextColor,
                    fontSize: 24, fontWeight: FontWeight.w700,
                  )),
                const SizedBox(height: 4),
                Text(widget.clientPhone,
                  style: TextStyle(
                    color: heroBytes != null ? Colors.white70 : themeSubtextColor,
                    fontSize: 13,
                  )),
                if (widget.clientEmail.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(widget.clientEmail,
                    style: TextStyle(
                      color: heroBytes != null ? Colors.white70 : themeSubtextColor,
                      fontSize: 13,
                    )),
                ],
                const SizedBox(height: 24),

                if (widget.studioAddress.isNotEmpty)
                  _InfoChip(icon: Icons.location_on_outlined,
                      label: widget.studioAddress,
                      color: heroBytes != null ? Colors.white70 : themeSubtextColor),
                if (widget.instagram.isNotEmpty)
                  _InfoChip(icon: Icons.camera_alt_outlined,
                      label: '@${widget.instagram.replaceAll('@', '')}',
                      color: heroBytes != null ? Colors.white70 : themeSubtextColor),
                if (widget.facebook.isNotEmpty)
                  _InfoChip(icon: Icons.facebook_rounded,
                      label: widget.facebook,
                      color: heroBytes != null ? Colors.white70 : themeSubtextColor),
                if (widget.website.isNotEmpty)
                  _InfoChip(icon: Icons.language_rounded,
                      label: widget.website,
                      color: heroBytes != null ? Colors.white70 : themeSubtextColor),

                const SizedBox(height: 24),
                Center(child: Text('Scroll right for quotation →',
                  style: TextStyle(
                    color: heroBytes != null ? Colors.white54 : themeSubtextColor,
                    fontSize: 11, fontStyle: FontStyle.italic,
                  ))),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  const _InfoChip({required this.icon, required this.label, this.color});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(children: [
      Icon(icon, size: 16, color: color ?? Colors.white70),
      const SizedBox(width: 8),
      Expanded(child: Text(label,
        style: TextStyle(
            color: color ?? Colors.white.withOpacity(0.85), fontSize: 13))),
    ]),
  );
}

// ─── Page 2: Quotation ────────────────────────────────────────────────────────
// FIX #3: Now accepts theme colors and page2 hero bytes so preview
//         matches the generated PDF exactly.
class _QuotePage extends StatelessWidget {
  final QuotationPreviewScreen widget;
  final double base, gst, total;
  final Color themeBgColor;
  final Color themeTextColor;
  final Color themeSubtextColor;
  final Color accentColor;
  final bool isDark;
  final Uint8List? page2HeroBytes;   // ← NEW

  const _QuotePage({
    required this.widget,
    required this.base,
    required this.gst,
    required this.total,
    required this.themeBgColor,
    required this.themeTextColor,
    required this.themeSubtextColor,
    required this.accentColor,
    required this.isDark,
    this.page2HeroBytes,
  });

  static final _fmt     = NumberFormat('#,##,###');
  static final _dateFmt = DateFormat('dd MMM yyyy');

  @override
  Widget build(BuildContext context) {
    // FIX #2: bg uses template color, not hardcoded grey
    final cardBg = isDark
        ? Colors.white.withOpacity(0.08)
        : Colors.white;
    final cardBorder = isDark
        ? Colors.white.withOpacity(0.15)
        : Colors.transparent;
    final dividerColor = isDark
        ? Colors.white24
        : const Color(0xFFF0F0F0);

    return Container(
      color: themeBgColor,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header — dark with optional hero photo
            SizedBox(
              height: 160,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(color: const Color(0xFF0D1B2A)),
                  if (page2HeroBytes != null)
                    Opacity(
                      opacity: 0.45,
                      child: Image.memory(
                        page2HeroBytes!,
                        fit: BoxFit.cover,
                      ),
                    ),
                  Positioned(
                    left: 20, right: 20, bottom: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(width: 32, height: 2, color: accentColor),
                        const SizedBox(height: 6),
                        Text(
                          '${widget.category.toUpperCase()} PACKAGE',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                        Text(
                          widget.packageTier,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // Client & event info card
                  _ThemedCard(
                    bg: cardBg, border: cardBorder,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _LabelValue('Client', widget.clientName,
                            labelColor: themeSubtextColor,
                            valueColor: themeTextColor),
                          _LabelValue('Event Date',
                            _dateFmt.format(widget.eventDate),
                            labelColor: themeSubtextColor,
                            valueColor: themeTextColor),
                          if (widget.clientAddress.isNotEmpty)
                            _LabelValue('Venue', widget.clientAddress,
                              labelColor: themeSubtextColor,
                              valueColor: themeTextColor),
                          _LabelValue('Category', widget.category,
                            labelColor: themeSubtextColor,
                            valueColor: themeTextColor),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Section label
                  Text('PACKAGE INCLUSIONS',
                    style: TextStyle(
                      color: accentColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 12, letterSpacing: 0.8,
                    )),
                  const SizedBox(height: 8),

                  // Items card
                  _ThemedCard(
                    bg: cardBg, border: cardBorder,
                    child: Column(
                      children: widget.package.items.asMap().entries.map((e) =>
                        Column(children: [
                          if (e.key > 0) Divider(height: 1, color: dividerColor),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            child: Row(children: [
                              Container(
                                width: 24, height: 24,
                                decoration: BoxDecoration(
                                  color: accentColor.withOpacity(0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(child: Text('${e.key + 1}',
                                  style: TextStyle(
                                    color: accentColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ))),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Text(e.value,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: themeTextColor,
                                ))),
                            ]),
                          ),
                        ]),
                      ).toList(),
                    ),
                  ),
                  const SizedBox(height: 8),

                  Text(
                    'Delivery: ${widget.package.deliveryDays} working days after event.',
                    style: TextStyle(
                      fontSize: 11,
                      color: themeSubtextColor,
                      fontStyle: FontStyle.italic,
                    )),
                  const SizedBox(height: 16),

                  // Pricing card
                  _ThemedCard(
                    bg: cardBg, border: cardBorder,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(children: [
                        _TotalRow('Package Price', '₹${_fmt.format(base)}',
                          textColor: themeTextColor),
                        Divider(height: 20, color: dividerColor),
                        _TotalRow('GST (18%)', '₹${_fmt.format(gst)}',
                          color: themeSubtextColor,
                          fontSize: 13,
                          textColor: themeSubtextColor),
                        Divider(height: 20, color: dividerColor),
                        _TotalRow('GRAND TOTAL', '₹${_fmt.format(total)}',
                          bold: true, fontSize: 18,
                          color: accentColor,
                          textColor: accentColor),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Center(child: Text('Scroll right for Terms & PDF →',
                    style: TextStyle(
                      color: themeSubtextColor,
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemedCard extends StatelessWidget {
  final Widget child;
  final Color bg;
  final Color border;
  const _ThemedCard({
    required this.child,
    required this.bg,
    required this.border,
  });
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: border),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.06),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: child,
    ),
  );
}

class _LabelValue extends StatelessWidget {
  final String label, value;
  final Color? labelColor, valueColor;
  const _LabelValue(this.label, this.value,
      {this.labelColor, this.valueColor});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 100, child: Text(label,
        style: TextStyle(
          color: labelColor ?? Colors.grey,
          fontSize: 12,
        ))),
      Expanded(child: Text(value,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: valueColor,
        ))),
    ]),
  );
}

class _TotalRow extends StatelessWidget {
  final String label, value;
  final bool bold;
  final double fontSize;
  final Color? color;
  final Color? textColor;
  const _TotalRow(this.label, this.value,
      {this.bold = false, this.fontSize = 14,
       this.color, this.textColor});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: TextStyle(
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
        fontSize: fontSize,
        color: textColor ?? AppColors.textPrimary,
      )),
      Text(value, style: TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: fontSize,
        color: color ?? AppColors.textPrimary,
      )),
    ],
  );
}

// ─── Page 3: Terms ────────────────────────────────────────────────────────────
// FIX #2: bg uses template color, not hardcoded AppColors.background
class _TermsPage extends StatelessWidget {
  final QuotationPreviewScreen widget;
  final VoidCallback onSavePdf;
  final Color themeBgColor;
  final Color themeTextColor;
  final Color themeSubtextColor;
  final Color accentColor;
  final bool isDark;

  const _TermsPage({
    required this.widget,
    required this.onSavePdf,
    required this.themeBgColor,
    required this.themeTextColor,
    required this.themeSubtextColor,
    required this.accentColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) => Container(
    color: themeBgColor,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: accentColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.gavel_rounded, color: accentColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text('Terms & Conditions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: themeTextColor,
              ))),
          ]),
          const SizedBox(height: 4),
          Text(widget.studioName,
            style: TextStyle(color: themeSubtextColor, fontSize: 12)),
          const SizedBox(height: 20),
          ...(widget.template?.termsAndConditions ?? _termsItems)
              .asMap().entries.map((e) => _TermsItem(
                number: e.key + 1,
                text: e.value,
                textColor: themeTextColor,
                subtextColor: themeSubtextColor,
                accentColor: accentColor,
              )),
          const SizedBox(height: 28),
          Divider(color: accentColor.withOpacity(0.4)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Client Signature',
                  style: TextStyle(color: themeSubtextColor, fontSize: 12)),
                const SizedBox(height: 32),
                Divider(color: themeTextColor.withOpacity(0.5)),
                const SizedBox(height: 4),
                Text(widget.clientName,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: themeTextColor,
                  )),
              ],
            )),
            const SizedBox(width: 24),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Studio Signature',
                  style: TextStyle(color: themeSubtextColor, fontSize: 12)),
                const SizedBox(height: 32),
                Divider(color: themeTextColor.withOpacity(0.5)),
                const SizedBox(height: 4),
                Text(widget.studioName,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: themeTextColor,
                  )),
              ],
            )),
          ]),
          const SizedBox(height: 28),
          ElevatedButton.icon(
            onPressed: onSavePdf,
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark
                  ? accentColor.withOpacity(0.85)
                  : const Color(0xFF0A4F3E),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.picture_as_pdf_rounded),
            label: const Text('Print / Save as PDF',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 40),
        ],
      ),
    ),
  );
}

class _TermsItem extends StatelessWidget {
  final int number;
  final String text;
  final Color textColor;
  final Color subtextColor;
  final Color accentColor;
  const _TermsItem({
    required this.number,
    required this.text,
    required this.textColor,
    required this.subtextColor,
    required this.accentColor,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 24, height: 24,
        margin: const EdgeInsets.only(right: 10, top: 1),
        decoration: BoxDecoration(
          color: accentColor.withOpacity(0.15),
          shape: BoxShape.circle,
        ),
        child: Center(child: Text('$number',
          style: TextStyle(
            color: accentColor,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ))),
      ),
      Expanded(child: Text(text,
        style: TextStyle(
          fontSize: 13,
          height: 1.5,
          color: subtextColor,
        ))),
    ]),
  );
}

// ─── Bottom Navigation ────────────────────────────────────────────────────────
class _BottomNav extends StatelessWidget {
  final int page;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  const _BottomNav({required this.page, this.onPrev, this.onNext});

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Container(
      height: 48,
      color: Colors.black,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        TextButton.icon(
          onPressed: onPrev,
          icon: const Icon(Icons.chevron_left_rounded, color: Colors.white70),
          label: const Text('Prev',
              style: TextStyle(color: Colors.white70)),
        ),
        Text(['1 / 3', '2 / 3', '3 / 3'][page],
          style: const TextStyle(color: Colors.white54, fontSize: 12)),
        TextButton.icon(
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right_rounded, color: Colors.white70),
          label: const Text('Next',
              style: TextStyle(color: Colors.white70)),
        ),
      ]),
    ),
  );
}

// ─── Default terms ─────────────────────────────────────────────────────────────
const _termsItems = [
  '50% advance payment is required to confirm the booking. The remaining balance must be cleared before the event date.',
  'Cancellation by the client within 7 days of the event will result in forfeiture of the advance. Cancellation more than 7 days prior may receive a partial refund at the studio\'s discretion.',
  'The studio retains the right to use final photographs for portfolio, website, and social media purposes unless a privacy agreement is signed.',
  'Edited photographs will be delivered within the agreed working days after the event. Rush delivery may be available at an additional charge.',
  'Raw unedited files are the exclusive property of the studio and will not be shared under any circumstances.',
  'The studio is not liable for loss or damage caused by circumstances beyond its control. In such cases, liability is limited to a refund of the advance paid.',
  'Any additional hours or services requested on the day of the event will be billed at the studio\'s current hourly rate.',
  'This quotation is valid for 30 days from the date of issue.',
];

// ─── Helpers ──────────────────────────────────────────────────────────────────
pw.Widget _pdfPriceRow(
  String label,
  String value,
  pw.Font labelFont,
  pw.Font valueFont,
  PdfColor labelColor,
  PdfColor valueColor, {
  required bool bold,
}) =>
    pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label,
          style: pw.TextStyle(
            font: labelFont,
            fontSize: bold ? 11 : 9,
            color: labelColor,
            letterSpacing: bold ? 0.5 : 0,
          )),
        pw.Text(value,
          style: pw.TextStyle(
            font: valueFont,
            fontSize: bold ? 13 : 9,
            color: valueColor,
          )),
      ],
    );

Color _hexToColor(String hex) {
  hex = hex.replaceAll('#', '');
  if (hex.length == 6) hex = 'FF$hex';
  return Color(int.parse(hex, radix: 16));
}

PdfColor _hexToPdfColor(String hex) {
  hex = hex.replaceAll('#', '');
  if (hex.length == 6) hex = 'FF$hex';
  final v = int.parse(hex, radix: 16);
  return PdfColor(
    ((v >> 16) & 0xFF) / 255.0,
    ((v >> 8) & 0xFF) / 255.0,
    (v & 0xFF) / 255.0,
  );
}