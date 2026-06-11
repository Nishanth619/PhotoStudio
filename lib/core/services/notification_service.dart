import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

enum NotificationType {
  galleryShared,
  selectionComplete,
  galleryViewed,
  uploadComplete,
}

class NotificationService {
  NotificationService._(); // Private constructor

  static const String _studioName = 'Photo Studio'; // Change to your brand name

  /// Called when you share a gallery with a client
  static Future<void> sendGallerySharedNotification({
    required String clientName,
    required String clientPhone,
    required String clientEmail,
    required String projectName,
    required String shareLink,
    required String sharePin,
  }) async {
    
    final String message = "Hi $clientName,\n\n"
        "Your gallery '$projectName' is ready! 📸\n\n"
        "View photos here: $shareLink\n"
        "Your Access PIN: $sharePin\n\n"
        "Enjoy!";

    // 1. Send Automated Email via SendGrid
    if (clientEmail.isNotEmpty) {
      await _sendEmailViaResend(
        toEmail: clientEmail,
        subject: 'Your Photos are Ready! 📸',
        bodyText: message,
      );
    }

    // 2. Pop open WhatsApp for you to send the text
    if (clientPhone.isNotEmpty) {
      await _openWhatsApp(clientPhone, message);
    }
  }

  /// Called when the client finishes selecting photos
  static Future<void> sendSelectionCompleteNotification({
    required String photographerPhone,
    required String photographerEmail,
    required String clientName,
    required String projectName,
    required int selectedCount,
    required int importantCount,
  }) async {
    
    final String message = "Client Update 🔔\n\n"
        "$clientName has finished their selections for '$projectName'.\n"
        "Selected: $selectedCount\n"
        "Important: $importantCount";

    // 1. Send yourself an email notification
    if (photographerEmail.isNotEmpty) {
      await _sendEmailViaResend(
        toEmail: photographerEmail,
        subject: 'Selections Complete: $projectName',
        bodyText: message,
      );
    }

    // 2. Optional: Pop open WhatsApp to message yourself as a reminder
    if (photographerPhone.isNotEmpty) {
      await _openWhatsApp(photographerPhone, message);
    }
  }

  // ─── INTERNAL HELPERS ──────────────────────────────────────────────────

  static Future<void> _sendEmailViaResend({
    required String toEmail,
    required String subject,
    required String bodyText,
  }) async {
    final apiKey = dotenv.env['RESEND_API_KEY'];
    final domain = dotenv.env['APP_DOMAIN'] ?? 'nexaaradhya.site';

    if (apiKey == null || apiKey.isEmpty) {
      print('⚠️ RESEND_API_KEY not set in .env. Email skipped.');
      return;
    }

    final fromEmail = '$_studioName <studio@$domain>';

    final url = Uri.parse('https://api.resend.com/emails');
    final response = await http.post(
      url,
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        "from": fromEmail,
        "to": [toEmail],
        "subject": subject,
        "text": bodyText,
      }),
    );

    if (response.statusCode >= 400) {
      print('Resend Error: ${response.statusCode} - ${response.body}');
      throw Exception('Resend Error: ${response.body}');
    }
  }

  static Future<void> _openWhatsApp(String phone, String message) async {
    // Clean the phone number (remove spaces, dashes, etc.)
    final String cleanPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final String encodedMessage = Uri.encodeComponent(message);
    
    // Create the wa.me link
    final Uri url = Uri.parse('https://wa.me/$cleanPhone?text=$encodedMessage');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      print('⚠️ Could not open WhatsApp. Make sure it is installed.');
    }
  }
}