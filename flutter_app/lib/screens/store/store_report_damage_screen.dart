import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import '../../core/core.dart';
import 'models/store_models.dart';
import 'controllers/store_controller.dart';
import 'store_claims_tracker_screen.dart';

/// Dedicated Screen to Report a Damaged Store Item
class StoreReportDamageScreen extends StatefulWidget {
  final StoreOrder? prefilledOrder;
  final StoreProduct? prefilledProduct;

  const StoreReportDamageScreen({
    super.key,
    this.prefilledOrder,
    this.prefilledProduct,
  });

  @override
  State<StoreReportDamageScreen> createState() =>
      _StoreReportDamageScreenState();
}

class _StoreReportDamageScreenState extends State<StoreReportDamageScreen> {
  final _formKey = GlobalKey<FormState>();
  final _orderController = TextEditingController();
  final _productController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  StoreOrder? _selectedOrder;
  String? _selectedProductName;

  // Video state
  XFile? _pickedVideo;
  int? _videoSizeBytes;
  bool _isUploadingVideo = false;
  double _uploadProgress = 0.0;
  bool _videoUploaded = false;
  VideoPlayerController? _videoPlayerController;
  bool _isVideoInitialized = false;

  // Photos state
  final List<XFile> _pickedPhotos = [];

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.prefilledOrder != null) {
      _selectedOrder = widget.prefilledOrder;
      _orderController.text = widget.prefilledOrder!.id;
      if (widget.prefilledProduct != null) {
        _selectedProductName = widget.prefilledProduct!.name;
        _productController.text = widget.prefilledProduct!.name;
      } else if (widget.prefilledOrder!.items.isNotEmpty) {
        _selectedProductName =
            widget.prefilledOrder!.items.first.product.name;
        _productController.text = _selectedProductName!;
      }
    }
  }

  @override
  void dispose() {
    _orderController.dispose();
    _productController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    _videoPlayerController?.dispose();
    super.dispose();
  }

  // ── Pick Video ──
  Future<void> _pickVideo(ImageSource source) async {
    final policy = StoreController.instance.policyConfig;
    try {
      final picked = await _picker.pickVideo(
        source: source,
        maxDuration: const Duration(minutes: 5),
      );

      if (picked != null) {
        final ext = picked.path.split('.').last.toLowerCase();
        if (!policy.acceptedVideoFormats.contains(ext) && ext != 'mp4' && ext != 'mov') {
          if (mounted) {
            _showErrorSnackBar(
                'Unsupported video format. Please upload MP4 or MOV.');
          }
          return;
        }

        final file = File(picked.path);
        final sizeBytes = await file.length();
        final maxSizeBytes = policy.maxVideoUploadSizeMb * 1024 * 1024;

        if (sizeBytes > maxSizeBytes) {
          if (mounted) {
            _showErrorSnackBar(
                'Video file exceeds maximum size limit of ${policy.maxVideoUploadSizeMb}MB.');
          }
          return;
        }

        setState(() {
          _pickedVideo = picked;
          _videoSizeBytes = sizeBytes;
          _isUploadingVideo = true;
          _uploadProgress = 0.0;
        });

        // Simulate seamless chunk upload progress
        for (int i = 1; i <= 10; i++) {
          await Future.delayed(const Duration(milliseconds: 120));
          if (mounted) {
            setState(() {
              _uploadProgress = i / 10.0;
            });
          }
        }

        // Initialize inline video player
        _videoPlayerController?.dispose();
        _videoPlayerController = VideoPlayerController.file(File(picked.path));
        await _videoPlayerController!.initialize();

        if (mounted) {
          setState(() {
            _isUploadingVideo = false;
            _videoUploaded = true;
            _isVideoInitialized = true;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isUploadingVideo = false;
        });
        _showErrorSnackBar('Failed to select video: $e');
      }
    }
  }

  void _removeVideo() {
    _videoPlayerController?.dispose();
    setState(() {
      _pickedVideo = null;
      _videoSizeBytes = null;
      _videoUploaded = false;
      _isVideoInitialized = false;
      _videoPlayerController = null;
    });
  }

  // ── Pick Photos ──
  Future<void> _pickPhotos() async {
    try {
      final picked = await _picker.pickMultiImage(imageQuality: 85);
      if (picked.isNotEmpty) {
        setState(() {
          _pickedPhotos.addAll(picked);
        });
      }
    } catch (e) {
      if (mounted) {
        _showErrorSnackBar('Failed to select photos: $e');
      }
    }
  }

  void _removePhoto(int index) {
    setState(() {
      _pickedPhotos.removeAt(index);
    });
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.plusJakartaSans()),
        backgroundColor: const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ── Submit Damage Report ──
  void _submitReport() {
    if (!_formKey.currentState!.validate()) return;

    if (_pickedVideo == null && _pickedPhotos.isEmpty) {
      _showErrorSnackBar(
          'Please attach your unboxing video or product damage photos.');
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final orderId = _orderController.text.trim();
    final productName = _productController.text.trim();
    final description = _descriptionController.text.trim();
    final notes = _notesController.text.trim();

    final claim = StoreController.instance.submitDamageClaim(
      orderId: orderId,
      productName: productName,
      damageDescription: description,
      videoPath: _pickedVideo?.path,
      videoName: _pickedVideo?.name,
      videoSizeBytes: _videoSizeBytes,
      photoPaths: _pickedPhotos.map((p) => p.path).toList(),
      additionalNotes: notes.isNotEmpty ? notes : null,
    );

    setState(() {
      _isSubmitting = false;
    });

    _showSubmittedDialog(claim);
  }

  void _showSubmittedDialog(StoreDamageClaim claim) {
    final isDark = context.isDarkMode;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: context.surfaceBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0x30D97706) : const Color(0xFFFEF3C7),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.inventory_2_rounded,
                    color: Color(0xFFD97706),
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Damage Report Submitted',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: claim.status.bgColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Claim ID: ${claim.id} • ${claim.status.label}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: claim.status.color,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Our support team will review your order, photos and unboxing video and contact you with the next steps.',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  color: context.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx); // Close dialog
                    Navigator.pop(context); // Close form
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const StoreClaimsTrackerScreen(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5B50EC),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Track Claim Status',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                child: Text(
                  'Back to Store',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: context.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final policy = StoreController.instance.policyConfig;
    final orders = StoreController.instance.orders;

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
        title: Text(
          'Report a Damaged Item',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: context.textPrimary,
            letterSpacing: -0.2,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top Highlight Notice ──
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0x30EA580C) : const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? const Color(0x60EA580C) : const Color(0xFFFED7AA),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFEA580C),
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Individual Claim Review',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: isDark ? const Color(0xFFFED7AA) : const Color(0xFF9A3412),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Eligible damaged-item claims will be reviewed by Edukkit Support and resolved according to the applicable policy.',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              color: isDark ? const Color(0xFFFDBA74) : const Color(0xFFC2410C),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // ── 1. Order Number ──
              _buildFieldLabel('Order Number *'),
              if (orders.isNotEmpty && widget.prefilledOrder == null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: context.cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<StoreOrder>(
                      dropdownColor: context.surfaceBg,
                      isExpanded: true,
                      hint: Text(
                        'Select from your recent orders',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          color: context.textSecondary,
                        ),
                      ),
                      value: _selectedOrder,
                      items: orders.map((order) {
                        return DropdownMenuItem<StoreOrder>(
                          value: order,
                          child: Text(
                            '${order.id} (${order.items.length} items • ₹${order.total.toInt()})',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: context.textPrimary,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (order) {
                        if (order != null) {
                          setState(() {
                            _selectedOrder = order;
                            _orderController.text = order.id;
                            if (order.items.isNotEmpty) {
                              _selectedProductName =
                                  order.items.first.product.name;
                              _productController.text = _selectedProductName!;
                            }
                          });
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              TextFormField(
                controller: _orderController,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary,
                ),
                decoration: _inputDecoration(
                  hintText: 'e.g. #EDK-9842',
                  prefixIcon: Icons.receipt_outlined,
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter or select your Order Number';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // ── 2. Product Name / Selector ──
              _buildFieldLabel('Damaged Product Name *'),
              if (_selectedOrder != null && _selectedOrder!.items.isNotEmpty) ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _selectedOrder!.items.map((item) {
                    final isSelected =
                        _selectedProductName == item.product.name;
                    return ChoiceChip(
                      label: Text(
                        item.product.name,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          fontWeight:
                              isSelected ? FontWeight.w800 : FontWeight.w500,
                          color: isSelected
                              ? Colors.white
                              : context.textPrimary,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: const Color(0xFF5B50EC),
                      backgroundColor: isDark ? context.surfaceSubtleBg : Colors.white,
                      side: BorderSide(
                        color: isSelected
                            ? const Color(0xFF5B50EC)
                            : context.borderColor,
                      ),
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            _selectedProductName = item.product.name;
                            _productController.text = item.product.name;
                          });
                        }
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
              ],
              TextFormField(
                controller: _productController,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary,
                ),
                decoration: _inputDecoration(
                  hintText: 'e.g. 37-in-1 Sensor Kit / ESP32 Board',
                  prefixIcon: Icons.extension_outlined,
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please specify the damaged product';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // ── 3. Description of Damage ──
              _buildFieldLabel('Description of Damage *'),
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: context.textPrimary,
                ),
                decoration: _inputDecoration(
                  hintText:
                      'Describe what is broken, crushed, missing or non-functional...',
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please describe the damage in detail';
                  }
                  if (val.trim().length < 10) {
                    return 'Please provide at least 10 characters of description';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // ── 4. Upload Unboxing Video (MANDATORY REQUIREMENT) ──
              _buildVideoUploadSection(policy),

              const SizedBox(height: 20),

              // ── 5. Upload Product Photos ──
              _buildPhotoUploadSection(),

              const SizedBox(height: 16),

              // ── 6. Additional Notes (Optional) ──
              _buildFieldLabel('Additional Notes (Optional)'),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: context.textPrimary,
                ),
                decoration: _inputDecoration(
                  hintText:
                      'Any notes on courier handling, delivery time, or box condition...',
                ),
              ),

              const SizedBox(height: 28),

              // ── Submit Button ──
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _submitReport,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 18),
                  label: Text(
                    _isSubmitting
                        ? 'Submitting Report...'
                        : 'Submit Damage Report',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5B50EC),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Video Upload Component ──
  Widget _buildVideoUploadSection(StorePolicyConfig policy) {
    final isDark = context.isDarkMode;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _videoUploaded
              ? const Color(0xFF86EFAC)
              : (isDark ? const Color(0x607C3AED) : const Color(0xFFDDD6FE)),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x28000000) : const Color(0x04000000),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0x307C3AED) : const Color(0xFFF5F3FF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.videocam_rounded,
                  color: Color(0xFF7C3AED),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Upload Unboxing Video',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: context.textPrimary,
                      ),
                    ),
                    Text(
                      'Formats: ${policy.acceptedVideoFormats.join(', ').toUpperCase()} • Max ${policy.maxVideoUploadSizeMb}MB',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Record a continuous video opening the sealed package showing shipping label, product condition, and visible damages.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11.5,
              color: context.textSecondary,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),

          // Uploading State
          if (_isUploadingVideo) ...[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(
                  value: _uploadProgress,
                  backgroundColor: isDark ? context.surfaceSubtleBg : const Color(0xFFEEF2FF),
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(Color(0xFF5B50EC)),
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Uploading video clip...',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: const Color(0xFF5B50EC),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${(_uploadProgress * 100).toInt()}%',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: const Color(0xFF5B50EC),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ] else if (_videoUploaded && _pickedVideo != null) ...[
            // Video Uploaded Badge & Interactive Preview
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0x30059669) : const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isDark ? const Color(0x60059669) : const Color(0xFFA7F3D0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded,
                      color: Color(0xFF059669), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '✓ Video uploaded',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: isDark ? const Color(0xFFA7F3D0) : const Color(0xFF065F46),
                          ),
                        ),
                        Text(
                          '${_pickedVideo!.name} • ${(_videoSizeBytes! / (1024 * 1024)).toStringAsFixed(1)} MB',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            color: isDark ? const Color(0xFF6EE7B7) : const Color(0xFF047857),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove video',
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: Color(0xFFDC2626), size: 20),
                    onPressed: _removeVideo,
                  ),
                ],
              ),
            ),

            // Video Preview Player
            if (_isVideoInitialized && _videoPlayerController != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                height: 180,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      AspectRatio(
                        aspectRatio: _videoPlayerController!.value.aspectRatio >
                                0
                            ? _videoPlayerController!.value.aspectRatio
                            : 16 / 9,
                        child: VideoPlayer(_videoPlayerController!),
                      ),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            if (_videoPlayerController!.value.isPlaying) {
                              _videoPlayerController!.pause();
                            } else {
                              _videoPlayerController!.play();
                            }
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.4),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _videoPlayerController!.value.isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 8,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Preview Player',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ] else ...[
            // Pick actions
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickVideo(ImageSource.gallery),
                    icon: const Icon(Icons.video_library_rounded, size: 16),
                    label: Text(
                      'Choose from Gallery',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF5B50EC),
                      side: BorderSide(color: isDark ? const Color(0x607C3AED) : const Color(0xFFDDD6FE)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickVideo(ImageSource.camera),
                    icon: const Icon(Icons.videocam_rounded, size: 16),
                    label: Text(
                      'Record Camera',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF5B50EC),
                      side: BorderSide(color: isDark ? const Color(0x607C3AED) : const Color(0xFFDDD6FE)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ── Photo Upload Component ──
  Widget _buildPhotoUploadSection() {
    final isDark = context.isDarkMode;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x28000000) : const Color(0x04000000),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0x302563EB) : const Color(0xFFEFF6FF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.add_photo_alternate_rounded,
                  color: Color(0xFF2563EB),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Add Photos of Damaged Product',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: context.textPrimary,
                      ),
                    ),
                    Text(
                      'Upload multiple photos showing all angles',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Recommended Checklist Chips
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              _buildGuidanceChip('✓ Product damage'),
              _buildGuidanceChip('✓ Packaging damage'),
              _buildGuidanceChip('✓ Shipping label'),
              _buildGuidanceChip('✓ Included accessories'),
            ],
          ),

          const SizedBox(height: 12),

          // Photos Grid
          if (_pickedPhotos.isNotEmpty) ...[
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1,
              ),
              itemCount: _pickedPhotos.length,
              itemBuilder: (context, idx) {
                return Stack(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: context.borderColor),
                        image: DecorationImage(
                          image: FileImage(File(_pickedPhotos[idx].path)),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: () => _removePhoto(idx),
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: Color(0xFFDC2626),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 10),
          ],

          // Add / Select photos button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _pickPhotos,
              icon: const Icon(Icons.camera_alt_outlined, size: 16),
              label: Text(
                _pickedPhotos.isEmpty
                    ? 'Select Damaged Photos'
                    : 'Add More Photos (${_pickedPhotos.length} selected)',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF2563EB),
                side: BorderSide(color: isDark ? const Color(0x602563EB) : const Color(0xFFBFDBFE)),
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuidanceChip(String label) {
    final isDark = context.isDarkMode;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: isDark ? context.surfaceSubtleBg : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: context.textSecondary,
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: context.textPrimary,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    String? hintText,
    IconData? prefixIcon,
  }) {
    final isDark = context.isDarkMode;

    return InputDecoration(
      hintText: hintText,
      hintStyle: GoogleFonts.plusJakartaSans(
        fontSize: 12.5,
        color: context.textSecondary,
      ),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, color: context.textSecondary, size: 18)
          : null,
      filled: true,
      fillColor: isDark ? context.cardBg : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
        borderSide: const BorderSide(color: Color(0xFF5B50EC), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFEF4444)),
      ),
    );
  }
}
