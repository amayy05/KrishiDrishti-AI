import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart'; // Camera tool
import 'package:supabase_flutter/supabase_flutter.dart'; // 🚀 Supabase replaces Firebase!
import 'package:url_launcher/url_launcher.dart'; // To open links

// Your existing imports

import '../services/news_service.dart'; 
import '../models/news_article.dart';  
import '../services/market_service.dart';
import '../models/market_item.dart'; 

// ==========================================
// 🌾 1. MY CROPS SCREEN (NOW SUPABASE CONNECTED! 🚀)
// ==========================================
class MyCropsScreen extends StatefulWidget {
  const MyCropsScreen({super.key});

  @override
  State<MyCropsScreen> createState() => _MyCropsScreenState();
}

class _MyCropsScreenState extends State<MyCropsScreen> {
  // 📡 This connects to the live Supabase database stream
  final _cropsStream = Supabase.instance.client.from('crops').stream(primaryKey: ['id']);

  File? _selectedImage;
  bool _isUploading = false;

  // 📸 Function to Take Photo
  Future<void> _pickImage() async {
    final returnedImage = await ImagePicker().pickImage(source: ImageSource.camera);
    if (returnedImage == null) return;
    setState(() {
      _selectedImage = File(returnedImage.path);
    });
  }

  // ☁️ Function to Upload to Supabase
  Future<void> _uploadAndSaveCrop(String name, String status) async {
    if (_selectedImage == null) return;

    setState(() { _isUploading = true; });

    try {
      final supabase = Supabase.instance.client;
      final String fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';

      // A. Upload Image to Storage Bucket
      await supabase.storage.from('crop_images').upload(fileName, _selectedImage!);

      // B. Get the Public URL of the uploaded image
      final String imageUrl = supabase.storage.from('crop_images').getPublicUrl(fileName);

      // C. Save Text Data + Image Link to Database Table
      await supabase.from('crops').insert({
        'name': name,
        'status': status,
        'date': "${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}",
        'imageUrl': imageUrl,
      });

      // D. Reset Dialog and show Success!
      if (mounted) {
        Navigator.pop(context);
        setState(() { _selectedImage = null; _isUploading = false; });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Saved to Database! 🚀")));
      }
    } catch (e) {
      print("Upload Error: $e");
      setState(() { _isUploading = false; });
      if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  // ➕ The "Add Crop" Dialog
  void _showAddCropDialog() {
    String newName = "";
    String newStatus = "Healthy ✅";

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("Add New Crop"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    decoration: const InputDecoration(labelText: "Crop Name (e.g., Tomato)"),
                    onChanged: (value) => newName = value,
                  ),
                  const SizedBox(height: 10),
                  // Camera Button or Image Preview
                  _selectedImage == null
                      ? ElevatedButton.icon(
                          onPressed: () async {
                            await _pickImage();
                            setDialogState(() {}); // Refresh dialog
                          },
                          icon: const Icon(Icons.camera_alt),
                          label: const Text("Take Photo"),
                        )
                      : Image.file(_selectedImage!, height: 120, fit: BoxFit.cover),
                ],
              ),
              actions: [
                _isUploading
                    ? const CircularProgressIndicator()
                    : ElevatedButton(
                        onPressed: () {
                          if (newName.isNotEmpty && _selectedImage != null) {
                            _uploadAndSaveCrop(newName, newStatus);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Please enter a name and take a photo!"))
                            );
                          }
                        },
                        child: const Text("Save"),
                      ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("My Cloud Crops ☁️"), backgroundColor: Colors.green),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _cropsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text("Something went wrong"));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("No crops yet. Tap + to add one!"));
          }

          final crops = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: crops.length,
            itemBuilder: (context, index) {
              final data = crops[index];
              return Card(
                elevation: 4,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(10),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      data['imageUrl'], 
                      width: 60, 
                      height: 60, 
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image),
                    ),
                  ),
                  title: Text(data['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  subtitle: Text("Planted: ${data['date']}"),
                  trailing: Text(data['status'], style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddCropDialog,
        backgroundColor: Colors.green,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}

// ==========================================
// 💰 2. MARKET PRICES SCREEN 
// ==========================================
class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key});

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  final MarketService _marketService = MarketService();
  late Future<List<MarketItem>> _marketFuture;

  @override
  void initState() {
    super.initState();
    _loadPrices();
  }

  void _loadPrices() {
    setState(() {
      _marketFuture = _marketService.fetchMarketPrices();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Live Mandi Prices"), 
        backgroundColor: Colors.orange,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadPrices,
          )
        ],
      ),
      body: FutureBuilder<List<MarketItem>>(
        future: _marketFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.orange));
          } else if (snapshot.hasError) {
            return const Center(child: Text("Error loading prices"));
          }

          final items = snapshot.data!;

          return ListView.separated(
            padding: const EdgeInsets.all(15),
            itemCount: items.length,
            separatorBuilder: (ctx, i) => const Divider(),
            itemBuilder: (context, index) {
              final item = items[index];
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                leading: CircleAvatar(
                  backgroundColor: Colors.orange.shade100,
                  child: Text(item.name[0], style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange)),
                ),
                title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      item.price, 
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)
                    ),
                    Text(
                      item.trend, 
                      style: TextStyle(
                        fontSize: 12, 
                        fontWeight: FontWeight.bold, 
                        color: item.isUp ? Colors.green : Colors.red
                      )
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class MarketTile extends StatelessWidget {
  final String item, price, trend;
  const MarketTile({super.key, required this.item, required this.price, required this.trend});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(item, style: const TextStyle(fontWeight: FontWeight.bold)),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(price, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green)),
          Text(trend, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}

// ==========================================
// 💬 3. COMMUNITY SCREEN
// ==========================================
class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Farmer Community"), backgroundColor: Colors.blue),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const ListTile(
            leading: CircleAvatar(child: Text("R")),
            title: Text("Ramesh Kumar"),
            subtitle: Text("Can anyone suggest good fertilizer for Wheat?"),
            trailing: Text("2m ago"),
          ),
          const Divider(),
          const ListTile(
            leading: CircleAvatar(child: Text("S")),
            title: Text("Suresh Patel"),
            subtitle: Text("Heavy rains expected in Pune tomorrow. Stay alert!"),
            trailing: Text("1h ago"),
          ),
          const Divider(),
          Container(
            padding: const EdgeInsets.all(15),
            color: Colors.blue.withOpacity(0.1),
            child: const Center(child: Text("Join 2,400+ Farmers online!")),
          )
        ],
      ),
    );
  }
}

// ==========================================
// 📰 4. NEWS SCREEN
// ==========================================
class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  late Future<List<NewsArticle>> _newsFuture;

  @override
  void initState() {
    super.initState();
    _newsFuture = NewsService().fetchAgriNews();
  }

  Future<void> _launchUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
       debugPrint('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Agri News"), backgroundColor: Colors.purple),
      body: FutureBuilder<List<NewsArticle>>(
        future: _newsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } 
          else if (snapshot.hasError) {
            return Center(child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text("Error loading news. Check your internet.\n\nDetails: ${snapshot.error}"),
            ));
          } 
          else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("No news found."));
          }

          final articles = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: articles.length,
            itemBuilder: (context, index) {
              final article = articles[index];
              return Card(
                elevation: 3,
                margin: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: InkWell(
                  onTap: () => _launchUrl(article.url),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (article.urlToImage.isNotEmpty)
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                          child: Image.network(
                            article.urlToImage,
                            height: 180,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (ctx, err, stack) => const SizedBox.shrink(),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              article.title,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              article.description,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.grey[700]),
                            ),
                            const SizedBox(height: 10),
                            const Row(
                              children: [
                                Text("Read Full Story", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                                Icon(Icons.arrow_forward, size: 16, color: Colors.blue)
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}