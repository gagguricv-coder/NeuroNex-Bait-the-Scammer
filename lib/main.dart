
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_options.dart';
import 'services/scam_store.dart';
import 'screens/simulated_chat_screen.dart';
import 'screens/ai_risk_analysis_screen.dart';
import 'screens/smart_alerts_screen.dart';
import 'screens/incident_reports_screen.dart';

const Color primaryColor = Color(0xFF8B7CFF);
const Color cardColor = Color(0xFF171E33);
const Color bgColor = Color(0xFF0B1020);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const NeuroNexApp());
}

class NeuroNexApp extends StatelessWidget {
  const NeuroNexApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NeuroNex ScamShield',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bgColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const WelcomeScreen(),
    );
  }
}

// WELCOME SCREEN

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(26),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.shield_rounded,
                  size: 100,
                  color: primaryColor,
                ),
                const SizedBox(height: 25),
                const Text(
                  'NEURONEX SCAMSHIELD',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Your AI-powered digital safety assistant',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 45),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const LoginScreen(),
                      ),
                    ),
                    child: const Text('Get Started'),
                  ),
                ),
                const SizedBox(height: 18),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const RegisterScreen(),
                    ),
                  ),
                  child: const Text('Create a new account'),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Think Before You Trust. Detect Before You Lose.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// LOGIN SCREEN

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();

  bool hidePassword = true;
  bool loading = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  void message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> login() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      message('Please enter email and password.');
      return;
    }

    setState(() => loading = true);

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const DashboardScreen(),
        ),
        (_) => false,
      );
    } on FirebaseAuthException catch (e) {
      message(e.message ?? 'Login failed.');
    } catch (_) {
      message(
        'Something went wrong. Check your internet connection.',
      );
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(25),
          children: [
            const Icon(
              Icons.shield_rounded,
              size: 65,
              color: primaryColor,
            ),
            const SizedBox(height: 24),
            const Text(
              'Welcome Back!',
              style: TextStyle(
                fontSize: 29,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Login to continue your digital protection.',
              style: TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 30),
            const Text('Email Address'),
            const SizedBox(height: 8),
            TextField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                hintText: 'Enter your email',
                prefixIcon: Icon(Icons.email_outlined),
                filled: true,
                fillColor: cardColor,
              ),
            ),
            const SizedBox(height: 20),
            const Text('Password'),
            const SizedBox(height: 8),
            TextField(
              controller: password,
              obscureText: hidePassword,
              decoration: InputDecoration(
                hintText: 'Enter your password',
                prefixIcon: const Icon(Icons.lock_outline),
                filled: true,
                fillColor: cardColor,
                suffixIcon: IconButton(
                  icon: Icon(
                    hidePassword
                        ? Icons.visibility_off
                        : Icons.visibility,
                  ),
                  onPressed: () {
                    setState(() {
                      hidePassword = !hidePassword;
                    });
                  },
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () async {
                  if (email.text.trim().isEmpty) {
                    message('Enter your email address first.');
                    return;
                  }

                  try {
                    await FirebaseAuth.instance
                        .sendPasswordResetEmail(
                      email: email.text.trim(),
                    );

                    message(
                      'Password reset link sent to your email.',
                    );
                  } on FirebaseAuthException catch (e) {
                    message(
                      e.message ?? 'Could not send reset email.',
                    );
                  }
                },
                child: const Text('Forgot Password?'),
              ),
            ),
            const SizedBox(height: 15),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: loading ? null : login,
                child: loading
                    ? const CircularProgressIndicator()
                    : const Text('Login'),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const RegisterScreen(),
                ),
              ),
              child: const Text(
                "Don't have an account? Sign Up",
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// REGISTER SCREEN

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();

  bool hidePassword = true;
  bool hideConfirm = true;
  bool loading = false;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  void message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> register() async {
    if ([name.text, email.text, password.text, confirm.text]
        .any((v) => v.trim().isEmpty)) {
      message('Please fill all fields.');
      return;
    }

    if (password.text.length < 6) {
      message('Password must contain at least 6 characters.');
      return;
    }

    if (password.text != confirm.text) {
      message('Passwords do not match.');
      return;
    }

    setState(() => loading = true);

    try {
      final result =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );

      await result.user?.updateDisplayName(name.text.trim());

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const DashboardScreen(),
        ),
        (_) => false,
      );
    } on FirebaseAuthException catch (e) {
      message(e.message ?? 'Registration failed.');
    } catch (_) {
      message('Something went wrong. Please try again.');
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Widget field(
    String label,
    String hint,
    TextEditingController controller, {
    bool obscure = false,
    VoidCallback? toggle,
    TextInputType? type,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            obscureText: obscure,
            keyboardType: type,
            decoration: InputDecoration(
              hintText: hint,
              filled: true,
              fillColor: cardColor,
              prefixIcon: Icon(
                label == 'Email Address'
                    ? Icons.email_outlined
                    : label.contains('Password')
                        ? Icons.lock_outline
                        : Icons.person_outline,
              ),
              suffixIcon: toggle == null
                  ? null
                  : IconButton(
                      onPressed: toggle,
                      icon: Icon(
                        obscure
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(25),
          children: [
            const Icon(
              Icons.person_add_alt_1,
              size: 60,
              color: primaryColor,
            ),
            const SizedBox(height: 20),
            const Text(
              'Create Account',
              style: TextStyle(
                fontSize: 29,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Join us and stay protected from online scams.',
              style: TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 28),
            field(
              'Full Name',
              'Enter your full name',
              name,
            ),
            field(
              'Email Address',
              'Enter your email',
              email,
              type: TextInputType.emailAddress,
            ),
            field(
              'Password',
              'Create a password',
              password,
              obscure: hidePassword,
              toggle: () {
                setState(() {
                  hidePassword = !hidePassword;
                });
              },
            ),
            field(
              'Confirm Password',
              'Re-enter your password',
              confirm,
              obscure: hideConfirm,
              toggle: () {
                setState(() {
                  hideConfirm = !hideConfirm;
                });
              },
            ),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: loading ? null : register,
                child: loading
                    ? const CircularProgressIndicator()
                    : const Text('Create Account'),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Already have an account? Login',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// DASHBOARD SCREEN

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    ScamStore.instance.startListening();
  }

  @override
  void dispose() {
    ScamStore.instance.stopListening();
    super.dispose();
  }

  void open(BuildContext context, Widget screen) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    final displayName =
        user?.displayName?.trim().isNotEmpty == true
            ? user!.displayName!
            : 'User';

    return Scaffold(
      appBar: AppBar(
        title: const Text('NeuroNex ScamShield'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();

              ScamStore.instance.stopListening();

              if (!mounted) return;

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => const WelcomeScreen(),
                ),
                (_) => false,
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            const Icon(
              Icons.shield_rounded,
              size: 60,
              color: primaryColor,
            ),
            const SizedBox(height: 18),
            Text(
              'Welcome, $displayName!',
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your digital protection starts here.',
              style: TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 25),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(17),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.security,
                    color: primaryColor,
                    size: 32,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Scam Protection',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Stay alert and protect yourself from online scams.',
                    style: TextStyle(color: Colors.white60),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Your protection tools',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            _tool(
              context,
              Icons.chat_bubble_outline,
              'Simulated Scam Chat',
              'Test suspicious conversations safely.',
              () => open(
                context,
                const SimulatedChatScreen(),
              ),
            ),
            _tool(
              context,
              Icons.analytics_outlined,
              'AI Risk Analysis',
              'Review risk scores and message analysis.',
              () => open(
                context,
                const AiRiskAnalysisScreen(),
              ),
            ),
            _tool(
              context,
              Icons.notifications_active_outlined,
              'Smart Alerts',
              'View suspicious message warnings.',
              () => open(
                context,
                const SmartAlertsScreen(),
              ),
            ),
            _tool(
              context,
              Icons.receipt_long_outlined,
              'Incident Reports',
              'Review your recorded incidents.',
              () => open(
                context,
                const IncidentReportsScreen(),
              ),
            ),
            const SizedBox(height: 20),
            const Center(
              child: Text(
                'NeuroNex Team',
                style: TextStyle(color: Colors.white38),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tool(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return Card(
      color: cardColor,
      margin: const EdgeInsets.only(bottom: 11),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 7,
        ),
        leading: Icon(
          icon,
          color: primaryColor,
          size: 29,
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 12,
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 15,
          color: Colors.white38,
        ),
        onTap: onTap,
      ),
    );
  }
}
