import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import '../state/app_state.dart';
import 'main_navigation_screen.dart';

class DeliveryScreen extends StatefulWidget {
  const DeliveryScreen({super.key});

  @override
  State<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends State<DeliveryScreen>
    with TickerProviderStateMixin {
  late TransformationController _transformationController;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // Courier Animation
  late AnimationController _courierController;
  late Animation<double> _courierAnimation;

  // Camera Animation
  late AnimationController _cameraController;
  late Animation<Matrix4> _cameraAnimation;

  // State flags
  double _currentZoomScale = 1.0;
  bool _isCameraTracking = true;
  bool _isDetailsExpanded = false;

  // Chat History State
  final List<Map<String, dynamic>> _chatMessages = [
    {
      'sender': 'courier',
      'text': 'Hello! I have picked up your order and I\'m on the way. 🛵',
      'time': '9:40 AM',
    },
    {
      'sender': 'user',
      'text': 'Awesome, please leave it by the door if I don\'t answer. Thanks!',
      'time': '9:41 AM',
    },
    {
      'sender': 'courier',
      'text': 'Sure, will do! I\'ll keep you posted.',
      'time': '9:42 AM',
    },
  ];

  @override
  void initState() {
    super.initState();
    _transformationController = TransformationController();

    // Pulse animation for markers
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: false);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 2.2).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: Curves.easeOut,
      ),
    );

    // Courier progress animation (starts at Coffee Shop and drives to 55% of the route on load)
    _courierController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );
    _courierAnimation = Tween<double>(begin: 0.0, end: 0.55).animate(
      CurvedAnimation(
        parent: _courierController,
        curve: Curves.easeInOutCubic,
      ),
    );

    // Camera animation controller
    _cameraController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    // Listen to courier movement and update camera if tracking is active
    _courierAnimation.addListener(() {
      if (_isCameraTracking) {
        final pos = getCourierPosition(_courierAnimation.value);
        _centerOnLocationNoAnimation(pos.dx, pos.dy);
      }
    });

    // Run first frame callback to safely use MediaQuery and start animations
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final screenWidth = MediaQuery.of(context).size.width > 0 ? MediaQuery.of(context).size.width : 360.0;
      final screenHeight = MediaQuery.of(context).size.height > 0 ? MediaQuery.of(context).size.height : 800.0;

      // Calculate initial zoom scale so map is visible and focused
      final minScale = math.max(screenWidth / 750.0, screenHeight / 1624.0);
      _currentZoomScale = minScale * 1.5;

      // Start centered on the Coffee Shop (courier's start position)
      final startPos = getCourierPosition(0.0);
      _centerOnLocationNoAnimation(startPos.dx, startPos.dy);

      // Begin driving animation
      _courierController.forward();
    });
  }

  @override
  void dispose() {
    _transformationController.dispose();
    _pulseController.dispose();
    _courierController.dispose();
    _cameraController.dispose();
    super.dispose();
  }

  // Linear interpolation along the 3-segment route path (750 x 1624 resolution)
  Offset getCourierPosition(double t) {
    const startX = 525.0;
    const startY = 292.32;
    const turnY = 495.32;
    const endX = 165.0;
    const destY = 389.76;

    const d1 = turnY - startY; // 203.0
    const d2 = startX - endX;  // 360.0
    const d3 = turnY - destY;  // 105.56
    const total = d1 + d2 + d3;

    final targetDist = t * total;

    if (targetDist <= d1) {
      // Segment 1: Moving down Coffee Shop Street
      final pct = targetDist / d1;
      return Offset(startX, startY + pct * d1);
    } else if (targetDist <= d1 + d2) {
      // Segment 2: Moving left along the boulevard
      final pct = (targetDist - d1) / d2;
      return Offset(startX - pct * d2, turnY);
    } else {
      // Segment 3: Moving up Customer Street
      final pct = (targetDist - d1 - d2) / d3;
      return Offset(endX, turnY - pct * d3);
    }
  }

  // Instantly focus camera on a location
  void _centerOnLocationNoAnimation(double x, double y) {
    if (!mounted) return;
    final screenWidth = MediaQuery.of(context).size.width > 0 ? MediaQuery.of(context).size.width : 360.0;
    final screenHeight = MediaQuery.of(context).size.height > 0 ? MediaQuery.of(context).size.height : 800.0;

    final tx = screenWidth / 2 - x * _currentZoomScale;
    final ty = screenHeight / 2 - y * _currentZoomScale;

    _transformationController.value = Matrix4.translationValues(tx, ty, 0.0)
      * Matrix4.diagonal3Values(_currentZoomScale, _currentZoomScale, 1.0);
  }

  // Smoothly animate camera to a location
  void _centerOnLocationAnimated(double x, double y, {double? targetScale}) {
    if (!mounted) return;
    final screenWidth = MediaQuery.of(context).size.width > 0 ? MediaQuery.of(context).size.width : 360.0;
    final screenHeight = MediaQuery.of(context).size.height > 0 ? MediaQuery.of(context).size.height : 800.0;

    final scale = targetScale ?? _currentZoomScale;
    final tx = screenWidth / 2 - x * scale;
    final ty = screenHeight / 2 - y * scale;

    final targetMatrix = Matrix4.translationValues(tx, ty, 0.0)
      * Matrix4.diagonal3Values(scale, scale, 1.0);

    _cameraAnimation = Matrix4Tween(
      begin: _transformationController.value,
      end: targetMatrix,
    ).animate(CurvedAnimation(
      parent: _cameraController,
      curve: Curves.easeInOutCubic,
    ));

    _cameraController.addListener(_updateCameraMatrix);
    _cameraController.forward(from: 0.0).then((_) {
      _cameraController.removeListener(_updateCameraMatrix);
      _currentZoomScale = scale;
    });
  }

  void _updateCameraMatrix() {
    _transformationController.value = _cameraAnimation.value;
  }

  // Recenter GPS button action
  void _resetCamera() {
    setState(() {
      _isCameraTracking = true;
    });
    final pos = getCourierPosition(_courierAnimation.value);
    final screenWidth = MediaQuery.of(context).size.width > 0 ? MediaQuery.of(context).size.width : 360.0;
    final screenHeight = MediaQuery.of(context).size.height > 0 ? MediaQuery.of(context).size.height : 800.0;
    final minScale = math.max(screenWidth / 750.0, screenHeight / 1624.0);
    
    // Smoothly focus and zoom in slightly on the courier
    _centerOnLocationAnimated(pos.dx, pos.dy, targetScale: minScale * 1.6);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        content: Text(
          'Targeted courier live location 📍',
          style: GoogleFonts.sora(fontWeight: FontWeight.w600),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // Zoom controls centered on viewport
  void _zoomAroundCenter(double factor) {
    setState(() {
      _isCameraTracking = false; // Disable courier tracking when user zooms
    });

    final currentMatrix = _transformationController.value;
    final scale = currentMatrix.getMaxScaleOnAxis();

    final screenWidth = MediaQuery.of(context).size.width > 0 ? MediaQuery.of(context).size.width : 360.0;
    final screenHeight = MediaQuery.of(context).size.height > 0 ? MediaQuery.of(context).size.height : 800.0;
    final minScale = math.max(screenWidth / 750.0, screenHeight / 1624.0);

    final targetScale = (scale * factor).clamp(minScale, minScale * 3.5);
    final ratio = targetScale / scale;

    final cx = screenWidth / 2;
    final cy = screenHeight / 2;

    final focalPointMatrix = Matrix4.translationValues(cx, cy, 0.0)
      * Matrix4.diagonal3Values(ratio, ratio, 1.0)
      * Matrix4.translationValues(-cx, -cy, 0.0);

    final targetMatrix = focalPointMatrix * currentMatrix;

    _cameraAnimation = Matrix4Tween(
      begin: _transformationController.value,
      end: targetMatrix,
    ).animate(CurvedAnimation(
      parent: _cameraController,
      curve: Curves.easeOutCubic,
    ));

    _cameraController.addListener(_updateCameraMatrix);
    _cameraController.forward(from: 0.0).then((_) {
      _cameraController.removeListener(_updateCameraMatrix);
      _currentZoomScale = targetScale;
    });
  }

  // Launch mock chat modal
  void _showChatBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CourierChatBottomSheet(
        messages: _chatMessages,
        onSendMessage: _handleUserSendMessage,
      ),
    );
  }

  void _handleUserSendMessage(String text) {
    setState(() {
      _chatMessages.add({
        'sender': 'user',
        'text': text,
        'time': 'now',
      });
    });

    // Simulate reply after 1.5 seconds
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      setState(() {
        _chatMessages.add({
          'sender': 'courier',
          'text': _getMockCourierResponse(text),
          'time': 'now',
        });
      });
    });
  }

  String _getMockCourierResponse(String userText) {
    final textLower = userText.toLowerCase();
    if (textLower.contains('hello') || textLower.contains('hi')) {
      return 'Hello! I\'m driving right now but will arrive shortly. 🛵';
    } else if (textLower.contains('where') || textLower.contains('time') || textLower.contains('far')) {
      return 'I\'m just a few streets away! Should be there in about 5 minutes. ☕';
    } else if (textLower.contains('door') || textLower.contains('leave') || textLower.contains('bell')) {
      return 'Understood! I will leave it by the door as requested. Thank you!';
    } else {
      return 'Got it! I am approaching your location. See you soon!';
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final order = appState.orders.isNotEmpty ? appState.orders.first : null;
    final address = order?.deliveryAddress ?? 'Jl. Kpg Sutoyo';
    final orderId = order?.id ?? '#CF-8921';

    return Scaffold(
      backgroundColor: const Color(0xFFF2F4F7),
      body: Stack(
        children: [
          // Map Viewport
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final screenWidth = constraints.maxWidth > 0 ? constraints.maxWidth : 360.0;
                final screenHeight = constraints.maxHeight > 0 ? constraints.maxHeight : 800.0;
                final minScale = math.max(screenWidth / 750.0, screenHeight / 1624.0);

                return InteractiveViewer(
                  transformationController: _transformationController,
                  minScale: minScale,
                  maxScale: 3.5,
                  boundaryMargin: EdgeInsets.zero,
                  onInteractionStart: (_) {
                    setState(() {
                      _isCameraTracking = false; // Stop tracking on user pan
                    });
                  },
                  child: SizedBox(
                    width: 750,
                    height: 1624,
                    child: Stack(
                      children: [
                        // Map Background Image with Fallback vector painter if asset bundle not updated yet
                        Image.asset(
                          'assets/ui/map.png',
                          width: 750,
                          height: 1624,
                          fit: BoxFit.fill,
                          errorBuilder: (context, error, stackTrace) {
                            return Stack(
                              children: [
                                // Styled fallback vector map
                                const Positioned.fill(
                                  child: CustomPaint(
                                    painter: FallbackMapPainter(),
                                  ),
                                ),
                                // Warn overlay at the top (discreet and helpful)
                                Positioned(
                                  top: 100,
                                  left: 24,
                                  right: 24,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.95),
                                      borderRadius: BorderRadius.circular(14),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.15),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.info_outline_rounded, color: Colors.white, size: 20),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            'Using vector map. Restart your "flutter run" terminal to build map.png asset.',
                                            style: GoogleFonts.sora(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              height: 1.3,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),

                        // Route overlay
                        Positioned.fill(
                          child: const CustomPaint(
                            size: Size(750, 1624),
                            painter: DeliveryRoutePainter(),
                          ),
                        ),

                        // Coffee Shop Pin (Origin)
                        Positioned(
                          left: 525.0 - 50,
                          top: 292.32 - 72,
                          child: const SizedBox(
                            width: 100,
                            height: 72,
                            child: _MapMarkerPin(
                              icon: Icons.coffee_rounded,
                              color: AppColors.primary,
                              label: 'Coffee Shop',
                            ),
                          ),
                        ),

                        // Customer Pin (Destination)
                        Positioned(
                          left: 165.0 - 50,
                          top: 389.76 - 72,
                          child: SizedBox(
                            width: 100,
                            height: 72,
                            child: _MapMarkerPin(
                              icon: Icons.location_on_rounded,
                              color: const Color(0xFFE53935),
                              label: address,
                              isDestination: true,
                            ),
                          ),
                        ),

                        // Courier Scooter Pin
                        AnimatedBuilder(
                          animation: _courierAnimation,
                          builder: (context, child) {
                            final pos = getCourierPosition(_courierAnimation.value);
                            return Positioned(
                              left: pos.dx - 50,
                              top: pos.dy - 50,
                              child: SizedBox(
                                width: 100,
                                height: 100,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Pulse circle
                                    AnimatedBuilder(
                                      animation: _pulseAnimation,
                                      builder: (context, child) {
                                        return Container(
                                          width: 44 * _pulseAnimation.value,
                                          height: 44 * _pulseAnimation.value,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: AppColors.primary.withValues(
                                              alpha: (2.2 - _pulseAnimation.value) * 0.35,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    // Scooter icon badge
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: AppColors.primary,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 3),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.primary.withValues(alpha: 0.3),
                                            blurRadius: 10,
                                            spreadRadius: 2,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.two_wheeler_rounded,
                                        color: Colors.white,
                                        size: 22,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Top Navigation Controls
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Back Button
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: AppColors.textDark,
                        size: 16,
                      ),
                      onPressed: () {
                        if (Navigator.canPop(context)) {
                          Navigator.pop(context);
                        } else {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const MainNavigationScreen(),
                            ),
                          );
                        }
                      },
                    ),
                  ),

                  // GPS Target Button
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: Icon(
                        _isCameraTracking ? Icons.gps_fixed_rounded : Icons.gps_not_fixed_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      onPressed: _resetCamera,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Map Zoom Controls
          Positioned(
            right: 24,
            top: 130,
            child: Column(
              children: [
                _MapControlButton(
                  icon: Icons.add_rounded,
                  onPressed: () => _zoomAroundCenter(1.3),
                ),
                const SizedBox(height: 8),
                _MapControlButton(
                  icon: Icons.remove_rounded,
                  onPressed: () => _zoomAroundCenter(0.77),
                ),
              ],
            ),
          ),

          // Bottom Track Card
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 20,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    alignment: Alignment.topCenter,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Drag handle visual indicator
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _isDetailsExpanded = !_isDetailsExpanded;
                            });
                          },
                          behavior: HitTestBehavior.opaque,
                          child: Column(
                            children: [
                              Container(
                                width: 44,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE5E5E5),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '10 minutes left',
                                        style: GoogleFonts.sora(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      RichText(
                                        text: TextSpan(
                                          style: GoogleFonts.sora(
                                            fontSize: 12,
                                            color: AppColors.textMuted,
                                          ),
                                          children: [
                                            const TextSpan(text: 'Delivery to '),
                                            TextSpan(
                                              text: address,
                                              style: GoogleFonts.sora(
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textDark,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  Icon(
                                    _isDetailsExpanded
                                        ? Icons.keyboard_arrow_down_rounded
                                        : Icons.keyboard_arrow_up_rounded,
                                    color: AppColors.textMuted,
                                    size: 24,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Delivery Stepper progress
                        _buildDeliveryStepper(2), // Step 2 (0-indexed) is "On the way"

                        const SizedBox(height: 16),

                        // Delivery Status Details card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            color: AppColors.lightSurface,
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.two_wheeler_rounded,
                                  color: AppColors.primary,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Order is on the way',
                                      style: GoogleFonts.sora(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Johan is riding towards your address with your hot coffee.',
                                      style: GoogleFonts.sora(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w400,
                                        color: AppColors.textMuted,
                                        height: 1.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Courier Info Card
                        Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.asset(
                                'assets/images/coffee2.png',
                                width: 52,
                                height: 52,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                  width: 52,
                                  height: 52,
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  child: const Icon(
                                    Icons.person_rounded,
                                    color: AppColors.primary,
                                    size: 28,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Brooklyn Simmons',
                                    style: GoogleFonts.sora(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.star_rounded,
                                        color: AppColors.starYellow,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '4.8',
                                        style: GoogleFonts.sora(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '• Personal Courier',
                                        style: GoogleFonts.sora(
                                          fontSize: 11,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            // Action buttons (Chat and Call)
                            GestureDetector(
                              onTap: _showChatBottomSheet,
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: const Color(0xFFE5E5E5)),
                                  color: Colors.white,
                                ),
                                child: const Icon(
                                  Icons.message_outlined,
                                  color: AppColors.textDark,
                                  size: 18,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            GestureDetector(
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: AppColors.primary,
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    content: Text(
                                      'Calling Brooklyn Simmons... 📞',
                                      style: GoogleFonts.sora(fontWeight: FontWeight.w600),
                                    ),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: const Color(0xFFE5E5E5)),
                                  color: Colors.white,
                                ),
                                child: const Icon(
                                  Icons.phone_outlined,
                                  color: AppColors.textDark,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),

                        // Expanded Order Details list
                        if (_isDetailsExpanded) ...[
                          const SizedBox(height: 16),
                          const Divider(height: 1),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Order ID',
                                style: GoogleFonts.sora(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                orderId,
                                style: GoogleFonts.sora(
                                  fontSize: 13,
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (order != null)
                            ...order.items.map((item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8.0),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${item.coffee.name} (Size ${item.size}) x${item.quantity}',
                                        style: GoogleFonts.sora(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                      Text(
                                        '\$${item.totalPrice.toStringAsFixed(2)}',
                                        style: GoogleFonts.sora(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                )),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Delivery Fee',
                                style: GoogleFonts.sora(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              Text(
                                '\$2.00',
                                style: GoogleFonts.sora(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Total Paid',
                                style: GoogleFonts.sora(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textDark,
                                ),
                              ),
                              Text(
                                '\$${((order?.totalAmount ?? 8.06) + 2.00).toStringAsFixed(2)}',
                                style: GoogleFonts.sora(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ]
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Custom Delivery Stepper
  Widget _buildDeliveryStepper(int currentStep) {
    final steps = [
      Icons.receipt_long_rounded,
      Icons.coffee_maker_rounded,
      Icons.two_wheeler_rounded,
      Icons.home_rounded,
    ];
    return Row(
      children: List.generate(steps.length, (index) {
        final isActive = index <= currentStep;
        final isProcessing = index == currentStep;

        return Expanded(
          flex: index == steps.length - 1 ? 0 : 1,
          child: Row(
            children: [
              // Icon Badge
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isActive ? const Color(0xFF36C07E) : const Color(0xFFF3F3F3),
                  shape: BoxShape.circle,
                  boxShadow: isProcessing
                      ? [
                          BoxShadow(
                            color: const Color(0xFF36C07E).withValues(alpha: 0.35),
                            blurRadius: 8,
                            spreadRadius: 2,
                          )
                        ]
                      : null,
                ),
                child: Icon(
                  steps[index],
                  color: isActive ? Colors.white : AppColors.textMuted,
                  size: 18,
                ),
              ),
              // Connector Line
              if (index < steps.length - 1)
                Expanded(
                  child: Container(
                    height: 3,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: index < currentStep
                          ? const Color(0xFF36C07E)
                          : const Color(0xFFEAEAEA),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

// Map Control buttons (circular styled)
class _MapControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _MapControlButton({
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(icon, color: AppColors.textDark, size: 22),
        onPressed: onPressed,
      ),
    );
  }
}

// Marker Pins (Origin / Destination)
class _MapMarkerPin extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final bool isDestination;

  const _MapMarkerPin({
    required this.icon,
    required this.color,
    required this.label,
    this.isDestination = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        // Marker text label box
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            label,
            style: GoogleFonts.sora(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(height: 4),
        // Pin badge circle
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.4),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(
            icon,
            color: Colors.white,
            size: isDestination ? 18 : 16,
          ),
        ),
      ],
    );
  }
}

// Route Path Painter
class DeliveryRoutePainter extends CustomPainter {
  const DeliveryRoutePainter();

  @override
  void paint(Canvas canvas, Size size) {
    const startX = 525.0;
    const startY = 292.32;
    const turnY = 495.32;
    const endX = 165.0;
    const destY = 389.76;

    final routePath = Path()
      ..moveTo(startX, startY)
      ..lineTo(startX, turnY)
      ..lineTo(endX, turnY)
      ..lineTo(endX, destY);

    // Outer route glow
    final shadowPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Center route path line
    final routePaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(routePath, shadowPaint);
    canvas.drawPath(routePath, routePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Fallback Styled Map Painter (used if map.png fails to load)
class FallbackMapPainter extends CustomPainter {
  const FallbackMapPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Ground Base
    final bgPaint = Paint()..color = const Color(0xFFEBE6E0);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final parkPaint = Paint()..color = const Color(0xFFCBE8CD);
    final buildingPaint = Paint()..color = const Color(0xFFD8DED8);
    final buildingBorderPaint = Paint()
      ..color = const Color(0xFFCBD2CB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final secondaryRoadPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;

    final roadBorderPaint = Paint()
      ..color = const Color(0xFFD2D8D2)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;

    final mainRoadPaint = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;

    final mainHighwayPaint = Paint()
      ..color = const Color(0xFFF9F6EE)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;

    // Draw River
    final riverPath = Path()
      ..moveTo(size.width * 0.94, 0)
      ..cubicTo(
        size.width * 0.82,
        size.height * 0.25,
        size.width * 0.96,
        size.height * 0.45,
        size.width * 0.88,
        size.height,
      );
    final riverPaint = Paint()
      ..color = const Color(0xFFBBE2EC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 40;
    canvas.drawPath(riverPath, riverPaint);

    // Draw Parks / Greenery blocks
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(50, 50, 300, 150),
        const Radius.circular(16),
      ),
      parkPaint,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(420, 40, 250, 120),
        const Radius.circular(16),
      ),
      parkPaint,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(200, 600, 400, 200),
        const Radius.circular(20),
      ),
      parkPaint,
    );

    // Draw City Building Blocks
    final bld1 = RRect.fromRectAndRadius(
      const Rect.fromLTWH(60, 320, 280, 120),
      const Radius.circular(12),
    );
    canvas.drawRRect(bld1, buildingPaint);
    canvas.drawRRect(bld1, buildingBorderPaint);

    final bld2 = RRect.fromRectAndRadius(
      const Rect.fromLTWH(390, 320, 300, 120),
      const Radius.circular(12),
    );
    canvas.drawRRect(bld2, buildingPaint);
    canvas.drawRRect(bld2, buildingBorderPaint);

    final bld3 = RRect.fromRectAndRadius(
      const Rect.fromLTWH(50, 900, 280, 180),
      const Radius.circular(16),
    );
    canvas.drawRRect(bld3, buildingPaint);
    canvas.drawRRect(bld3, buildingBorderPaint);

    // Secondary Grid Roads (with outlines)
    roadBorderPaint.strokeWidth = 14;
    secondaryRoadPaint.strokeWidth = 10;

    final yGrid = <double>[100.0, 200.0, 620.0, 800.0, 980.0, 1160.0, 1340.0, 1520.0];
    for (final y in yGrid) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), roadBorderPaint);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), secondaryRoadPaint);
    }

    final xGrid = <double>[80.0, 300.0, 420.0, 650.0];
    for (final x in xGrid) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), roadBorderPaint);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), secondaryRoadPaint);
    }

    // Main Avenue Highways (Vertical & Horizontal key routes)
    roadBorderPaint.strokeWidth = 26;
    mainRoadPaint.strokeWidth = 20;

    // Vertical Route A (Customer Street: x = 165)
    canvas.drawLine(
      const Offset(165.0, 0),
      const Offset(165.0, 1624.0),
      roadBorderPaint,
    );
    canvas.drawLine(
      const Offset(165.0, 0),
      const Offset(165.0, 1624.0),
      mainRoadPaint,
    );

    // Vertical Route B (Coffee Shop Street: x = 525)
    canvas.drawLine(
      const Offset(525.0, 0),
      const Offset(525.0, 1624.0),
      roadBorderPaint,
    );
    canvas.drawLine(
      const Offset(525.0, 0),
      const Offset(525.0, 1624.0),
      mainRoadPaint,
    );

    // Main Horizontal Boulevard (y = 495.32)
    roadBorderPaint.strokeWidth = 28;
    mainHighwayPaint.strokeWidth = 22;
    canvas.drawLine(
      const Offset(0, 495.32),
      const Offset(750.0, 495.32),
      roadBorderPaint,
    );
    canvas.drawLine(
      const Offset(0, 495.32),
      const Offset(750.0, 495.32),
      mainHighwayPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Chat with Courier Modal Bottom Sheet
class CourierChatBottomSheet extends StatefulWidget {
  final List<Map<String, dynamic>> messages;
  final Function(String) onSendMessage;

  const CourierChatBottomSheet({
    super.key,
    required this.messages,
    required this.onSendMessage,
  });

  @override
  State<CourierChatBottomSheet> createState() => _CourierChatBottomSheetState();
}

class _CourierChatBottomSheetState extends State<CourierChatBottomSheet> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Column(
        children: [
          // Drag handle line
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFE5E5E5),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),

          // Header detail
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/images/coffee2.png',
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 44,
                      height: 44,
                      color: AppColors.primary.withValues(alpha: 0.1),
                      child: const Icon(Icons.person_rounded, color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Brooklyn Simmons',
                        style: GoogleFonts.sora(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFF36C07E),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Online',
                            style: GoogleFonts.sora(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: AppColors.textDark),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 20),

          // Message bubble list
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              itemCount: widget.messages.length,
              itemBuilder: (context, index) {
                final msg = widget.messages[index];
                final isUser = msg['sender'] == 'user';

                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75,
                    ),
                    decoration: BoxDecoration(
                      color: isUser ? AppColors.primary : const Color(0xFFF3F3F3),
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(isUser ? 16 : 4),
                        bottomRight: Radius.circular(isUser ? 4 : 16),
                      ),
                    ),
                    child: Text(
                      msg['text'] ?? '',
                      style: GoogleFonts.sora(
                        fontSize: 13,
                        color: isUser ? Colors.white : AppColors.textDark,
                        height: 1.3,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Input Row
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: _textController,
                      style: GoogleFonts.sora(fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Type your message...',
                        hintStyle: GoogleFonts.sora(
                          color: AppColors.textMuted,
                          fontSize: 13,
                        ),
                        border: InputBorder.none,
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _send,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _send() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    widget.onSendMessage(text);
    _textController.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottom();
    });
  }
}
