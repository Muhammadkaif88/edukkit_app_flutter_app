import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/core.dart';
import 'models/store_models.dart';
import 'controllers/store_controller.dart';

/// Dedicated Add / Edit Delivery Address Form Screen
class StoreAddEditAddressScreen extends StatefulWidget {
  final StoreAddress? address;

  const StoreAddEditAddressScreen({
    super.key,
    this.address,
  });

  bool get isEditing => address != null;

  @override
  State<StoreAddEditAddressScreen> createState() =>
      _StoreAddEditAddressScreenState();
}

class _StoreAddEditAddressScreenState extends State<StoreAddEditAddressScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _line1Controller;
  late TextEditingController _line2Controller;
  late TextEditingController _landmarkController;
  late TextEditingController _cityController;
  late TextEditingController _stateController;
  late TextEditingController _pinController;
  late TextEditingController _customLabelController;

  String _selectedType = 'Home';
  bool _isDefault = false;

  final List<String> _indianStates = [
    'Kerala',
    'Tamil Nadu',
    'Karnataka',
    'Maharashtra',
    'Delhi',
    'Telangana',
    'Andhra Pradesh',
    'Gujarat',
    'Rajasthan',
    'Uttar Pradesh',
    'West Bengal',
    'Madhya Pradesh',
    'Punjab',
    'Haryana',
    'Bihar',
    'Odisha',
    'Assam',
    'Goa',
  ];

  @override
  void initState() {
    super.initState();
    final addr = widget.address;
    _nameController = TextEditingController(text: addr?.fullName ?? 'Muhammed Kaif');
    _phoneController = TextEditingController(
        text: addr != null ? addr.phone.replaceAll('+91 ', '').replaceAll('+91', '').trim() : '9876543210');
    _line1Controller = TextEditingController(text: addr?.addressLine1 ?? '');
    _line2Controller = TextEditingController(text: addr?.addressLine2 ?? '');
    _landmarkController = TextEditingController(text: addr?.landmark ?? '');
    _cityController = TextEditingController(text: addr?.city ?? 'Pandikkad');
    _stateController = TextEditingController(text: addr?.state ?? 'Kerala');
    _pinController = TextEditingController(text: addr?.postalCode ?? '676521');
    _customLabelController =
        TextEditingController(text: addr?.customLabel ?? '');

    _selectedType = addr?.label ?? 'Home';
    _isDefault = addr?.isDefault ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _line1Controller.dispose();
    _line2Controller.dispose();
    _landmarkController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pinController.dispose();
    _customLabelController.dispose();
    super.dispose();
  }

  void _handleSave() {
    if (!_formKey.currentState!.validate()) return;

    final id = widget.isEditing
        ? widget.address!.id
        : 'addr_${DateTime.now().millisecondsSinceEpoch}';

    final cleanPhone = '+91 ${_phoneController.text.trim()}';

    final newAddr = StoreAddress(
      id: id,
      userId: 'current_user',
      label: _selectedType,
      customLabel: _selectedType == 'Other'
          ? _customLabelController.text.trim()
          : null,
      fullName: _nameController.text.trim(),
      phone: cleanPhone,
      addressLine1: _line1Controller.text.trim(),
      addressLine2: _line2Controller.text.trim().isNotEmpty
          ? _line2Controller.text.trim()
          : null,
      landmark: _landmarkController.text.trim().isNotEmpty
          ? _landmarkController.text.trim()
          : null,
      city: _cityController.text.trim(),
      state: _stateController.text.trim(),
      postalCode: _pinController.text.trim(),
      country: 'India',
      isDefault: _isDefault,
      updatedAt: DateTime.now(),
      createdAt: widget.address?.createdAt ?? DateTime.now(),
    );

    if (widget.isEditing) {
      StoreController.instance.updateAddress(newAddr);
    } else {
      StoreController.instance.addAddress(newAddr);
    }

    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              widget.isEditing
                  ? 'Address updated successfully ✓'
                  : 'New address added successfully ✓',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF5B50EC),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: context.surfaceBg,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: context.buttonIconColor,
            size: 20,
          ),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Text(
          widget.isEditing ? 'Edit Address' : 'Add New Address',
          style: GoogleFonts.plusJakartaSans(
            color: context.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── 1. Contact Details ──
                _buildSectionHeader(context, 'Contact Details', 'Who will receive this package?'),
                const SizedBox(height: 12),

                _buildInputField(
                  context: context,
                  controller: _nameController,
                  label: 'Full Name',
                  hint: 'e.g. Muhammed Kaif',
                  prefixIcon: Icons.person_outline_rounded,
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please enter your full name';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 14),

                _buildInputField(
                  context: context,
                  controller: _phoneController,
                  label: 'Phone Number',
                  hint: '10-digit mobile number',
                  prefixIcon: Icons.phone_outlined,
                  prefixText: '+91 ',
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please enter phone number';
                    }
                    if (val.trim().length < 10) {
                      return 'Enter a valid 10-digit phone number';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 22),

                // ── 2. Delivery Address Details ──
                _buildSectionHeader(context, 'Delivery Address', 'House / Building / Locality details'),
                const SizedBox(height: 12),

                _buildInputField(
                  context: context,
                  controller: _line1Controller,
                  label: 'House / Building / Street Address',
                  hint: 'Flat no, building name, street name',
                  prefixIcon: Icons.home_work_outlined,
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please enter house/building/street';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 14),

                _buildInputField(
                  context: context,
                  controller: _line2Controller,
                  label: 'Area / Locality / Sector (Optional)',
                  hint: 'Road name, area, colony',
                  prefixIcon: Icons.map_outlined,
                ),

                const SizedBox(height: 14),

                _buildInputField(
                  context: context,
                  controller: _landmarkController,
                  label: 'Landmark (Optional)',
                  hint: 'e.g. Near Town Masjid / Opp State Bank',
                  prefixIcon: Icons.assistant_navigation,
                ),

                const SizedBox(height: 14),

                // City & PIN Code Row
                Row(
                  children: [
                    Expanded(
                      child: _buildInputField(
                        context: context,
                        controller: _cityController,
                        label: 'City / Town',
                        hint: 'e.g. Pandikkad',
                        prefixIcon: Icons.location_city_rounded,
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Please enter city';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildInputField(
                        context: context,
                        controller: _pinController,
                        label: 'PIN Code',
                        hint: '6-digit PIN',
                        prefixIcon: Icons.pin_drop_outlined,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Enter PIN code';
                          }
                          if (val.trim().length != 6) {
                            return 'Enter valid 6-digit PIN';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // State Dropdown / Field
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'State',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: context.cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          dropdownColor: context.cardBg,
                          value: _indianStates.contains(_stateController.text)
                              ? _stateController.text
                              : 'Kerala',
                          isExpanded: true,
                          icon: Icon(Icons.keyboard_arrow_down_rounded,
                              color: context.textSecondary),
                          items: _indianStates.map((state) {
                            return DropdownMenuItem<String>(
                              value: state,
                              child: Text(
                                state,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: context.textPrimary,
                                ),
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _stateController.text = val;
                              });
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                // ── 3. Address Type ──
                _buildSectionHeader(context, 'Address Type', 'Save this address as'),
                const SizedBox(height: 10),

                Row(
                  children: ['Home', 'Work', 'Other'].map((type) {
                    final isSelected = _selectedType == type;
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: ChoiceChip(
                        label: Text(type),
                        selected: isSelected,
                        selectedColor: const Color(0xFF5D3AC8),
                        backgroundColor: isDark ? context.cardBg : Colors.white,
                        labelStyle: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          fontWeight:
                              isSelected ? FontWeight.w800 : FontWeight.w600,
                          color: isSelected
                              ? Colors.white
                              : context.textSecondary,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: isSelected
                                ? const Color(0xFF5D3AC8)
                                : context.borderColor,
                          ),
                        ),
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => _selectedType = type);
                          }
                        },
                      ),
                    );
                  }).toList(),
                ),

                if (_selectedType == 'Other') ...[
                  const SizedBox(height: 12),
                  _buildInputField(
                    context: context,
                    controller: _customLabelController,
                    label: 'Custom Label (e.g. Hostel, Robotics Lab, Parents)',
                    hint: 'e.g. Robotics Lab',
                    prefixIcon: Icons.label_outline_rounded,
                  ),
                ],

                const SizedBox(height: 20),

                // ── 4. Make Default Switch ──
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: context.cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDark ? context.surfaceSubtleBg : const Color(0xFFEEF2FF),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.star_rounded,
                            color: Color(0xFF5B50EC), size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Set as Default Delivery Address',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: context.textPrimary,
                              ),
                            ),
                            Text(
                              'Use this address automatically for all future orders',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11.5,
                                color: context.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _isDefault,
                        activeTrackColor: const Color(0xFF5B50EC),
                        activeThumbColor: Colors.white,
                        onChanged: (val) {
                          setState(() => _isDefault = val);
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // ── 5. Save Button ──
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _handleSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5B50EC),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      widget.isEditing ? 'Save Changes' : 'Save Address',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            color: context.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildInputField({
    required BuildContext context,
    required TextEditingController controller,
    required String label,
    required String hint,
    IconData? prefixIcon,
    String? prefixText,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          validator: validator,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: context.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: context.textSecondary,
            ),
            prefixIcon: prefixIcon != null
                ? Icon(prefixIcon, color: context.textSecondary, size: 20)
                : null,
            prefixText: prefixText,
            prefixStyle: GoogleFonts.plusJakartaSans(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: context.textPrimary,
            ),
            filled: true,
            fillColor: context.cardBg,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: context.borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: context.borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  const BorderSide(color: Color(0xFF5B50EC), width: 1.6),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  const BorderSide(color: Color(0xFFE11D48), width: 1.2),
            ),
          ),
        ),
      ],
    );
  }
}
