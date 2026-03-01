import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/news_article.dart';

class NewsService {
  // ✅ YOUR API KEY IS NOW HERE
  final String apiKey = "ec4b678124a544d48d5b4bdee8107323"; 

  Future<List<NewsArticle>> fetchAgriNews() async {
    // We search for news about "Agriculture India"
    final url = Uri.parse(
        "https://newsapi.org/v2/everything?q=agriculture+india&sortBy=publishedAt&apiKey=$apiKey");

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<dynamic> articlesJson = data['articles'];
        return articlesJson.map((json) => NewsArticle.fromJson(json)).toList();
      } else {
        throw Exception("Failed to load news");
      }
    } catch (e) {
      print("Error fetching news: $e");
      return []; // Return empty list so the app doesn't crash
    }
  }
}