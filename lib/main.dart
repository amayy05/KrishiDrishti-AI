import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart'; // 🌍 GPS
import 'package:http/http.dart' as http; // ☁️ Internet
import 'package:supabase_flutter/supabase_flutter.dart'; // 🚀 SUPABASE IMPORT

import 'screens/scanner_screen.dart'; 
import 'screens/features_screen.dart';
import 'screens/login_screen.dart';

// 🚀 Make main() async to initialize Supabase
Future<void> main() async {
  // 1. Ensure Flutter is fully loaded before doing backend work
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Initialize Supabase with your Project URL and Key
  await Supabase.initialize(
    url: 'https://mbmlxcyqvjpwdomvfkae.supabase.co',
    anonKey: 'sb_publishable_D3CU5LQ5khgnbiTo15IAug_vuzpqdcT', // Double check if this is the anon key!
  );

  // 3. Run the app!
  runApp(const KrishiApp());
}

class KrishiApp extends StatelessWidget {
  const KrishiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B5E20)),
        textTheme: GoogleFonts.poppinsTextTheme(),
      ),
      home: const LoginScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool isHindi = false;
  
  // 🌤️ Weather Variables
  String _temp = "--";
  String _condition = "Loading...";
  String _location = "Locating...";
  bool _fetchingWeather = true;

  @override
  void initState() {
    super.initState();
    _getRealWeather(); // 🚀 Get weather as soon as app opens
  }

  // 🌍 FUNCTION: Get Real GPS & Weather (No API Key needed!)
  Future<void> _getRealWeather() async {
    try {
      // 1. Check Permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() { _location = "GPS Denied"; _condition = "Permission needed"; });
          return;
        }
      }

      // 2. Get User Location (Lat/Long)
      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.low);
      
      // 3. Call Open-Meteo API (Free, No Key)
      // We pass the exact lat/long to get local weather
      final url = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=${position.latitude}&longitude=${position.longitude}&current_weather=true'
      );
      
      final response = await http.get(url);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final double tempVal = data['current_weather']['temperature'];
        final int code = data['current_weather']['weathercode'];
        
        setState(() {
          _temp = "${tempVal.toStringAsFixed(0)}°C";
          _location = "Local Farm"; // We use generic name to save API calls
          _condition = _getWeatherCondition(code);
          _fetchingWeather = false;
        });
      }
    } catch (e) {
      print("Weather Error: $e");
      setState(() {
        _location = "Offline";
        _condition = "No Internet";
        _temp = "--";
      });
    }
  }

  // Helper: Convert Weather Code to Text
  String _getWeatherCondition(int code) {
    if (code == 0) return isHindi ? "साफ़" : "Clear Sky";
    if (code >= 1 && code <= 3) return isHindi ? "बादल" : "Partly Cloudy";
    if (code >= 45 && code <= 48) return isHindi ? "कोहरा" : "Foggy";
    if (code >= 51 && code <= 67) return isHindi ? "बारिश" : "Rainy";
    if (code >= 95) return isHindi ? "तूफान" : "Thunderstorm";
    return isHindi ? "सामान्य" : "Moderate";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🌿 Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 60, 20, 30),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1B5E20), Color(0xFF4CAF50)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isHindi ? "नमस्ते किसान! 🙏" : "Namaste, Farmer! 🙏", 
                            style: const TextStyle(color: Colors.white70, fontSize: 16)
                          ),
                          const Text("Krishi Drishti", style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            isHindi = !isHindi;
                            // Re-update weather text language
                            if (!_fetchingWeather && _condition != "Loading...") {
                               _getRealWeather(); 
                            }
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white24, 
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white, width: 1)
                          ),
                          child: Text(
                            isHindi ? "English" : "हिंदी", 
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
                          ),
                        ),
                      )
                    ],
                  ),
                  const SizedBox(height: 25),
                  
                  // ⛅ REAL WEATHER WIDGET
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isHindi ? "आज का मौसम" : "Today's Weather", 
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
                            ),
                            // The Real Temp!
                            Text(_temp, style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                            Text(
                              "$_condition • $_location", 
                              style: const TextStyle(color: Colors.white70)
                            ),
                          ],
                        ),
                        // Dynamic Icon based on condition
                        Icon(
                          _condition.contains("Rain") ? Icons.water_drop : (_condition.contains("Cloud") ? Icons.cloud : Icons.wb_sunny), 
                          size: 50, 
                          color: Colors.amber
                        ),
                      ],
                    ),
                  )
                ],
              ),
            ),

            const SizedBox(height: 20),

            // 🚀 Quick Actions
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isHindi ? "त्वरित कार्य" : "Quick Actions", 
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)
                  ),
                  const SizedBox(height: 15),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildFeatureCard(context, Icons.grass, isHindi ? "मेरी फसलें" : "My Crops", Colors.green, const MyCropsScreen()),
                      _buildFeatureCard(context, Icons.currency_rupee, isHindi ? "बाज़ार भाव" : "Market", Colors.orange, const MarketScreen()),
                      _buildFeatureCard(context, Icons.people, isHindi ? "समुदाय" : "Community", Colors.blue, const CommunityScreen()),
                      _buildFeatureCard(context, Icons.newspaper, isHindi ? "समाचार" : "News", Colors.purple, const NewsScreen()),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // 📸 Scanner
            Center(
              child: GestureDetector(
                onTap: () async {
                  final ImagePicker picker = ImagePicker();
                  final XFile? image = await picker.pickImage(source: ImageSource.camera);
                  if (image != null) {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => ScannerScreen(imagePath: image.path)));
                  }
                },
                child: Container(
                  width: MediaQuery.of(context).size.width * 0.9,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E7D32),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 5))],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.camera_alt, color: Colors.white, size: 30),
                      const SizedBox(width: 15),
                      Text(
                        isHindi ? "पौधा स्कैन करें" : "Scan Your Plant", 
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)
                      ),
                    ],
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.wifi_off, size: 16, color: Colors.grey),
                  const SizedBox(width: 5),
                  Text(
                    isHindi ? "बिना इंटरनेट काम करता है" : "Works Offline • Powered by AI", 
                    style: const TextStyle(color: Colors.grey)
                  ),
                ],
              )
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureCard(BuildContext context, IconData icon, String label, Color color, Widget targetScreen) {
    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (context) => targetScreen));
      },
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(15)),
            child: Icon(icon, color: color, size: 30),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}