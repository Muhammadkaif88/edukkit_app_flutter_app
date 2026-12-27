import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../store/controllers/store_controller.dart';
import '../store/models/store_models.dart';
import '../store/store_category_products_screen.dart';

/// Available icon choices for admin category creation
const List<Map<String, dynamic>> kCategoryIconChoices = [
  {'name': 'Learning Book', 'icon': Icons.menu_book_rounded},
  {'name': 'School / Academy', 'icon': Icons.school_rounded},
  {'name': 'Puzzle / DIY', 'icon': Icons.extension_rounded},
  {'name': 'Science / Lab', 'icon': Icons.science_rounded},
  {'name': 'Biotech / Flask', 'icon': Icons.biotech_rounded},
  {'name': 'Robot Toy', 'icon': Icons.smart_toy_rounded},
  {'name': 'Robotic Arm', 'icon': Icons.precision_manufacturing_rounded},
  {'name': 'Circuit / Microchip', 'icon': Icons.developer_board_rounded},
  {'name': 'CPU / Memory', 'icon': Icons.memory_rounded},
  {'name': 'Wi-Fi / IoT', 'icon': Icons.wifi_rounded},
  {'name': 'Router / Gateway', 'icon': Icons.router_rounded},
  {'name': 'Sensors / Radar', 'icon': Icons.sensors_rounded},
  {'name': 'Radar Probe', 'icon': Icons.radar_rounded},
  {'name': 'Motor / Gear', 'icon': Icons.settings_suggest_rounded},
  {'name': 'Tune / Settings', 'icon': Icons.tune_rounded},
  {'name': 'Module Grid', 'icon': Icons.view_module_rounded},
  {'name': 'Grid View', 'icon': Icons.grid_view_rounded},
  {'name': 'Electrical / Resistor', 'icon': Icons.electrical_services_rounded},
  {'name': 'Power / Bolt', 'icon': Icons.bolt_rounded},
  {'name': 'Tools / Wrench', 'icon': Icons.build_rounded},
  {'name': 'Toolbox', 'icon': Icons.home_repair_service_rounded},
  {'name': '3D Box / Spatial', 'icon': Icons.view_in_ar_rounded},
  {'name': 'Printer / Extruder', 'icon': Icons.print_rounded},
  {'name': 'Drone / Flying', 'icon': Icons.flight_takeoff_rounded},
  {'name': 'Camera / Vision', 'icon': Icons.videocam_rounded},
  {'name': 'Battery / Power', 'icon': Icons.battery_charging_full_rounded},
];

/// Available color palette choices for category styling
const List<Map<String, Color>> kCategoryColorChoices = [
  {'color': Color(0xFF4F46E5), 'bgColor': Color(0xFFEEF2FF)}, // Indigo
  {'color': Color(0xFFE11D48), 'bgColor': Color(0xFFFFE4E6)}, // Rose Red
  {'color': Color(0xFF0284C7), 'bgColor': Color(0xFFE0F2FE)}, // Sky Blue
  {'color': Color(0xFF7C3AED), 'bgColor': Color(0xFFF3F0FF)}, // Purple
  {'color': Color(0xFF2563EB), 'bgColor': Color(0xFFEFF6FF)}, // Blue
  {'color': Color(0xFF9333EA), 'bgColor': Color(0xFFFAF5FF)}, // Deep Purple
  {'color': Color(0xFF0D9488), 'bgColor': Color(0xFFF0FDFA)}, // Teal
  {'color': Color(0xFF059669), 'bgColor': Color(0xFFECFDF5)}, // Emerald
  {'color': Color(0xFFEA580C), 'bgColor': Color(0xFFFFF7ED)}, // Orange
  {'color': Color(0xFFD97706), 'bgColor': Color(0xFFFEF3C7)}, // Amber
  {'color': Color(0xFF0891B2), 'bgColor': Color(0xFFECFEFF)}, // Cyan
  {'color': Color(0xFF475569), 'bgColor': Color(0xFFF1F5F9)}, // Slate
  {'color': Color(0xFF6366F1), 'bgColor': Color(0xFFEEF2FF)}, // Violet
  {'color': Color(0xFFDB2777), 'bgColor': Color(0xFFFDF2F8)}, // Pink
];

/// Admin Screen to Manage Store Categories (Add, Edit, Reorder, Cancel/Delete)
class ManageStoreCategoriesScreen extends StatefulWidget {
  const ManageStoreCategoriesScreen({super.key});

  @override
  State<ManageStoreCategoriesScreen> createState() =>
      _ManageStoreCategoriesScreenState();
}

