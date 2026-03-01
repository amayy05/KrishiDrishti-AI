class MarketItem {
  final String name;
  final String price; // e.g., "₹40 / kg"
  final String trend; // e.g., "⬆️ +5%"
  final bool isUp;    // true if price went up (for green color)

  MarketItem({
    required this.name,
    required this.price,
    required this.trend,
    required this.isUp,
  });
}