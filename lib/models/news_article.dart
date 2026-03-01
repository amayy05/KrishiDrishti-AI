class NewsArticle {
  final String title;
  final String description;
  final String url;
  final String urlToImage;
  final String source;

  NewsArticle({
    required this.title,
    required this.description,
    required this.url,
    required this.urlToImage,
    required this.source,
  });

  factory NewsArticle.fromJson(Map<String, dynamic> json) {
    return NewsArticle(
      title: json['title'] ?? 'No Title',
      description: json['description'] ?? 'Click to read more...',
      url: json['url'] ?? '',
      // If no image, show a generic nature placeholder
      urlToImage: json['urlToImage'] ?? 'https://images.unsplash.com/photo-1500937386664-56d1dfef3854?w=500', 
      source: json['source']['name'] ?? 'News',
    );
  }
}