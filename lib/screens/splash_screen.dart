import 'dart:async';
import 'package:flutter/material.dart';
import 'package:aapno_college/app_theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _textController;
  late AnimationController _dotsController;
  late AnimationController _progressController;
  
  late Animation<double> _logoScale;
  late Animation<double> _textFade;
  late Animation<Offset> _logoSlide;
  late Animation<double> _progressAnimation;
  
  int _currentDot = 0;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _startAnimationSequence();
    _startDotAnimation();
    _navigateToAuth();
  }

  void _initAnimations() {
    // Logo pulsing animation
    _logoController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    
    // Text fade animation
    _textController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    // Dots animation controller
    _dotsController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    
    // Progress animation
    _progressController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    );

    // Logo scale animation (pulsing effect)
    _logoScale = Tween<double>(
      begin: 0.8,
      end: 1.1,
    ).animate(CurvedAnimation(
      parent: _logoController,
      curve: Curves.easeInOut,
    ));

    // Logo slide up animation
    _logoSlide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _logoController,
      curve: Curves.easeOutBack,
    ));

    // Text fade-in animation
    _textFade = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _textController,
      curve: Curves.easeIn,
    ));

    // Progress animation
    _progressAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _progressController,
      curve: Curves.easeInOut,
    ));
  }

  void _startAnimationSequence() {
    // Start logo animation
    _logoController.forward();
    
    // Start text animation after delay
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _textController.forward();
    });
    
    // Start logo pulsing after initial animation
    _logoController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _logoController.repeat(reverse: true);
      }
    });

    // Start progress animation
    _progressController.forward();
  }

  void _startDotAnimation() {
    Timer.periodic(const Duration(milliseconds: 400), (timer) {
      if (mounted && timer.tick < 8) { // Run for about 3 seconds
        setState(() {
          _currentDot = (_currentDot + 1) % 4;
        });
      } else {
        timer.cancel();
      }
    });
  }

  void _navigateToAuth() {
    Timer(const Duration(seconds: 3), () {
      if (mounted) {
        Navigator.of(context).pushReplacementNamed("/auth");
      }
    });
  }

  @override
  void dispose() {
    _logoController.dispose();
    _textController.dispose();
    _dotsController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.lightTheme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Top section with logo and text
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppTheme.lightTheme.primaryColor.withOpacity(0.1),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Animated logo
                    SlideTransition(
                      position: _logoSlide,
                      child: ScaleTransition(
                        scale: _logoScale,
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.lightTheme.primaryColor.withOpacity(0.3),
                                blurRadius: 20,
                                spreadRadius: 5,
                              ),
                            ],
                          ),
                          child: Image.asset(
                            "assets/logo.png",
                            height: 120,
                          ),
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Animated app title
                    FadeTransition(
                      opacity: _textFade,
                      child: Column(
                        children: [
                          Text(
                            "आपणो College",
                            style: AppTheme.lightTheme.textTheme.headlineLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.lightTheme.primaryColor,
                              fontSize: 32,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "Your Digital Campus Companion",
                            style: AppTheme.lightTheme.textTheme.bodyLarge?.copyWith(
                              color: Colors.grey[600],
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Middle section with loading indicators
            Expanded(
              flex: 2, // ✅ Increased flex to fill more space
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Animated dots indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      4,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        width: _currentDot == index ? 16 : 10,
                        height: _currentDot == index ? 16 : 10,
                        decoration: BoxDecoration(
                          color: _currentDot == index
                              ? AppTheme.lightTheme.primaryColor
                              : AppTheme.lightTheme.primaryColor.withOpacity(0.3),
                          shape: BoxShape.circle,
                          boxShadow: _currentDot == index
                              ? [
                                  BoxShadow(
                                    color: AppTheme.lightTheme.primaryColor.withOpacity(0.5),
                                    blurRadius: 8,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Progress bar
                  Container(
                    width: MediaQuery.of(context).size.width * 0.6,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: AnimatedBuilder(
                      animation: _progressAnimation,
                      builder: (context, child) {
                        return Container(
                          width: MediaQuery.of(context).size.width * 0.6 * _progressAnimation.value,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppTheme.lightTheme.primaryColor,
                                AppTheme.lightTheme.primaryColor.withOpacity(0.7),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        );
                      },
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Loading text
                  FadeTransition(
                    opacity: _textFade,
                    child: Text(
                      "Loading your experience...",
                      style: AppTheme.lightTheme.textTheme.bodyMedium?.copyWith(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 40),
                  
                  // ✅ Added: Version info moved here from bottom
                  Text(
                    "Version 1.0.0",
                    style: AppTheme.lightTheme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey[500],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            // ✅ REMOVED: Bottom section with camel illustration
            // The entire Expanded widget with flex: 2 that contained the camel image has been removed

          ],
        ),
      ),
    );
  }
}
