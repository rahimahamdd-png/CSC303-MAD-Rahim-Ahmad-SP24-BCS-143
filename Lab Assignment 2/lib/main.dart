import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ============================================================
// Rahim Ahmad — SP24-BCS-143
// BSCS Semester 6th, Section A
// COMSATS University Vehari Campus
// CSC303 Mobile Application Development — Lab Assignment 2
// Registration & Login System using Supabase Authentication
// ============================================================

// TODO (Rahim): Paste YOUR OWN Supabase project values here.
// Supabase Dashboard -> your project -> Settings -> API
//   SUPABASE_URL      = "Project URL"
//   SUPABASE_ANON_KEY = "anon public" key
// Never share your service_role key in a mobile app.
//
// DEMO MODE: while the placeholders below are unchanged, the app runs a
// clearly-labelled LOCAL demo auth (register/login/home/logout stored on
// this device with SharedPreferences) so every screen works before keys
// are added. Paste real keys and the same screens use Supabase Auth.
const String supabaseUrl = 'YOUR_SUPABASE_URL';
const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';

bool get _isConfigured =>
    !supabaseUrl.contains('YOUR_') && !supabaseAnonKey.contains('YOUR_');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (_isConfigured) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  }
  runApp(const LabAssignment2App());
}

SupabaseClient get supabase => Supabase.instance.client;

class LabAssignment2App extends StatelessWidget {
  const LabAssignment2App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Registration & Login System',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: _isConfigured ? const AuthGate() : const DemoAuthGate(),
    );
  }
}

// ------------------------- Demo mode (local auth) -------------------------
//
// Used ONLY while supabaseUrl/supabaseAnonKey above are placeholders.
// Accounts live in SharedPreferences on this device: no server, no email
// confirmation, and passwords are stored as plain text — so never use a
// real password in demo mode. Real Supabase Auth hashes passwords on the
// server; paste real keys above to switch to it.

class DemoUser {
  const DemoUser({required this.email, required this.id});
  final String email;
  final String id;
}

class DemoAuthException implements Exception {
  const DemoAuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

class DemoAuth {
  DemoAuth._();

  static const String usersKey = 'demo_users_v1';
  static const String sessionKey = 'demo_session_email_v1';

  static Future<Map<String, dynamic>> _users(SharedPreferences prefs) async {
    final raw = prefs.getString(usersKey);
    if (raw == null || raw.isEmpty) return <String, dynamic>{};
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  static Future<DemoUser> register(String email, String password) async {
    final prefs = await SharedPreferences.getInstance();
    final users = await _users(prefs);
    final key = email.trim().toLowerCase();
    if (users.containsKey(key)) {
      throw const DemoAuthException(
        'User already registered (demo mode). Please log in.',
      );
    }
    final id = 'demo-user-${(users.length + 1).toString().padLeft(3, '0')}';
    users[key] = <String, String>{'password': password, 'id': id};
    await prefs.setString(usersKey, jsonEncode(users));
    return DemoUser(email: key, id: id);
  }

  static Future<DemoUser> login(String email, String password) async {
    final prefs = await SharedPreferences.getInstance();
    final users = await _users(prefs);
    final key = email.trim().toLowerCase();
    final record = users[key] as Map<String, dynamic>?;
    if (record == null || record['password'] != password) {
      throw const DemoAuthException(
        'Invalid login credentials (demo mode). '
        'Check your email/password, or register first.',
      );
    }
    await prefs.setString(sessionKey, key);
    return DemoUser(email: key, id: record['id'] as String);
  }

  static Future<DemoUser?> currentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(sessionKey);
    if (email == null) return null;
    final users = await _users(prefs);
    final record = users[email] as Map<String, dynamic>?;
    if (record == null) return null;
    return DemoUser(email: email, id: record['id'] as String);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(sessionKey);
  }
}

/// Banner shown on every screen in demo mode so local demo accounts are
/// never mistaken for real Supabase authentication.
class DemoModeBanner extends StatelessWidget {
  const DemoModeBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.amber.shade200,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.shade700),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline, color: Colors.black87, size: 22),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Demo mode — add Supabase keys in lib/main.dart. '
              'Local accounts only, stored on this device. '
              'Do not use a real password.',
              style: TextStyle(
                color: Colors.black87,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Demo-mode equivalent of [AuthGate]: restores the local session on
/// start, then shows Home (logged in) or Login (logged out).
class DemoAuthGate extends StatefulWidget {
  const DemoAuthGate({super.key});

  @override
  State<DemoAuthGate> createState() => _DemoAuthGateState();
}

class _DemoAuthGateState extends State<DemoAuthGate> {
  DemoUser? _user;
  bool _checkingSession = true;

  @override
  void initState() {
    super.initState();
    DemoAuth.currentUser().then((user) {
      if (mounted) {
        setState(() {
          _user = user;
          _checkingSession = false;
        });
      }
    });
  }

  Future<void> _logout() async {
    await DemoAuth.logout();
    if (!mounted) return;
    setState(() => _user = null);
    showMessage(context, 'Logged out successfully. (Demo mode)');
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingSession) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_user != null) {
      return HomeScreen(demoUser: _user, onDemoLogout: _logout);
    }
    return LoginScreen(
      onDemoLogin: (user) => setState(() => _user = user),
    );
  }
}

