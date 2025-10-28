import 'dart:ui';
import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'my_home_page.dart';

/// The main landing screen of the Collaborative Whiteboard application.
/// 
/// Displays:
///   • A full-screen background image (the project logo).
///   • A gradient overlay for contrast.
///   • An animated, frosted-glass welcome card with buttons to:
///       - Log in to an existing account.
///       - Create a new whiteboard instance (without authentication).
/// 
/// Animation:
///   The welcome card fades and slides into view when the page loads.
/// 
/// Navigation:
///   - Pressing **Login** → Navigates to `/login` route (AuthGate/LoginScreen).
///   - Pressing **Create a Whiteboard** → Navigates to `/Whiteboard`.
class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

/// The state controller for [LandingPage].
///
/// Handles:
///   - Animation initialization (fade + slide transitions).
///   - Navigation methods for Login and Whiteboard routes.
///   - Widget build logic, including animated frosted card display.
class _LandingPageState extends State<LandingPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ac;   // Controls all animations
  late final Animation<double> _fade;   // Fade effect for opacity
  late final Animation<Offset> _slide;  // Slide effect for motion


  /// Initializes the animation controller and defines the fade/slide effects.
  ///
  /// Once the first frame is rendered, the animation is triggered to smoothly
  /// bring the frosted card into view.
  @override
  void initState() {
    super.initState();
    _ac = AnimationController(
      // Syncs with widget’s lifecycle
      vsync: this,
      duration: const Duration(milliseconds: 1000),     // Animation duration (1s)
    );

    // Fade animation with smooth easing curve
    _fade = CurvedAnimation(parent: _ac, curve: Curves.easeOutCubic);

    // Slide animation (slight upward motion)
    _slide = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ac, curve: Curves.easeOutCubic));

    // Delay start until first frame for smoother transition
    WidgetsBinding.instance.addPostFrameCallback((_) => _ac.forward());
  }

  /// Disposes the animation controller when the widget is removed from
  /// the widget tree to prevent memory leaks.
  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  /// Navigates the user to the login/authentication screen.
  ///
  /// Route: `/login`
  void _goToLogin() {
    Navigator.of(context).pushNamed('/login');
  }

  /// Navigates the user to the Whiteboard screen.
  ///
  /// Route: `/Whiteboard`
  void _createWhiteboard() {
    Navigator.of(context).pushNamed('/Whiteboard');
  }

  /// Builds the full landing page UI, consisting of:
  ///   - An AppBar with gradient and Login button.
  ///   - A background logo image with gradient overlay.
  ///   - A center-aligned, animated frosted card that welcomes users and
  ///     offers navigation options.
  ///
  /// Returns:
  ///   A [Scaffold] containing the animated landing interface.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // App title
        title: const Text('CollabBoard', style: TextStyle(color: Colors.white)),
        elevation: 0,
        backgroundColor: const Color.fromARGB(255, 0, 0, 0),

         // Adds a vertical blue gradient to the app bar
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.blueAccent, Colors.lightBlue],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),

        // Right-side Login button
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: _goToLogin,  // Navigates to /login
              child: const Text(
                'Login',
                style: TextStyle(color: Colors.white, fontSize: 20),
              ),
            ),
          ),
        ],
      ),
      extendBodyBehindAppBar: true, // Allows background to extend under AppBar

      // Page Body: background layers + animated center card
      body: Stack(
        fit: StackFit.expand,
        children: [
        
          // Background: App logo and gradient overlay
          Image.asset('assets/temppic.png', fit: BoxFit.cover),

          // Gradient overlay for contrast
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.black26, Colors.transparent],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),

          
          // Animated frosted-glass welcome card
          Center(
            child: FadeTransition(
              opacity: _fade,     // Applies fade-in animation
              child: SlideTransition(
                position: _slide,   // Applies slide-up animation
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),  // Rounded card corners
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12), // Glass blur effect
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 40, vertical: 30),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.25),  // Frosted transparency
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.4), // Subtle border glow
                          width: 1.5,
                        ),
                      ),

                      // Card content (text + button)
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Welcome title
                          const Text(
                            'Welcome to CollabBoard',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              shadows: [
                                Shadow(
                                  color: Colors.black54,
                                  offset: Offset(1, 1),
                                  blurRadius: 4,
                                )
                              ],
                            ),
                          ),

                          const SizedBox(height: 30),
                          // Create whiteboard button
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,      // White button
                              foregroundColor: Colors.blueAccent, // Blue text
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 40, vertical: 18),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _createWhiteboard,           // Navigates to /Whiteboard
                            child: const Text(
                              'Create a Whiteboard',
                              style: TextStyle(fontSize: 18),
                            ),
                          ),
                        ],
                      ),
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
}
