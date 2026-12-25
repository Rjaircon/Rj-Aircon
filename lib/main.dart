import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RjAirconApp());
}

class RjAirconApp extends StatelessWidget {
  const RjAirconApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RJ AIRCON',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0878D1)),
        scaffoldBackgroundColor: const Color(0xFFF4F8FC),
        fontFamily: 'Roboto',
      ),
      home: const AdminLoginPage(),
    );
  }
}

class AdminLoginPage extends StatefulWidget {
  const AdminLoginPage({super.key});

  @override
  State<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  final _password = TextEditingController();
  bool _hidePassword = true;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _login() {
    if (_password.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your password')),
      );
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const DashboardPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFEAF6FF), Colors.white, Color(0xFFDCEEFF)],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 12),
                      Container(
                        width: 156,
                        height: 112,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .85),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: const Text(
                          'RJ\nAIRCON',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 31,
                            height: .95,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0878D1),
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 17),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF168CE5), Color(0xFF0755B5)],
                          ),
                          borderRadius: BorderRadius.circular(17),
                          boxShadow: const [
                            BoxShadow(color: Color(0x33005DBB), blurRadius: 15, offset: Offset(0, 7)),
                          ],
                        ),
                        child: const Column(
                          children: [
                            Text('RJ AIRCON', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                            SizedBox(height: 3),
                            Text('Admin Login', style: TextStyle(color: Colors.white, fontSize: 15)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.fromLTRB(22, 25, 22, 22),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: const [
                            BoxShadow(color: Color(0x180B4B80), blurRadius: 24, offset: Offset(0, 10)),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text('Password', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF25384A))),
                            const SizedBox(height: 9),
                            TextField(
                              controller: _password,
                              obscureText: _hidePassword,
                              onSubmitted: (_) => _login(),
                              decoration: InputDecoration(
                                hintText: 'Enter password',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(() => _hidePassword = !_hidePassword),
                                  icon: Icon(_hidePassword ? Icons.visibility_off : Icons.visibility),
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF7FAFD),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: Color(0xFFDCE6EF))),
                                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: Color(0xFFDCE6EF))),
                              ),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              height: 52,
                              child: FilledButton(
                                onPressed: _login,
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF0878D1),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                                ),
                                child: const Text('LOGIN', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1)),
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(onPressed: () {}, child: const Text('Forgot Password?')),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 25),
                      const Text(
                        'RJ AIRCON  /  Service • Sales • Support',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFF58718A), fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                    ],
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

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.memory_rounded, 'PCB Repair', const Color(0xFF0878D1)),
      (Icons.payments_outlined, 'Payments', const Color(0xFF15966B)),
      (Icons.account_balance_wallet_outlined, 'Dues', const Color(0xFFE58A18)),
      (Icons.contacts_outlined, 'Contacts', const Color(0xFF7955B8)),
      (Icons.settings_outlined, 'Settings', const Color(0xFF607D8B)),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('RJ AIRCON', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const AdminLoginPage()),
            ),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: GridView.builder(
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, crossAxisSpacing: 14, mainAxisSpacing: 14, childAspectRatio: 1.12,
          ),
          itemBuilder: (context, index) {
            final item = items[index];
            return Card(
              elevation: 1,
              color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19)),
              child: InkWell(
                borderRadius: BorderRadius.circular(19),
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${item.$2} screen is next to be built')),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircleAvatar(radius: 29, backgroundColor: item.$3.withValues(alpha: .12), child: Icon(item.$1, color: item.$3, size: 30)),
                    const SizedBox(height: 13),
                    Text(item.$2, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