/// Checks the saved session on start and listens to auth changes.
/// Logged in  -> HomeScreen
/// Logged out -> LoginScreen
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<AuthState>? _subscription;
  Session? _session;

  @override
  void initState() {
    super.initState();
    // Session check on start: a previously logged-in user stays logged in.
    _session = supabase.auth.currentSession;
    _subscription = supabase.auth.onAuthStateChange.listen((data) {
      if (mounted) {
        setState(() => _session = data.session);
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_session != null) {
      return const HomeScreen();
    }
    return const LoginScreen();
  }
}

// ------------------------- Validation helpers -------------------------

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Email is required';
  final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  if (!emailRegex.hasMatch(email)) return 'Enter a valid email address';
  return null;
}

String? validatePassword(String? value) {
  final password = value ?? '';
  if (password.isEmpty) return 'Password is required';
  if (password.length < 6) {
    return 'Weak password: use at least 6 characters';
  }
  return null;
}

void showMessage(BuildContext context, String message,
    {bool isError = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.red.shade700 : Colors.teal.shade700,
      behavior: SnackBarBehavior.floating,
    ),
  );
}

Widget headerBlock(String title, String subtitle) {
  return Column(
    children: [
      const CircleAvatar(
        radius: 38,
        backgroundColor: Colors.teal,
        child: Icon(Icons.school, size: 42, color: Colors.white),
      ),
      const SizedBox(height: 14),
      Text(
        title,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 6),
      Text(
        subtitle,
        style: const TextStyle(color: Colors.black54),
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 8),
      const Text(
        'Rahim Ahmad — SP24-BCS-143\nCSC303 Mobile Application Development',
        style: TextStyle(fontSize: 12, color: Colors.black45),
        textAlign: TextAlign.center,
      ),
    ],
  );
}

