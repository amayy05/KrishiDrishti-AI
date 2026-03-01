import 'dart:io';
import 'package:flutter/material.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;
import 'package:flutter/services.dart' show rootBundle;

class ScannerScreen extends StatefulWidget {
  final String imagePath;
  const ScannerScreen({super.key, required this.imagePath});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  String _result = "Analyzing...";
  double _confidence = 0.0;
  String _solution = "";
  bool _isLoading = true;
  bool _isUnsure = false; // "Not a Plant" flag

  @override
  void initState() {
    super.initState();
    _runSmartAnalysis();
  }

  // 🌿 THE GREEN GUARD: Checks if the image is actually a plant
  bool _isLikelyPlant(img.Image image) {
    int greenPixels = 0;
    int totalChecked = 0;
    
    // Check every 10th pixel (for speed)
    for (int y = 0; y < image.height; y += 10) {
      for (int x = 0; x < image.width; x += 10) {
        var pixel = image.getPixel(x, y);
        totalChecked++;
        
        // Logic: Is Green component significantly stronger than Red and Blue?
        // (Plants are dominantly green)
        if (pixel.g > pixel.r + 20 && pixel.g > pixel.b + 20) {
          greenPixels++;
        }
      }
    }
    
    // If < 5% of the image is green, it's probably a wall, person, or laptop.
    double greenPercentage = (greenPixels / totalChecked) * 100;
    print("🌿 Green Pixel Percentage: ${greenPercentage.toStringAsFixed(2)}%");
    
    return greenPercentage > 2.0; // Threshold: Needs at least 2% green
  }

  // 🏥 THE PHARMACY DATABASE 🏥
  String _getCure(String diseaseName) {
    String name = diseaseName.toLowerCase().replaceAll("_", " ");

    if (name.contains("healthy")) {
       return "✅ Plant is Healthy!\n\n• Maintain current watering schedule.\n• Ensure 6-8 hours of sunlight.";
    }
    if (name.contains("early blight")) {
      return "⚠️ Early Blight Detected\n\n• ✂️ Prune: Remove infected lower leaves.\n• 💧 Water: Water soil only (keep leaves dry).\n• 💊 Medicine: Spray Copper fungicide.";
    }
    if (name.contains("late blight")) {
      return "⚠️ Late Blight (Severe)\n\n• ✂️ Action: Remove entire plant if severe.\n• 💊 Medicine: Apply Metalaxyl fungicide immediately.";
    }
    if (name.contains("rust")) {
      return "⚠️ Common Rust\n\n• 💊 Medicine: Apply Sulfur powder.\n• 🌬️ Tip: Increase spacing between plants for airflow.";
    }

    // Default Fallback
    return "⚠️ Disease Detected: $name\n\n• Isolate this plant.\n• Visit local Krishi Kendra for details.";
  }

  Future<void> _runSmartAnalysis() async {
    try {
      final imageFile = File(widget.imagePath);
      final image = img.decodeImage(imageFile.readAsBytesSync())!;
      
      // 🛑 STEP 1: Run "Green Guard" Check
      // If it's not green, stop immediately. Don't even bother the AI.
      if (!_isLikelyPlant(image)) {
        setState(() {
          _result = "Not a Plant";
          _solution = "No significant plant matter detected.\n\nPlease scan a GREEN leaf closer to the camera.";
          _confidence = 0.0;
          _isUnsure = true;
          _isLoading = false;
        });
        return;
      }

      // 🚀 STEP 2: If it IS Green, Run the AI
      final interpreter = await Interpreter.fromAsset('assets/plant_disease_model.tflite');
      final labelsData = await rootBundle.loadString('assets/labels.txt');
      List<String> labels = labelsData.split('\n').where((l) => l.trim().isNotEmpty).toList();
      if(labels.length > 3) labels = labels.sublist(0, 3);

      final resized = img.copyResize(image, width: 224, height: 224);

      // Normalization: 0.0 to 1.0 (Since your leaf test gave 0.99, this works!)
      var input = List.generate(1, (i) => List.generate(224, (y) => List.generate(224, (x) {
        var pixel = resized.getPixel(x, y);
        return [pixel.r / 255.0, pixel.g / 255.0, pixel.b / 255.0];
      })));

      var output = List.filled(1 * 3, 0.0).reshape([1, 3]);
      interpreter.run(input, output);

      // Get Best Result
      double maxScore = -999.0;
      int maxIndex = 0;
      for (int i = 0; i < 3; i++) {
        if (output[0][i] > maxScore) {
          maxScore = output[0][i];
          maxIndex = i;
        }
      }

      String rawLabel = labels[maxIndex];
      String cleanLabel = rawLabel.replaceAll("_", " ");

      setState(() {
        _result = cleanLabel;
        _solution = _getCure(rawLabel);
        _confidence = (maxScore * 100).clamp(0, 100);
        _isUnsure = false;
        _isLoading = false;
      });
      
      interpreter.close();

    } catch (e) {
      setState(() { _result = "Error"; _solution = "$e"; _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300.0,
            floating: false,
            pinned: true,
            backgroundColor: const Color(0xFF1B5E20),
            flexibleSpace: FlexibleSpaceBar(
              title: const Text("Analysis Result", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              background: Image.file(File(widget.imagePath), fit: BoxFit.cover),
            ),
          ),
          
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                children: [
                  _isLoading 
                  ? const SizedBox(height: 100, child: Center(child: CircularProgressIndicator()))
                  : Column(
                      children: [
                        // Result Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.2), blurRadius: 10)],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text("DETECTED ISSUE", style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 5),
                              Text(_result, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _isUnsure ? Colors.orange : Colors.black87)),
                              const SizedBox(height: 10),
                              
                              if (!_isUnsure)
                              LinearProgressIndicator(
                                value: _confidence / 100,
                                backgroundColor: Colors.grey[200],
                                color: Colors.green,
                                minHeight: 8,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ],
                          ),
                        ),
                        
                        const SizedBox(height: 20),

                        // Cure Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: _isUnsure ? Colors.orange.shade50 : Colors.green.shade50,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _isUnsure ? Colors.orange.shade200 : Colors.green.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(_isUnsure ? Icons.warning_amber : Icons.medical_services, color: _isUnsure ? Colors.orange : Colors.green),
                                  const SizedBox(width: 10),
                                  Text(_isUnsure ? "Note" : "Recommended Cure", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _isUnsure ? Colors.orange : Colors.green)),
                                ],
                              ),
                              const Divider(height: 30),
                              Text(_solution, style: const TextStyle(fontSize: 16, height: 1.6, color: Colors.black87)),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}