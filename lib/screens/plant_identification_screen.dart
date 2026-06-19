import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_database/firebase_database.dart';
import '../services/gemini_services.dart';
import '../models/plant_device.dart';
import '../config.dart';
import '../mock/mock_data.dart';
import '../theme.dart';

class PlantIdentificationScreen extends StatefulWidget {
  final String deviceId;
  final String sensorId;
  final String currentDeviceName;

  const PlantIdentificationScreen({
    Key? key,
    required this.deviceId,
    required this.sensorId,
    required this.currentDeviceName,
  }) : super(key: key);

  @override
  State<PlantIdentificationScreen> createState() =>
      _PlantIdentificationScreenState();
}

class _PlantIdentificationScreenState
    extends State<PlantIdentificationScreen> {
  final ImagePicker _picker = ImagePicker();
  final _formKey = GlobalKey<FormState>();
  
  // Controllers for manual entry
  final _commonNameController = TextEditingController();
  final _speciesController = TextEditingController();
  final _wateringController = TextEditingController();
  final _lightController = TextEditingController();
  final _soilController = TextEditingController();
  final _minThresholdController = TextEditingController(text: '30');
  final _maxThresholdController = TextEditingController(text: '70');

  File? _selectedImage;
  bool _isIdentifying = false;
  bool _showManualEntry = false;
  PlantIdentification? _identifiedPlant;

  @override
  void dispose() {
    _commonNameController.dispose();
    _speciesController.dispose();
    _wateringController.dispose();
    _lightController.dispose();
    _soilController.dispose();
    _minThresholdController.dispose();
    _maxThresholdController.dispose();
    super.dispose();
  }

  Future<void> _takePicture() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (photo != null) {
        if (!mounted) return;
        setState(() {
          _selectedImage = File(photo.path);
          _identifiedPlant = null;
        });
      }
    } catch (e) {
      if (!mounted) return;
      _showError('Failed to take picture: $e');
    }
  }

  Future<void> _selectFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (image != null) {
        if (!mounted) return;
        setState(() {
          _selectedImage = File(image.path);
          _identifiedPlant = null;
        });
      }
    } catch (e) {
      if (!mounted) return;
      _showError('Failed to select image: $e');
    }
  }

  Future<void> _identifyPlant() async {
    if (_selectedImage == null) return;

    if (!mounted) return;
    setState(() => _isIdentifying = true);

    try {
      final geminiService = GeminiService.fromEnv();
      final identification = await geminiService.identifyPlant(_selectedImage!);

      if (!mounted) return;
      setState(() {
        _identifiedPlant = identification;
        _isIdentifying = false;

        // Pre-fill form with identified data
        _commonNameController.text = identification.commonName;
        _speciesController.text = identification.species;
        _wateringController.text = identification.watering;
        _lightController.text = identification.light;
        _soilController.text = identification.soil;
        _minThresholdController.text = identification.minWateringValue.toString();
        _maxThresholdController.text = identification.maxWateringValue.toString();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isIdentifying = false);
      
      // Check if it's a rate limit error
      String errorMessage = 'Failed to identify plant: $e';
      Duration duration = const Duration(seconds: 4);
      
      if (e.toString().contains('Rate limit') || e.toString().contains('429')) {
        errorMessage = '⏱️ Rate limit reached! Please wait a few minutes before trying again. '
                      'Tip: You can enter plant info manually using the button below.';
        duration = const Duration(seconds: 8);
      }
      
      _showError(errorMessage, duration: duration);
    }
  }

  Future<void> _saveToFirebase() async {
    if (!_formKey.currentState!.validate()) return;

    if (kMockMode) {
      MockData.updateNested(
          widget.deviceId, ['sensors', widget.sensorId, 'plantInfo'], {
        'identified': true,
        'identificationMethod':
            _identifiedPlant != null ? 'gemini_api' : 'manual',
        'commonName': _commonNameController.text.trim(),
        'species': _speciesController.text.trim(),
        'watering': _wateringController.text.trim(),
        'light': _lightController.text.trim(),
        'soil': _soilController.text.trim(),
        'minMoistureThreshold': int.parse(_minThresholdController.text),
        'maxMoistureThreshold': int.parse(_maxThresholdController.text),
        'autoWateringEnabled': false,
      });
      MockData.updateSensor(
          widget.deviceId, widget.sensorId, 'name', _commonNameController.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Plant information saved!'),
            backgroundColor: AppColors.good,
          ),
        );
        Navigator.pop(context, true);
      }
      return;
    }

    try {
      final plantInfo = PlantInfo(
        identified: true,
        identificationMethod: _identifiedPlant != null ? 'gemini_api' : 'manual',
        species: _speciesController.text.trim(),
        commonName: _commonNameController.text.trim(),
        watering: _wateringController.text.trim(),
        light: _lightController.text.trim(),
        soil: _soilController.text.trim(),
        minMoistureThreshold: int.parse(_minThresholdController.text),
        maxMoistureThreshold: int.parse(_maxThresholdController.text),
        identifiedAt: DateTime.now(),
        thresholdsVersion: DateTime.now().millisecondsSinceEpoch, // Timestamp for ESP32
      );

      final ref = FirebaseDatabase.instance
          .ref('devices/${widget.deviceId}/sensors/${widget.sensorId}');

      await ref.update({
        'plantInfo': plantInfo.toMap(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Plant information saved!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      _showError('Failed to save: $e');
    }
  }

  void _showError(String message, {Duration duration = const Duration(seconds: 4)}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: duration,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Identify Plant'),
        actions: [
          if (_identifiedPlant != null || _showManualEntry)
            TextButton(
              onPressed: _saveToFirebase,
              child: const Text(
                'Save',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Device Info Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Device: ${widget.deviceId}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Current Name: ${widget.currentDeviceName}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Camera Options
            if (_selectedImage == null && !_showManualEntry) ...[
              Text(
                'How would you like to identify your plant?',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // Take Photo Button
              ElevatedButton.icon(
                onPressed: _takePicture,
                icon: const Icon(Icons.camera_alt, size: 32),
                label: const Text(
                  'Take Photo',
                  style: TextStyle(fontSize: 18),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(20),
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 16),

              // Select from Gallery Button
              ElevatedButton.icon(
                onPressed: _selectFromGallery,
                icon: const Icon(Icons.photo_library, size: 32),
                label: const Text(
                  'Choose from Gallery',
                  style: TextStyle(fontSize: 18),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(20),
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 16),

              // Manual Entry Button
              OutlinedButton.icon(
                onPressed: () => setState(() => _showManualEntry = true),
                icon: const Icon(Icons.edit, size: 32),
                label: const Text(
                  'Enter Manually',
                  style: TextStyle(fontSize: 18),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.all(20),
                ),
              ),
            ],

            // Image Preview & Identification
            if (_selectedImage != null) ...[
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    Image.file(
                      _selectedImage!,
                      height: 300,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                    if (_isIdentifying)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Column(
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 8),
                            Text('Identifying plant...'),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (!_isIdentifying && _identifiedPlant == null)
                ElevatedButton.icon(
                  onPressed: _identifyPlant,
                  icon: const Icon(Icons.science),
                  label: const Text('Identify with AI'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                  ),
                ),

              if (_identifiedPlant != null) ...[
                Card(
                  color: Colors.green.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.check_circle, color: Colors.green),
                            const SizedBox(width: 8),
                            Text(
                              'Plant Identified!',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: Colors.green.shade900,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Confidence: ${(_identifiedPlant!.confidence * 100).toStringAsFixed(0)}%',
                          style: TextStyle(color: Colors.green.shade700),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => setState(() {
                        _selectedImage = null;
                        _identifiedPlant = null;
                      }),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retake'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => setState(() => _showManualEntry = true),
                      icon: const Icon(Icons.edit),
                      label: const Text('Edit'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],

            // Manual Entry Form
            if (_showManualEntry || _identifiedPlant != null)
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Plant Information',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _commonNameController,
                      decoration: const InputDecoration(
                        labelText: 'Common Name *',
                        hintText: 'e.g., Monstera',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.local_florist),
                      ),
                      validator: (value) =>
                          value?.isEmpty ?? true ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _speciesController,
                      decoration: const InputDecoration(
                        labelText: 'Species (Optional)',
                        hintText: 'e.g., Monstera deliciosa',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.science),
                      ),
                    ),
                    const SizedBox(height: 24),

                    Text(
                      'Care Instructions',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _wateringController,
                      decoration: const InputDecoration(
                        labelText: 'Watering *',
                        hintText: 'How often to water',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.water_drop),
                      ),
                      maxLines: 2,
                      validator: (value) =>
                          value?.isEmpty ?? true ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _lightController,
                      decoration: const InputDecoration(
                        labelText: 'Light Requirements *',
                        hintText: 'Light conditions needed',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.wb_sunny),
                      ),
                      maxLines: 2,
                      validator: (value) =>
                          value?.isEmpty ?? true ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _soilController,
                      decoration: const InputDecoration(
                        labelText: 'Soil Type *',
                        hintText: 'Preferred soil',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.grass),
                      ),
                      maxLines: 2,
                      validator: (value) =>
                          value?.isEmpty ?? true ? 'Required' : null,
                    ),
                    const SizedBox(height: 24),

                    Text(
                      'Moisture Thresholds',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Set when the plant needs water and when it\'s well watered',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _minThresholdController,
                            decoration: const InputDecoration(
                              labelText: 'Min %',
                              hintText: '25-40',
                              border: OutlineInputBorder(),
                              suffixText: '%',
                            ),
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              final val = int.tryParse(value ?? '');
                              if (val == null || val < 0 || val > 100) {
                                return '0-100';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextFormField(
                            controller: _maxThresholdController,
                            decoration: const InputDecoration(
                              labelText: 'Max %',
                              hintText: '60-80',
                              border: OutlineInputBorder(),
                              suffixText: '%',
                            ),
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              final val = int.tryParse(value ?? '');
                              if (val == null || val < 0 || val > 100) {
                                return '0-100';
                              }
                              final min = int.tryParse(_minThresholdController.text);
                              if (min != null && val <= min) {
                                return '> min';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),

                    ElevatedButton.icon(
                      onPressed: _saveToFirebase,
                      icon: const Icon(Icons.save),
                      label: const Text('Save Plant Information'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                        minimumSize: const Size(double.infinity, 50),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}