import 'package:flutter/material.dart';

class SearchSection extends StatelessWidget {
  final Animation<double> fadeAnimation;
  final TextEditingController searchController;
  final Function(String) onChanged;
  final VoidCallback? onOpenAdvancedSearch;
  final VoidCallback? onSubmitted;

  const SearchSection({
    super.key,
    required this.fadeAnimation,
    required this.searchController,
    required this.onChanged,
    this.onOpenAdvancedSearch,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: fadeAnimation,
      builder: (context, child) {
        return Opacity(
          opacity: fadeAnimation.value,
          child: child,
        );
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 12, 20, 22),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: TextField(
          controller: searchController,
          readOnly: onOpenAdvancedSearch != null,
          onTap: onOpenAdvancedSearch,
          textInputAction: TextInputAction.search,
          onSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
          decoration: InputDecoration(
            hintText: 'Search products, brands…',
            hintStyle: TextStyle(
              color: Colors.grey[500],
              fontSize: 15,
              fontWeight: FontWeight.w400,
            ),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: Colors.grey[500],
              size: 24,
            ),
            suffixIcon: onOpenAdvancedSearch == null
                ? null
                : IconButton(
                    tooltip: 'Advanced search',
                    icon: Icon(
                      Icons.tune_rounded,
                      color: Colors.grey[600],
                      size: 22,
                    ),
                    onPressed: onOpenAdvancedSearch,
                  ),
            border: InputBorder.none,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 4, vertical: 16),
          ),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: Color(0xFF1F2937),
          ),
          onChanged: onOpenAdvancedSearch == null ? onChanged : null,
        ),
      ),
    );
  }
}
