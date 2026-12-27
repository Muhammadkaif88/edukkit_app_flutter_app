import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/core.dart';
import 'models/store_models.dart';
import 'controllers/store_controller.dart';
import 'widgets/store_product_card.dart';

/// Dedicated Store Search Screen
class StoreSearchScreen extends StatefulWidget {
  const StoreSearchScreen({super.key});

  @override
  State<StoreSearchScreen> createState() => _StoreSearchScreenState();
}

class _StoreSearchScreenState extends State<StoreSearchScreen> {
  final TextEditingController _ctrl = TextEditingController();
  String _query = '';

  final List<String> _recentSearches = [
    'Arduino UNO',
    'ESP32',
    'Ultrasonic Sensor',
    'Robot Chassis',
  ];

  final List<String> _popularTags = [
    'Arduino UNO',
    'ESP32 Dev Board',
    'HC-SR04',
    'Servo SG90',
    'DIY Kits',
    'Li-ion 18650',
    'Motors & Drivers',
  ];

  List<StoreProduct> get _results {
    if (_query.trim().isEmpty) return [];
    final all = StoreController.instance.products;
    return all.where((p) {
      final q = _query.toLowerCase();
      return p.name.toLowerCase().contains(q) ||
          p.categoryName.toLowerCase().contains(q) ||
          p.description.toLowerCase().contains(q) ||
          p.brand.toLowerCase().contains(q);
    }).toList();
  }

  void _onTagTap(String tag) {
    _ctrl.text = tag;
    setState(() {
      _query = tag;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final results = _results;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.surfaceBg,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: context.buttonIconColor,
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Container(
          height: 42,
          decoration: BoxDecoration(
            color: isDark ? context.surfaceSubtleBg : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.borderColor),
          ),
          child: TextField(
            controller: _ctrl,
            autofocus: true,
            onChanged: (val) => setState(() => _query = val),
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: context.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Search products, kits, sensors...',
              hintStyle: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: context.textSecondary,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 20,
                color: context.textSecondary,
              ),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.clear_rounded, size: 18, color: context.textSecondary),
                      onPressed: () {
                        _ctrl.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),
      ),
      body: _query.isEmpty
          ? SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Recent Searches
                  if (_recentSearches.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Recent Searches',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: context.textPrimary,
                          ),
                        ),
                        InkWell(
                          onTap: () => setState(() => _recentSearches.clear()),
                          child: Text(
                            'Clear',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: context.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _recentSearches.map((tag) {
                        return ActionChip(
                          avatar: Icon(Icons.history_rounded,
                              size: 14, color: context.textSecondary),
                          label: Text(tag),
                          backgroundColor: context.cardBg,
                          side: BorderSide(color: context.borderColor),
                          labelStyle: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: context.textPrimary,
                          ),
                          onPressed: () => _onTagTap(tag),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Popular Searches
                  Text(
                    'Popular Searches 🔥',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _popularTags.map((tag) {
                      return ActionChip(
                        avatar: const Icon(Icons.trending_up_rounded,
                            size: 14, color: Color(0xFF5B50EC)),
                        label: Text(tag),
                        backgroundColor: isDark ? const Color(0xFF2E1065).withValues(alpha: 0.5) : const Color(0xFFF3F0FF),
                        side: BorderSide(color: isDark ? const Color(0xFF4C1D95) : const Color(0xFFDDD6FE)),
                        labelStyle: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF5B50EC),
                        ),
                        onPressed: () => _onTagTap(tag),
                      );
                    }).toList(),
                  ),
                ],
              ),
            )
          : results.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.search_off_rounded,
                        size: 56,
                        color: context.textSecondary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No products found for "$_query"',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: context.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Try searching by category, brand or product name.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  physics: const BouncingScrollPhysics(),
                  itemCount: results.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.58,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemBuilder: (context, index) {
                    return StoreProductCard(
                      product: results[index],
                    );
                  },
                ),
    );
  }
}