class _ManageStoreCategoriesScreenState
    extends State<ManageStoreCategoriesScreen> {
  final _controller = StoreController.instance;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final categories = _controller.categories;

        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            elevation: 0,
            backgroundColor: const Color(0xFF5D3AC8),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Manage Store Categories',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '${categories.length} Categories (${_controller.activeCategories.length} Active)',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    color: Colors.white70,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            actions: [
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white),
                onSelected: (value) {
                  if (value == 'reset') {
                    _showResetConfirmDialog();
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'reset',
                    child: Row(
                      children: [
                        Icon(Icons.restart_alt_rounded,
                            color: Color(0xFFE11D48), size: 20),
                        SizedBox(width: 10),
                        Text('Reset to 13 Defaults'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: categories.isEmpty
              ? _buildEmptyState()
              : ReorderableListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  itemCount: categories.length,
                  onReorder: (oldIndex, newIndex) {
                    _controller.reorderCategories(oldIndex, newIndex);
                  },
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    return _buildCategoryItemTile(cat, index);
                  },
                ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddOrEditCategoryBottomSheet(),
            backgroundColor: const Color(0xFF5D3AC8),
            elevation: 4,
            icon: const Icon(Icons.add_rounded, color: Colors.white, size: 24),
            label: Text(
              'Add Category',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: Colors.white,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF2FF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.category_outlined,
                size: 54,
                color: Color(0xFF5D3AC8),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No Categories Found',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create a new category or restore the default 13 first-class categories.',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => _controller.resetCategoriesToDefault(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5D3AC8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              icon: const Icon(Icons.restore_rounded, color: Colors.white),
              label: const Text(
                'Restore 13 Default Categories',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryItemTile(StoreCategory cat, int index) {
    return Container(
      key: ValueKey(cat.id),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: cat.isActive
              ? const Color(0xFFE2E8F0)
              : const Color(0xFFCBD5E1).withValues(alpha: 0.5),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            // Preview category in Store
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => StoreCategoryProductsScreen(category: cat),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Drag Handle
                ReorderableDragStartListener(
                  index: index,
                  child: const Padding(
                    padding: EdgeInsets.only(right: 10),
                    child: Icon(
                      Icons.drag_indicator_rounded,
                      color: Color(0xFF94A3B8),
                      size: 22,
                    ),
                  ),
                ),

                // Category 3D-styled Icon
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: cat.bgColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: cat.color.withValues(alpha: 0.2),
                      width: 1.0,
                    ),
                  ),
                  child: Icon(
                    cat.icon,
                    color: cat.color,
                    size: 22,
                  ),
                ),

                const SizedBox(width: 12),

                // Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              cat.name,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: cat.isActive
                                    ? const Color(0xFF0F172A)
                                    : const Color(0xFF94A3B8),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: cat.isActive
                                  ? const Color(0xFFECFDF5)
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              cat.isActive ? 'ACTIVE' : 'DISABLED',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: cat.isActive
                                    ? const Color(0xFF059669)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        cat.description.isNotEmpty
                            ? cat.description
                            : 'No description provided',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'ID: ${cat.id} • ${cat.productCount} Products',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 6),

                // Action Menu (Edit, Toggle, Delete)
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: Color(0xFF64748B)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onSelected: (action) {
                    if (action == 'edit') {
                      _showAddOrEditCategoryBottomSheet(existingCategory: cat);
                    } else if (action == 'toggle') {
                      _controller.toggleCategoryStatus(cat.id);
                    } else if (action == 'delete') {
                      _showDeleteConfirmDialog(cat);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined,
                              color: Color(0xFF2563EB), size: 18),
                          SizedBox(width: 8),
                          Text('Edit Category'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'toggle',
                      child: Row(
                        children: [
                          Icon(
                            cat.isActive
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: const Color(0xFFD97706),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(cat.isActive ? 'Disable' : 'Enable'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded,
                              color: Color(0xFFE11D48), size: 18),
                          SizedBox(width: 8),
                          Text('Cancel / Delete',
                              style: TextStyle(color: Color(0xFFE11D48))),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Bottom Sheet to Add a New Category or Edit an Existing One
  void _showAddOrEditCategoryBottomSheet({StoreCategory? existingCategory}) {
    final isEditing = existingCategory != null;
    final nameController =
        TextEditingController(text: existingCategory?.name ?? '');
    final idController = TextEditingController(text: existingCategory?.id ?? '');
    final descController =
        TextEditingController(text: existingCategory?.description ?? '');

    IconData selectedIcon =
        existingCategory?.icon ?? Icons.category_rounded;
    Color selectedColor =
        existingCategory?.color ?? const Color(0xFF4F46E5);
    Color selectedBgColor =
        existingCategory?.bgColor ?? const Color(0xFFEEF2FF);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.88,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  // Handle Bar & Header
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Color(0xFFF1F5F9)),
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFCBD5E1),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isEditing ? 'Edit Category' : 'Create New Category',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.close_rounded),
                              color: const Color(0xFF64748B),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Scrollable Form
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Live Card Preview
                          Text(
                            'LIVE PREVIEW',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF64748B),
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFF1F5F9),
                                width: 1.2,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x06000000),
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: selectedBgColor,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: selectedColor.withValues(alpha: 0.2),
                                    ),
                                  ),
                                  child: Icon(
                                    selectedIcon,
                                    color: selectedColor,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      nameController.text.isNotEmpty
                                          ? nameController.text
                                          : 'Category Name',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF0F172A),
                                      ),
                                    ),
                                    Text(
                                      '0 items',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF94A3B8),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Category Name
                          Text(
                            'Category Name *',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: nameController,
                            onChanged: (_) => setSheetState(() {}),
                            decoration: InputDecoration(
                              hintText: 'e.g. Drones & UAVs, AI Chips, Wearables',
                              hintStyle: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                color: const Color(0xFF94A3B8),
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                    color: Color(0xFFE2E8F0)),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                    color: Color(0xFFE2E8F0)),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                    color: Color(0xFF5D3AC8), width: 1.5),
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Category Unique ID (Slug)
                          if (!isEditing) ...[
                            Text(
                              'Category ID / Slug *',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: idController,
                              decoration: InputDecoration(
                                hintText: 'e.g. drones, wearables, ai_kits',
                                hintStyle: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  color: const Color(0xFF94A3B8),
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF8FAFC),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                      color: Color(0xFFE2E8F0)),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Description
                          Text(
                            'Description',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: descController,
                            maxLines: 2,
                            decoration: InputDecoration(
                              hintText:
                                  'Short description of hardware and tools in this category.',
                              hintStyle: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                color: const Color(0xFF94A3B8),
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                    color: Color(0xFFE2E8F0)),
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Select Icon
                          Text(
                            'Select 3D / Category Icon',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: kCategoryIconChoices.map((choice) {
                              final isSelected = selectedIcon == choice['icon'];
                              return InkWell(
                                onTap: () {
                                  setSheetState(() {
                                    selectedIcon = choice['icon'] as IconData;
                                  });
                                },
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFF5D3AC8)
                                        : const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSelected
                                          ? const Color(0xFF5D3AC8)
                                          : Colors.transparent,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Icon(
                                    choice['icon'] as IconData,
                                    color: isSelected
                                        ? Colors.white
                                        : const Color(0xFF475569),
                                    size: 20,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),

                          const SizedBox(height: 20),

                          // Select Color Palette
                          Text(
                            'Select Color Theme',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: kCategoryColorChoices.map((palette) {
                              final color = palette['color']!;
                              final bgColor = palette['bgColor']!;
                              final isSelected = selectedColor == color;

                              return InkWell(
                                onTap: () {
                                  setSheetState(() {
                                    selectedColor = color;
                                    selectedBgColor = bgColor;
                                  });
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.black
                                          : Colors.transparent,
                                      width: 2.5,
                                    ),
                                    boxShadow: [
                                      if (isSelected)
                                        BoxShadow(
                                          color: color.withValues(alpha: 0.4),
                                          blurRadius: 6,
                                          spreadRadius: 2,
                                        ),
                                    ],
                                  ),
                                  child: isSelected
                                      ? const Icon(Icons.check,
                                          color: Colors.white, size: 18)
                                      : null,
                                ),
                              );
                            }).toList(),
                          ),

                          const SizedBox(height: 30),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Save Action
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: Color(0xFFF1F5F9)),
                      ),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () {
                          final name = nameController.text.trim();
                          if (name.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter category name'),
                                backgroundColor: Color(0xFFE11D48),
                              ),
                            );
                            return;
                          }

                          final id = isEditing
                              ? existingCategory.id
                              : (idController.text.trim().isNotEmpty
                                  ? idController.text
                                      .trim()
                                      .toLowerCase()
                                      .replaceAll(' ', '_')
                                  : name.toLowerCase().replaceAll(' ', '_'));

                          final cat = StoreCategory(
                            id: id,
                            name: name,
                            icon: selectedIcon,
                            color: selectedColor,
                            bgColor: selectedBgColor,
                            productCount: existingCategory?.productCount ?? 0,
                            description: descController.text.trim(),
                            isActive: existingCategory?.isActive ?? true,
                          );

                          if (isEditing) {
                            _controller.updateCategory(cat);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Category "$name" updated!'),
                                backgroundColor: const Color(0xFF059669),
                              ),
                            );
                          } else {
                            _controller.addCategory(cat);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Category "$name" created!'),
                                backgroundColor: const Color(0xFF059669),
                              ),
                            );
                          }

                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5D3AC8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          isEditing ? 'Save Changes' : 'Create Category',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// Delete / Cancel Confirmation Dialog
  void _showDeleteConfirmDialog(StoreCategory cat) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              const Icon(Icons.warning_amber_rounded,
                  color: Color(0xFFE11D48), size: 28),
              const SizedBox(width: 8),
              const Text('Delete Category?'),
            ],
          ),
          content: Text(
            'Are you sure you want to cancel and delete "${cat.name}" from the store?',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13.5,
              color: const Color(0xFF475569),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                _controller.deleteCategory(cat.id);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Category "${cat.name}" deleted.'),
                    backgroundColor: const Color(0xFFE11D48),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE11D48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Reset to 13 Default Categories Confirmation
  void _showResetConfirmDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Reset All Categories?'),
          content: const Text(
            'This will restore the standard 13 first-class categories (Courses, DIY Kits, School Projects, Robotics, Electronics, IoT, Boards, Sensors, Motors, Modules, Components, Tools, 3D Printing).',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                _controller.resetCategoriesToDefault();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Restored 13 default categories!'),
                    backgroundColor: Color(0xFF5D3AC8),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5D3AC8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Reset to Default',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }
}
