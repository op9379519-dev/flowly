import 'package:material_ui/material_ui.dart';

class IconMapper {
  IconMapper._();

  static const Map<String, IconData> _map = {
    'coffee': Icons.coffee_rounded,
    'directions_car': Icons.directions_car_rounded,
    'receipt_long': Icons.receipt_long_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'dns': Icons.dns_rounded,
    'favorite': Icons.favorite_rounded,
    'home': Icons.home_rounded,
    'movie': Icons.movie_rounded,
    'category': Icons.category_rounded,
    'work': Icons.work_rounded,
    'laptop': Icons.laptop_mac_rounded,
    'payments': Icons.payments_rounded,
    'savings': Icons.savings_rounded,
    'trending_up': Icons.trending_up_rounded,
    'bolt': Icons.bolt_rounded,
    'fitness': Icons.fitness_center_rounded,
    'book': Icons.menu_book_rounded,
    'water': Icons.water_drop_rounded,
    'meditation': Icons.self_improvement_rounded,
    'code': Icons.code_rounded,
    'walk': Icons.directions_walk_rounded,
    'sleep': Icons.bedtime_rounded,
  };

  static IconData fromName(String? name) =>
      _map[name] ?? Icons.category_rounded;
}
