import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Icons for the language-neutral category keys sent by the server.
const _icons = <String, IconData>{
  'general_knowledge': Icons.lightbulb_outline,
  'books': Icons.menu_book,
  'film': Icons.movie_outlined,
  'music': Icons.music_note,
  'musicals_theatre': Icons.theater_comedy,
  'television': Icons.tv,
  'video_games': Icons.sports_esports,
  'board_games': Icons.casino_outlined,
  'comics': Icons.auto_stories,
  'anime_manga': Icons.animation,
  'cartoons': Icons.draw_outlined,
  'science_nature': Icons.science_outlined,
  'computers': Icons.computer,
  'mathematics': Icons.functions,
  'gadgets': Icons.memory,
  'mythology': Icons.bolt,
  'sports': Icons.sports_soccer,
  'geography': Icons.public,
  'history': Icons.history_edu,
  'politics': Icons.account_balance,
  'art': Icons.palette_outlined,
  'celebrities': Icons.star_outline,
  'animals': Icons.pets,
  'vehicles': Icons.directions_car_outlined,
};

IconData categoryIcon(String key) => _icons[key] ?? Icons.help_outline;

/// Category icon in a brass tinted circle.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.categoryKey, this.size = 40});

  final String categoryKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: p.brass.withValues(alpha: 0.18)),
      child: Icon(categoryIcon(categoryKey), size: size * 0.55, color: p.brassText),
    );
  }
}
