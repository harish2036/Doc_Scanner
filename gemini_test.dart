import 'package:google_generative_ai/google_generative_ai.dart';

void main() async {
  // Test Gemini API with the provided key
  const apiKey = 'AIzaSyA5PXCVKT7-R87lgzP4_cCnq1OwmzeQ1j4';

  try {
    print('🔄 Testing Gemini API connection...');
    final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: apiKey);
    final response = await model.generateContent([Content.text('Say "Hello, Gemini is working!" in exactly those words.')]);

    if (response.text != null && response.text!.contains('Hello, Gemini is working!')) {
      print('✅ SUCCESS: Gemini API is working correctly!');
      print('📝 Response: ${response.text}');
    } else {
      print('❌ FAILURE: Gemini API responded unexpectedly');
      print('📝 Actual Response: ${response.text}');
    }
  } catch (e) {
    print('❌ FAILURE: Gemini API test failed');
    print('🔍 Error: $e');
  }
}
