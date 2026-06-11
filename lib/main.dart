
import 'package:flutter/foundation.dart'; // Required for kIsWeb
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'core/services/supabase_service.dart';
import 'core/services/background_upload_service.dart';
import 'core/services/fcm_service.dart';
import 'app.dart';

void main() async {
  try {
    debugPrint('🚀 --- APP INIT START ---');
    WidgetsFlutterBinding.ensureInitialized();

    // 1. URL FIX: Removes '#' from web links (e.g., /#/gallery becomes /gallery)
    usePathUrlStrategy();

    String supabaseUrl = '';
    String supabaseKey = '';

    if (kIsWeb) {
      debugPrint('🌐 Web detected: Using direct initialization');
      
      // 🔴 ACTION REQUIRED: Paste your actual Supabase details here
      supabaseUrl = 'https://tosjqzcwqhsevibvvpqp.supabase.co'; 
      supabaseKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InRvc2pxemN3cWhzZXZpYnZ2cHFwIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzYxNDQyMzQsImV4cCI6MjA5MTcyMDIzNH0.Bp8gmaXrFC78yai3hNl43QKjJM_x_rhT0w-vu2LYTXw'; 
      
    } else {
      debugPrint('📱 Mobile detected: Loading .env file');
      // Load env vars from local file for Android/iOS
      await dotenv.load(fileName: '.env');
      supabaseUrl = dotenv.env['SUPABASE_URL'] ?? '';
      supabaseKey = dotenv.env['SUPABASE_ANON_KEY'] ?? '';
    }

    // Safety check to prevent the null-check error
    if (supabaseUrl.isEmpty || supabaseKey.isEmpty) {
      throw "Supabase configuration is missing (URL or Key is empty)!";
    }

    // Init Hive (offline cache + upload queue)
    await Hive.initFlutter();
    debugPrint('✅ Hive initialized');

    // Init Supabase with the variables extracted above
    await SupabaseService.initialize(
      url: supabaseUrl,
      anonKey: supabaseKey,
    );
    debugPrint('✅ Supabase initialized');

    // 2. PREVENT WEB CRASH: Only initialize Mobile-only services
    if (!kIsWeb) {
      try {
        await BackgroundUploadService.initialize();
        debugPrint('✅ BackgroundUploadService initialized');
        
        await FCMService.initialize();
        debugPrint('✅ FCM initialized successfully');
      } catch (e) {
        debugPrint('⚠️ Mobile services skipped/failed: $e');
      }
    } else {
      debugPrint('✅ Web environment detected. Skipping mobile background services.');
    }

    debugPrint('🚀 --- APP INIT COMPLETE. Launching App ---');
    runApp(const ProviderScope(child: App()));
    
  } catch (e, stacktrace) {
    debugPrint('❌ CRITICAL INIT ERROR: $e');
    debugPrint(stacktrace.toString());
    
    // 3. UI ERROR FALLBACK: Shows you the error on the screen instead of a white wall
    runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 48),
                const SizedBox(height: 16),
                const Text(
                  'Initialization Failed',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(
                  e.toString(),
                  style: const TextStyle(color: Colors.red, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    ));
  }
}