// ------------------------- Registration -------------------------

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      if (!_isConfigured) {
        // Demo mode: create the local account, explain that no email
        // confirmation exists without Supabase, then go to Login.
        await DemoAuth.register(
          _emailController.text.trim(),
          _passwordController.text,
        );
        if (!mounted) return;
        setState(() => _loading = false);
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Registered (Demo Mode)'),
            content: const Text(
              'Your demo account was created on this device only.\n\n'
              'No confirmation email was sent — email confirmation '
              'works only with real Supabase keys (add them in '
              'lib/main.dart). Please log in with your new account.',
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Go to Login'),
              ),
            ],
          ),
        );
        if (mounted) Navigator.of(context).pop();
        return;
      }
      final response = await supabase.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted) return;
      if (response.session == null) {
        // Email confirmation is enabled in Supabase.
        showMessage(
          context,
          'Registration successful! Please check your email and confirm '
          'your account, then log in.',
        );
        Navigator.of(context).pop();
      } else {
        showMessage(context, 'Registration successful! Welcome.');
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on DemoAuthException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    } on AuthException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    } catch (e) {
      if (mounted) {
        showMessage(context, 'Registration failed: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                headerBlock(
                  'Registration',
                  'Create your account with email and password',
                ),
                if (!_isConfigured) ...[
                  const SizedBox(height: 16),
                  const DemoModeBanner(),
                ],
                const SizedBox(height: 28),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    hintText: 'example@gmail.com',
                    prefixIcon: Icon(Icons.email),
                  ),
                  validator: validateEmail,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    hintText: 'Minimum 6 characters',
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePassword
                          ? Icons.visibility
                          : Icons.visibility_off),
                      onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: validatePassword,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _confirmController,
                  obscureText: _obscureConfirm,
                  decoration: InputDecoration(
                    labelText: 'Confirm Password',
                    hintText: 'Re-enter your password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_obscureConfirm
                          ? Icons.visibility
                          : Icons.visibility_off),
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please confirm your password';
                    }
                    if (value != _passwordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _loading ? null : _register,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Register'),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => Navigator.of(context).pop(),
                  child: const Text('Already have an account? Login'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------- Login -------------------------

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.onDemoLogin});

  /// Demo mode only: called with the local user after a successful
  /// local login so [DemoAuthGate] can show the Home screen.
  final void Function(DemoUser user)? onDemoLogin;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      if (!_isConfigured) {
        final user = await DemoAuth.login(
          _emailController.text.trim(),
          _passwordController.text,
        );
        if (!mounted) return;
        showMessage(context, 'Login successful! Welcome back. (Demo mode)');
        widget.onDemoLogin?.call(user);
        return;
      }
      await supabase.auth.signInWithPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      if (mounted) showMessage(context, 'Login successful! Welcome back.');
      // AuthGate listens to onAuthStateChange and opens HomeScreen.
    } on DemoAuthException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    } on AuthException catch (e) {
      if (mounted) showMessage(context, e.message, isError: true);
    } catch (e) {
      if (mounted) showMessage(context, 'Login failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                headerBlock(
                  'Welcome Back',
                  'Login with your registered email and password',
                ),
                if (!_isConfigured) ...[
                  const SizedBox(height: 16),
                  const DemoModeBanner(),
                ],
                const SizedBox(height: 28),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    hintText: 'example@gmail.com',
                    prefixIcon: Icon(Icons.email),
                  ),
                  validator: validateEmail,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePassword
                          ? Icons.visibility
                          : Icons.visibility_off),
                      onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: validatePassword,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _loading ? null : _login,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Login'),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const RegistrationScreen(),
                            ),
                          ),
                  child: const Text('New user? Create an account'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------- Home -------------------------

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.demoUser, this.onDemoLogout});

  /// Non-null in demo mode: the locally stored demo account.
  final DemoUser? demoUser;
  final Future<void> Function()? onDemoLogout;

  Future<void> _logout(BuildContext context) async {
    if (!_isConfigured) {
      await onDemoLogout?.call();
      return;
    }
    try {
      await supabase.auth.signOut();
      if (context.mounted) {
        showMessage(context, 'Logged out successfully.');
      }
      // AuthGate receives the signed-out event and shows LoginScreen.
    } on AuthException catch (e) {
      if (context.mounted) showMessage(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _isConfigured ? supabase.auth.currentUser : null;
    final email = demoUser?.email ?? user?.email ?? 'Not available';
    final userId = demoUser?.id ?? user?.id ?? 'Not available';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_isConfigured) ...[
              const DemoModeBanner(),
              const SizedBox(height: 16),
            ],
            const CircleAvatar(
              radius: 42,
              backgroundColor: Colors.teal,
              child: Icon(Icons.person, size: 48, color: Colors.white),
            ),
            const SizedBox(height: 18),
            const Text(
              'Login Successful!',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Card(
              child: ListTile(
                leading: const Icon(Icons.email, color: Colors.teal),
                title: const Text('Logged-in Email'),
                subtitle: Text(email),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.badge, color: Colors.teal),
                title: Text(demoUser != null ? 'User ID (demo)' : 'User ID'),
                subtitle: SelectableText(userId),
              ),
            ),
            const SizedBox(height: 12),
            const Card(
              child: ListTile(
                leading: Icon(Icons.school, color: Colors.teal),
                title: Text('Student'),
                subtitle: Text(
                  'Rahim Ahmad — SP24-BCS-143\n'
                  'BSCS Semester 6th, Section A\n'
                  'COMSATS University Vehari Campus',
                ),
              ),
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: () => _logout(context),
              icon: const Icon(Icons.logout),
              label: const Text('Logout'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
