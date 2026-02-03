import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class PlantIdentification {
  final String species;
  final String commonName;
  final double confidence;
  final String watering;
  final String light;
  final String soil;
  final int minWateringValue;
  final int maxWateringValue;

  PlantIdentification({
    required this.species,
    required this.commonName,
    required this.confidence,
    required this.watering,
    required this.light,
    required this.soil,
    required this.minWateringValue,
    required this.maxWateringValue,
  });

  factory PlantIdentification.fromJson(Map<String, dynamic> json) {
    final careTips = json['care_tips'] as Map<String, dynamic>;
    
    return PlantIdentification(
      species: json['species'] as String? ?? 'Unknown',
      commonName: json['common_name'] as String? ?? 'Unknown Plant',
      confidence: (json['confidence_estimate'] as num?)?.toDouble() ?? 0.0,
      watering: careTips['watering'] as String? ?? 'Water regularly',
      light: careTips['light'] as String? ?? 'Bright, indirect light',
      soil: careTips['soil'] as String? ?? 'Well-draining soil',
      minWateringValue: int.tryParse(careTips['min_watering_value']?.toString() ?? '30') ?? 30,
      maxWateringValue: int.tryParse(careTips['max_watering_value']?.toString() ?? '70') ?? 70,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'species': species,
      'commonName': commonName,
      'confidence': confidence,
      'watering': watering,
      'light': light,
      'soil': soil,
      'minWateringValue': minWateringValue,
      'maxWateringValue': maxWateringValue,
    };
  }
}

class GeminiService {
  final String apiKey;
  static const String _apiEndpoint = 
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';

  GeminiService({required this.apiKey});

  /// Factory constructor to create GeminiService with API key from .env
  factory GeminiService.fromEnv() {
    final apiKey = dotenv.env['GEMINI_API_KEY'];
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('GEMINI_API_KEY not found in .env file');
    }
    return GeminiService(apiKey: apiKey);
  }

  /// Identify plant from image file
  Future<PlantIdentification> identifyPlant(File imageFile) async {
    try {
      // Read and decode image
      final bytes = await imageFile.readAsBytes();
      final image = img.decodeImage(bytes);
      
      if (image == null) {
        throw Exception('Failed to decode image. Please try a different photo.');
      }

      // Resize to max 1024px while maintaining aspect ratio
      img.Image resized = image;
      if (image.width > 1024 || image.height > 1024) {
        if (image.width > image.height) {
          resized = img.copyResize(image, width: 1024);
        } else {
          resized = img.copyResize(image, height: 1024);
        }
      }

      // Encode as JPEG with good quality
      final resizedBytes = img.encodeJpg(resized, quality: 85);
      final base64Image = base64Encode(resizedBytes);

      // Prepare API request
      // ignore: prefer_const_declarations
      final prompt = '''
      You are a plant identification assistant.
      Analyze the image and respond ONLY with valid JSON (no markdown, no backticks):
      {
        "species": "<Latin name or best guess>",
        "common_name": "<English or German name>",
        "confidence_estimate": 0.0-1.0,
        "care_tips": {
          "watering": "Brief watering instructions",
          "light": "Light requirements",
          "soil": "Soil type needed",
          "min_watering_value": "25-40",
          "max_watering_value": "60-80"
        }
      }

      Guidelines:
      - min_watering_value: Moisture % when plant needs water (typically 25-40)
      - max_watering_value: Moisture % after watering (typically 60-80)
      - If unsure, use: "species": "unsure", "confidence_estimate": 0.0
      - Be concise but helpful
      - Values should be integers as strings
      ''';

      final requestBody = {
        'contents': [
          {
            'parts': [
              {'text': prompt},
              {
                'inline_data': {
                  'mime_type': 'image/jpeg',
                  'data': base64Image,
                }
              }
            ]
          }
        ],
        'generationConfig': {
          'temperature': 0.4,
          'topK': 32,
          'topP': 1,
          'maxOutputTokens': 1024,
        }
      };

      // Make API call with retry logic for 503 errors
      http.Response response;
      int maxRetries = 3;
      int retryCount = 0;
      
      while (true) {
        response = await http.post(
          Uri.parse('$_apiEndpoint?key=$apiKey'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(requestBody),
        );

        // If successful, break out of retry loop
        if (response.statusCode == 200) {
          break;
        }
        
        // If 503 (overloaded) and retries left, wait and retry
        if (response.statusCode == 503 && retryCount < maxRetries) {
          retryCount++;
          final waitSeconds = retryCount * 2; // 2s, 4s, 6s
          print('⚠️ Gemini API overloaded. Retry $retryCount/$maxRetries in ${waitSeconds}s...');
          await Future.delayed(Duration(seconds: waitSeconds));
          continue;
        }
        
        // If 429 (rate limit), give user-friendly error
        if (response.statusCode == 429) {
          throw Exception(
            'Rate limit reached. Please wait a few minutes before trying again. '
            'The free Gemini API has limits on requests per minute.'
          );
        }
        
        // Other errors or max retries reached
        throw Exception(
          'Gemini API error: ${response.statusCode} - ${response.body}',
        );
      }

      // Parse response
      final responseData = jsonDecode(response.body);
      final candidates = responseData['candidates'] as List;
      
      if (candidates.isEmpty) {
        throw Exception('No response from Gemini API');
      }

      final content = candidates[0]['content'];
      final parts = content['parts'] as List;
      final text = parts[0]['text'] as String;

      // Clean response (remove markdown if present)
      String cleanedText = text.trim();
      if (cleanedText.startsWith('```json')) {
        cleanedText = cleanedText
            .replaceFirst('```json', '')
            .replaceFirst('```', '')
            .trim();
      } else if (cleanedText.startsWith('```')) {
        cleanedText = cleanedText
            .replaceFirst('```', '')
            .replaceFirst('```', '')
            .trim();
      }

      // Parse JSON
      final plantData = jsonDecode(cleanedText) as Map<String, dynamic>;
      
      // Validate response
      if (plantData['species'] == 'unsure' || 
          (plantData['confidence_estimate'] as num) < 0.3) {
        throw Exception(
          'Unable to identify plant with confidence. Please try a clearer photo.',
        );
      }

      return PlantIdentification.fromJson(plantData);
    } catch (e) {
      print('Gemini API Error: $e');
      rethrow;
    }
  }

  Future<bool> testConnection() async {
    try {
      final response = await http.get(
        Uri.parse('$_apiEndpoint?key=$apiKey'),
      );
      return response.statusCode == 400; // 400 = valid key but missing body
    } catch (e) {
      print('API Test Error: $e');
      return false;
    }
  }
}