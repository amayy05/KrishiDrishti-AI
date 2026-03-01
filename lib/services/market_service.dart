import 'dart:math';
import '../models/market_item.dart';

class MarketService {
  // This simulates a network delay (like a real API)
  Future<List<MarketItem>> fetchMarketPrices() async {
    await Future.delayed(const Duration(seconds: 1)); // Fake loading time

    // We generate random changes so it looks "Live" every time you refresh
    final random = Random();

    // Base prices for items
    final List<Map<String, dynamic>> baseItems = [
      {"name": "Tomato (Local)", "base": 40},
      {"name": "Potato (Indore)", "base": 25},
      {"name": "Onion (Nashik)", "base": 60},
      {"name": "Wheat (Sharbati)", "base": 32},
      {"name": "Rice (Basmati)", "base": 90},
      {"name": "Fertilizer (DAP)", "base": 1350},
    ];

    return baseItems.map((item) {
      // 1. Randomize price slightly (e.g., +/- 5 rupees)
      int fluctuation = random.nextInt(10) - 5; 
      int currentPrice = item['base'] + fluctuation;

      // 2. Calculate trend
      bool isUp = fluctuation >= 0;
      String sign = isUp ? "+" : "";
      String trendIcon = isUp ? "⬆️" : "⬇️";
      
      return MarketItem(
        name: item['name'],
        price: "₹$currentPrice / kg",
        trend: "$trendIcon $sign${fluctuation}%",
        isUp: isUp,
      );
    }).toList();
  }
}