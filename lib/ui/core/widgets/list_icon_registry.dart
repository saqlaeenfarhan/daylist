import 'package:flutter/material.dart';

class ListIconRegistry {
  const ListIconRegistry._();

  static const Map<String, IconData> icons = {
    'home': Icons.home_outlined,
    'work': Icons.work_outline_rounded,
    'list': Icons.format_list_bulleted_rounded,
    'shopping': Icons.shopping_bag_outlined,
    'fitness': Icons.fitness_center_rounded,
    'book': Icons.menu_book_rounded,
    'star': Icons.star_outline_rounded,
    'bolt': Icons.bolt_rounded,
    'heart': Icons.favorite_outline_rounded,
    'flight': Icons.flight_outlined,
    'code': Icons.code_rounded,
    'wallet': Icons.account_balance_wallet_outlined,
  };

  static const List<int> palette = [
    0xFF2F7CF6, // Calm blue
    0xFF8B5CF6, // Soft violet
    0xFF10B981, // Mint emerald
    0xFFF59E0B, // Warm amber
    0xFFEF4444, // Coral red
    0xFFEC4899, // Rose pink
    0xFF06B6D4, // Sky cyan
    0xFF64748B, // Cool slate
  ];

  static IconData iconFor(String key) {
    return icons[key] ?? Icons.format_list_bulleted_rounded;
  }
}
