class CropItem {
  final String name;      // e.g. "Tomato"
  final String status;    // e.g. "Healthy"
  final String date;      // e.g. "12 Oct 2025"
  final String imagePath; // Asset path for the icon (optional, we can default it)

  CropItem({
    required this.name,
    required this.status,
    required this.date,
    this.imagePath = 'assets/plant_icon.png', // Default icon
  });
}