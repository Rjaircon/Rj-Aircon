import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const RjAirconApp());
}

class RjAirconApp extends StatelessWidget {
  const RjAirconApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'RJ AIRCON',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0878D1)),
      scaffoldBackgroundColor: const Color(0xFFF4F8FC),
      fontFamily: 'Roboto',
    ),
    home: const AuthGate(),
  );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: FirebaseAuth.instance.authStateChanges(),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return snapshot.data == null ? const AdminLoginPage() : const SecureDashboardGate();
    },
  );
}

class AdminLoginPage extends StatefulWidget {
  const AdminLoginPage({super.key});
  @override
  State<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  final _email = TextEditingController(text: 'rjaircon.knr@gmail.com');
  final _password = TextEditingController();
  bool _busy = false, _showPassword = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _login() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      _message('Enter email and password');
      return;
    }
    setState(() => _busy = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _email.text.trim(),
        password: _password.text,
      );
    } on FirebaseAuthException catch (e) {
      _message(e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential'
          ? 'Email or password is incorrect'
          : (e.message ?? 'Login failed'));
    } catch (_) {
      _message('Login failed. Check your internet connection.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      _message('Enter your admin email first');
      return;
    }
    setState(() => _busy = true);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      _message('Password reset email sent. Check Inbox and Spam.');
    } on FirebaseAuthException catch (e) {
      _message(e.message ?? 'Could not send password reset email');
    } catch (_) {
      _message('Could not send reset email. Check your internet connection.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(children: [
      const Positioned.fill(child: DecoratedBox(
        decoration: BoxDecoration(gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFFEAF6FF), Colors.white, Color(0xFFDCEEFF)],
        )),
      )),
      SafeArea(child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 230, height: 155, padding: const EdgeInsets.all(5),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .9), borderRadius: BorderRadius.circular(20)),
              child: Image.asset('rj_aircon_logo.png', fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Text('RJ AIRCON', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold))),
            ),
            const SizedBox(height: 24),
            Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 17),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF168CE5), Color(0xFF0755B5)]),
                borderRadius: BorderRadius.circular(17),
                boxShadow: const [BoxShadow(color: Color(0x33005DBB), blurRadius: 15, offset: Offset(0, 7))],
              ),
              child: const Column(children: [
                Text('RJ AIRCON', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                SizedBox(height: 3),
                Text('Admin Login', style: TextStyle(color: Colors.white, fontSize: 15)),
              ]),
            ),
            const SizedBox(height: 18),
            Container(padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22),
                boxShadow: const [BoxShadow(color: Color(0x180B4B80), blurRadius: 24, offset: Offset(0, 10))]),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('Admin Email', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF25384A))),
                const SizedBox(height: 8),
                TextField(controller: _email, keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(prefixIcon: const Icon(Icons.email_outlined),
                    filled: true, fillColor: const Color(0xFFF7FAFD),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)))),
                const SizedBox(height: 15),
                const Text('Password', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF25384A))),
                const SizedBox(height: 8),
                TextField(controller: _password, obscureText: !_showPassword,
                  onSubmitted: (_) => _busy ? null : _login(),
                  decoration: InputDecoration(prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: _showPassword ? 'Hide password' : 'Show password',
                      onPressed: () => setState(() => _showPassword = !_showPassword),
                      icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility)),
                    filled: true, fillColor: const Color(0xFFF7FAFD),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)))),
                const SizedBox(height: 18),
                SizedBox(height: 52, child: FilledButton(
                  onPressed: _busy ? null : _login,
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0878D1), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
                  child: _busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('LOGIN', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1)))),
                Align(alignment: Alignment.centerRight,
                  child: TextButton(onPressed: _busy ? null : _forgotPassword, child: const Text('Forgot Password?'))),
              ]),
            ),
            const SizedBox(height: 25),
            const Text('RJ AIRCON  /  Service • Sales • Support', textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF58718A), fontSize: 12, fontWeight: FontWeight.w500)),
          ]),
        ),
      ))),
    ]),
  );
}

class SecureDashboardGate extends StatefulWidget {
  const SecureDashboardGate({super.key});
  @override State<SecureDashboardGate> createState() => _SecureDashboardGateState();
}
class _SecureDashboardGateState extends State<SecureDashboardGate> {
  bool _loading = true, _locked = false;
  String _pin = '';
  final _entry = TextEditingController();
  Timer? _logoutTimer;
  @override void initState() { super.initState(); _prepare(); }
  Future<void> _prepare() async {
    final p = await SharedPreferences.getInstance();
    final enabled = p.getBool('rj_pin_enabled') ?? false;
    _pin = p.getString('rj_local_pin') ?? '';
    final minutes = p.getInt('rj_auto_logout_minutes') ?? 0;
    _locked = enabled && _pin.isNotEmpty;
    if (minutes > 0) _logoutTimer = Timer(Duration(minutes: minutes), () async => FirebaseAuth.instance.signOut());
    if (mounted) setState(() => _loading = false);
  }
  @override void dispose() { _logoutTimer?.cancel(); _entry.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child:CircularProgressIndicator()));
    if (!_locked) return const DashboardPage();
    return Scaffold(backgroundColor: const Color(0xFFEAF4FF), body: Center(child: Card(
      margin: const EdgeInsets.all(24), child: Padding(padding: const EdgeInsets.all(22),
      child: Column(mainAxisSize:MainAxisSize.min, children:[
        const Text('RJ AIRCON',style:TextStyle(fontSize:23,fontWeight:FontWeight.bold)),
        const SizedBox(height:12), const Text('Enter App PIN'),
        TextField(controller:_entry, obscureText:true, keyboardType:TextInputType.number,
          decoration:const InputDecoration(labelText:'PIN',border:OutlineInputBorder())),
        const SizedBox(height:14),
        FilledButton(onPressed:(){if(_entry.text==_pin){setState(()=>_locked=false);}else{ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Incorrect PIN')));}},
          child:const Text('UNLOCK')),
      ]),
    ))));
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
      appBar: AppBar(title: const Text('RJ AIRCON', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        actions: [IconButton(tooltip: 'Logout', onPressed: () async {
          await FirebaseAuth.instance.signOut();
        }, icon: const Icon(Icons.logout_rounded))]),
      body: Padding(padding: const EdgeInsets.all(18), child: GridView.builder(
        itemCount: items.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 14, mainAxisSpacing: 14, childAspectRatio: 1.12),
        itemBuilder: (context, index) {
          final item = items[index];
          return Card(elevation: 1, color: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19)),
            child: InkWell(borderRadius: BorderRadius.circular(19), onTap: () {
              if (item.$2 == 'PCB Repair') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const PcbRepairPage()));
              } else if (item.$2 == 'Settings') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const PasswordSettingsPage()));
              } else {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${item.$2} screen is planned next')));
              }
            }, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              CircleAvatar(radius: 29, backgroundColor: item.$3.withValues(alpha: .12), child: Icon(item.$1, color: item.$3, size: 30)),
              const SizedBox(height: 13),
              Text(item.$2, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ])),
          );
        },
      )),
    );
  }
}

class PasswordSettingsPage extends StatefulWidget {
  const PasswordSettingsPage({super.key});
  @override
  State<PasswordSettingsPage> createState() => _PasswordSettingsPageState();
}

class _PasswordSettingsPageState extends State<PasswordSettingsPage> {
  final _current = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false, _show = false;

  @override
  void dispose() {
    _current.dispose();
    _newPassword.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> _sendResetEmail() async {
    final email = FirebaseAuth.instance.currentUser?.email;
    if (email == null || email.isEmpty) {
      _message('Please login again and retry');
      return;
    }
    setState(() => _busy = true);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      _message('Password reset email sent. Check Inbox and Spam.');
    } on FirebaseAuthException catch (e) {
      _message(e.message ?? 'Could not send password reset email');
    } catch (_) {
      _message('Could not send reset email. Check your internet connection.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _changePassword() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) {
      _message('Please login again and retry');
      return;
    }
    if (_current.text.isEmpty || _newPassword.text.length < 6) {
      _message('Enter current password and a new password (at least 6 characters)');
      return;
    }
    if (_newPassword.text != _confirm.text) {
      _message('New password and confirm password do not match');
      return;
    }
    setState(() => _busy = true);
    try {
      final credential = EmailAuthProvider.credential(
        email: user.email!, password: _current.text,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(_newPassword.text);
      _current.clear();
      _newPassword.clear();
      _confirm.clear();
      _message('Login password changed successfully');
    } on FirebaseAuthException catch (e) {
      _message(e.code == 'wrong-password' || e.code == 'invalid-credential'
          ? 'Current password is incorrect'
          : (e.message ?? 'Could not change password'));
    } catch (_) {
      _message('Could not change password. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _passwordField(String label, TextEditingController controller) =>
    Padding(padding: const EdgeInsets.only(bottom: 14), child: TextField(
      controller: controller, obscureText: !_show,
      decoration: InputDecoration(
        labelText: label, prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          onPressed: () => setState(() => _show = !_show),
          icon: Icon(_show ? Icons.visibility_off : Icons.visibility),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true, fillColor: Colors.white,
      ),
    ));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Login & Security'), backgroundColor: Colors.white),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Change Login Password',
        style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      const Text('Use your current password to set a new password for this account.'),
      const SizedBox(height: 20),
      _passwordField('Current Password', _current),
      _passwordField('New Password', _newPassword),
      _passwordField('Confirm New Password', _confirm),
      const SizedBox(height: 8),
      SizedBox(height: 50, child: FilledButton(
        onPressed: _busy ? null : _changePassword,
        child: _busy
          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          : const Text('SAVE PASSWORD'),
      )),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: _busy ? null : _sendResetEmail,
        icon: const Icon(Icons.email_outlined),
        label: const Text('SEND PASSWORD RESET EMAIL'),
      ),
      const SizedBox(height: 24),
      const MonthCodeSettings(),
      const AppSecuritySettings(),
    ]),
  );
}

class AppSecuritySettings extends StatefulWidget {
  const AppSecuritySettings({super.key});
  @override State<AppSecuritySettings> createState() => _AppSecuritySettingsState();
}
class _AppSecuritySettingsState extends State<AppSecuritySettings> {
  bool _pinOn=false, _loading=true;
  int _minutes=0;
  @override void initState(){super.initState();_load();}
  Future<void> _load() async {final p=await SharedPreferences.getInstance();if(mounted)setState((){_pinOn=p.getBool('rj_pin_enabled')??false;_minutes=p.getInt('rj_auto_logout_minutes')??0;_loading=false;});}
  Future<void> _togglePin(bool value) async {
    final p=await SharedPreferences.getInstance();
    if(value){
      final c=TextEditingController();
      final pin=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(
        title:const Text('Set App PIN'),content:TextField(controller:c,obscureText:true,keyboardType:TextInputType.number,maxLength:8,decoration:const InputDecoration(labelText:'New PIN')),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,c.text),child:const Text('Save'))]));
      c.dispose();if(pin==null||pin.length<4){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('PIN must be at least 4 digits')));return;}
      await p.setString('rj_local_pin',pin);
    }
    await p.setBool('rj_pin_enabled',value);if(mounted)setState(()=>_pinOn=value);
  }
  Future<void> _changePin() async {
    final p=await SharedPreferences.getInstance();final c=TextEditingController();
    final pin=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Change App PIN'),
      content:TextField(controller:c,obscureText:true,keyboardType:TextInputType.number,maxLength:8,decoration:const InputDecoration(labelText:'New PIN')),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,c.text),child:const Text('Save'))]));
    c.dispose();if(pin!=null&&pin.length>=4){await p.setString('rj_local_pin',pin);if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('App PIN updated')));}
  }
  @override Widget build(BuildContext context)=>Card(color:Colors.white,child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    const Text('App Security',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
    if(_loading)const Center(child:CircularProgressIndicator()) else ...[
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('PIN Protection'),subtitle:Text(_pinOn?'ON':'OFF'),value:_pinOn,onChanged:_togglePin),
      if(_pinOn)Align(alignment:Alignment.centerLeft,child:TextButton.icon(onPressed:_changePin,icon:const Icon(Icons.lock_reset),label:const Text('Change App PIN'))),
      const Divider(),const Text('Auto Logout'),
      DropdownButtonFormField<int>(value:_minutes,decoration:const InputDecoration(labelText:'Logout after',border:OutlineInputBorder()),
        items:const [DropdownMenuItem(value:0,child:Text('OFF')),DropdownMenuItem(value:5,child:Text('5 minutes')),DropdownMenuItem(value:10,child:Text('10 minutes')),DropdownMenuItem(value:15,child:Text('15 minutes')),DropdownMenuItem(value:30,child:Text('30 minutes')),DropdownMenuItem(value:60,child:Text('60 minutes'))],
        onChanged:(v)async{if(v==null)return;final p=await SharedPreferences.getInstance();await p.setInt('rj_auto_logout_minutes',v);if(mounted)setState(()=>_minutes=v);}),
    ],
  ])));
}

class MonthCodeSettings extends StatefulWidget {
  const MonthCodeSettings({super.key});
  @override
  State<MonthCodeSettings> createState() => _MonthCodeSettingsState();
}

class _MonthCodeSettingsState extends State<MonthCodeSettings> {
  static const _defaults = ['J', 'F', 'M', 'A', 'M', 'JN', 'JL', 'AG', 'S', 'O', 'N', 'D'];
  static const _months = ['January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'];
  late final List<TextEditingController> _codes;
  bool _loading = true, _saving = false;

  @override
  void initState() {
    super.initState();
    _codes = List.generate(12, (i) => TextEditingController(text: _defaults[i]));
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('rj_aircon_month_codes');
    if (saved != null && saved.length == 12) {
      for (var i = 0; i < 12; i++) _codes[i].text = saved[i];
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    for (final c in _codes) { c.dispose(); }
    super.dispose();
  }

  Future<void> _save() async {
    final values = _codes.map((c) => c.text.trim()).toList();
    if (values.any((v) => v.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a code for all 12 months')));
      return;
    }
    setState(() => _saving = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('rj_aircon_month_codes', values);
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Month codes saved')));
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Month Codes (DD/CODE)',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text('Change the code used for each month in the automatic date code.'),
        if (_loading) const Padding(
          padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))
        else ...[
          for (var i = 0; i < 12; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: TextField(
                controller: _codes[i],
                decoration: InputDecoration(
                  labelText: _months[i],
                  hintText: _defaults[i],
                  isDense: true,
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save),
            label: Text(_saving ? 'Saving...' : 'Save Month Codes'),
          ),
        ],
      ]),
    ),
  );
}

class RepairRecord {
  RepairRecord({
    required this.id, required this.serial, required this.dateCode, required this.date,
    required this.name, required this.phone, required this.boardType, required this.company,
    required this.problem, required this.errorCode, required this.remarks, required this.status,
    required this.total, required this.paid, required this.history, required this.deliveryDate,
  });

  final String id;
  String serial, dateCode, date, deliveryDate, name, phone, boardType, company, problem, errorCode, remarks, status;
  double total, paid;
  List<String> history;
  double get due => (total - paid).clamp(0, double.infinity).toDouble();

  Map<String, dynamic> toJson() => {
    'id': id, 'serial': serial, 'dateCode': dateCode, 'date': date, 'name': name,
    'phone': phone, 'boardType': boardType, 'company': company, 'problem': problem,
    'errorCode': errorCode, 'remarks': remarks, 'status': status, 'total': total,
    'paid': paid, 'history': history, 'deliveryDate': deliveryDate,
  };

  factory RepairRecord.fromJson(Map<String, dynamic> j) => RepairRecord(
    id: j['id'] ?? '', serial: j['serial'] ?? '', dateCode: j['dateCode'] ?? '',
    date: j['date'] ?? '', deliveryDate: j['deliveryDate'] ?? '', name: j['name'] ?? '', phone: j['phone'] ?? '',
    boardType: j['boardType'] ?? '', company: j['company'] ?? '', problem: j['problem'] ?? '',
    errorCode: j['errorCode'] ?? '', remarks: j['remarks'] ?? '', status: j['status'] ?? 'Pending',
    total: (j['total'] as num?)?.toDouble() ?? 0, paid: (j['paid'] as num?)?.toDouble() ?? 0,
    history: List<String>.from(j['history'] ?? const []),
  );
}

class PcbRepairPage extends StatefulWidget {
  const PcbRepairPage({super.key});
  @override
  State<PcbRepairPage> createState() => _PcbRepairPageState();
}

class _PcbRepairPageState extends State<PcbRepairPage> {
  final List<RepairRecord> _records = [];
  bool _loading = true;
  final TextEditingController _searchController = TextEditingController();
  String _statusFilter = 'All';
  DateTime? _selectedDate;
  static const _storageKey = 'rj_aircon_pcb_records';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    _records.clear();
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as List;
        _records.addAll(decoded.map((e) => RepairRecord.fromJson(Map<String, dynamic>.from(e))));
      } catch (_) {}
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_records.map((e) => e.toJson()).toList()));
  }

  String _nextSerial() {
    var maxNumber = 600;
    for (final r in _records) {
      final n = int.tryParse(r.serial.replaceAll(RegExp(r'[^0-9]'), ''));
      if (n != null && n > maxNumber) maxNumber = n;
    }
    return 'P${maxNumber + 1}';
  }

  String _dateCode(DateTime d, List<String> codes) {
    return '${d.day}/${codes[d.month - 1]}';
  }

  Future<void> _openForm([RepairRecord? record]) async {
    final prefs = await SharedPreferences.getInstance();
    final codes = prefs.getStringList('rj_aircon_month_codes') ??
        ['J', 'F', 'M', 'A', 'M', 'JN', 'JL', 'AG', 'S', 'O', 'N', 'D'];
    final result = await Navigator.push<RepairRecord>(
      context,
      MaterialPageRoute(builder: (_) => PcbRepairFormPage(
        record: record,
        newSerial: _nextSerial(),
        newDateCode: _dateCode(DateTime.now(), codes),
      )),
    );
    if (result == null) { await _load(); return; }
    setState(() {
      final index = _records.indexWhere((r) => r.id == result.id);
      if (index < 0) {
        _records.insert(0, result);
      } else {
        _records[index] = result;
      }
    });
    await _saveAll();
  }

  Future<void> _delete(RepairRecord record) async {
    final yes = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Delete repair record?'),
      content: Text('Delete ${record.serial} - ${record.name}?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
      ],
    ));
    if (yes == true) {
      setState(() => _records.removeWhere((r) => r.id == record.id));
      await _saveAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchController.text.trim().toLowerCase();
    final filtered = _records.where((r) {
      final matchesText = q.isEmpty || [r.serial, r.name, r.company, r.problem, r.boardType, r.dateCode]
          .any((v) => v.toLowerCase().contains(q));
      final matchesStatus = _statusFilter == 'All' || r.status == _statusFilter;
      final matchesDate = _selectedDate == null || r.date == '${_selectedDate!.day.toString().padLeft(2,'0')}/${_selectedDate!.month.toString().padLeft(2,'0')}/${_selectedDate!.year}';
      return matchesText && matchesStatus && matchesDate;
    }).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('PCB Repair', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0866BE), foregroundColor: Colors.white,
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFFFF8A00), foregroundColor: Colors.white,
        onPressed: () => _openForm(), icon: const Icon(Icons.add),
        label: const Text('Add New', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xFFEAF4FF), Color(0xFFF8FBFF)]),
        ),
        child: _loading ? const Center(child: CircularProgressIndicator()) :
          Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search records', prefixIcon: const Icon(Icons.search, size: 28),
                  filled: true, fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(32)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(32),
                    borderSide: const BorderSide(color: Color(0xFFB8C5D2))),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(children: [
                Expanded(child: Container(
                  height: 48, padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFB8C5D2)),
                    borderRadius: BorderRadius.circular(8)),
                  child: DropdownButtonHideUnderline(child: DropdownButton<String>(
                    isExpanded: true, value: _statusFilter,
                    items: const ['All','Pending','In Progress','Completed','Delivered']
                      .map((v) => DropdownMenuItem(value: v, child: Text(v == 'All' ? 'Status' : v))).toList(),
                    onChanged: (v) => setState(() => _statusFilter = v ?? 'All'),
                  )),
                )),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF245A91),
                    backgroundColor: Colors.white, side: const BorderSide(color: Color(0xFFB8C5D2)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14)),
                  onPressed: () async {
                    final picked = await showDatePicker(context: context, initialDate: _selectedDate ?? DateTime.now(),
                      firstDate: DateTime(2020), lastDate: DateTime(2100));
                    if (picked != null) setState(() => _selectedDate = picked);
                    else if (_selectedDate != null) setState(() => _selectedDate = null);
                  },
                  icon: const Icon(Icons.calendar_month), label: Text(_selectedDate == null ? 'Date filter' : '${_selectedDate!.day}/${_selectedDate!.month}'),
                ),
              ]),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 4, 18, 10),
              child: Align(alignment: Alignment.centerLeft,
                child: Text('ACTIVE REPAIRS', style: TextStyle(color: Color(0xFF155A9A),
                  fontWeight: FontWeight.bold, fontSize: 15))),
            ),
            Expanded(child: filtered.isEmpty
              ? Center(child: Text(_records.isEmpty ? 'No PCB repair records yet' : 'No matching records',
                  style: const TextStyle(color: Color(0xFF607D8B))))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 100),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final r = filtered[i];
                    final done = r.status == 'Completed' || r.status == 'Delivered';
                    final statusColor = done ? const Color(0xFFE4F5EB) : const Color(0xFFFFF1D8);
                    final statusText = done ? const Color(0xFF26966E) : const Color(0xFFE99416);
                    return Material(
                      color: Colors.white, elevation: 1.5,
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18), onTap: () => _openForm(r),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 13, 14, 13),
                          child: Column(children: [
                            Row(children: [
                              Text(r.serial, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF159E98))),
                              const SizedBox(width: 7),
                              Text(r.dateCode, style: const TextStyle(fontSize: 12, color: Colors.blueGrey)),
                              const Spacer(),
                              Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF15152D))),
                              const Spacer(),
                              PopupMenuButton<String>(
                                padding: EdgeInsets.zero, tooltip: 'Change status',
                                onSelected: (v) async {
                                  setState(() {
                                    r.status = v;
                                    if (v == 'Delivered' && r.deliveryDate.isEmpty) {
                                      final d = DateTime.now();
                                      r.deliveryDate = '${d.day.toString().padLeft(2,'0')}/${d.month.toString().padLeft(2,'0')}/${d.year}';
                                    }
                                  });
                                  await _saveAll();
                                },
                                itemBuilder: (_) => const ['Pending','In Progress','Completed','Delivered']
                                  .map((v) => PopupMenuItem(value: v, child: Text(v))).toList(),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(color: statusColor, border: Border.all(color: const Color(0xFFFFD78A)),
                                    borderRadius: BorderRadius.circular(24)),
                                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                                    Text(r.status.toUpperCase(), style: TextStyle(color: statusText, fontWeight: FontWeight.bold, fontSize: 12)),
                                    const SizedBox(width: 5), const Icon(Icons.keyboard_arrow_down, color: Color(0xFF236B78), size: 20),
                                  ]),
                                ),
                              ),
                            ]),
                            const SizedBox(height: 8),
                            Row(children: [
                              Expanded(flex: 2, child: Text(r.company, maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Color(0xFFE99A26), fontSize: 14, fontWeight: FontWeight.w600))),
                              Expanded(flex: 3, child: Text(r.problem, maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Color(0xFF22223A), fontSize: 14, fontWeight: FontWeight.w600))),
                              const SizedBox(width: 8),
                              Text('₹${r.due.toStringAsFixed(0)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF15152D))),
                              const Icon(Icons.keyboard_arrow_down, color: Color(0xFF159E98), size: 21),
                            ]),
                          ]),
                        ),
                      ),
                    );
                  },
                )),
          ]),
      ),
    );
  }
}

class PcbRepairFormPage extends StatefulWidget {
  const PcbRepairFormPage({super.key,this.record,required this.newSerial,required this.newDateCode});
  final RepairRecord? record;
  final String newSerial,newDateCode;
  @override State<PcbRepairFormPage> createState()=>_PcbRepairFormPageState();
}
class _PcbRepairFormPageState extends State<PcbRepairFormPage> {
  final _serial=TextEditingController(),_dateCode=TextEditingController(),_name=TextEditingController(),
    _phone=TextEditingController(),_receivedDate=TextEditingController(),_board=TextEditingController(),_company=TextEditingController(),
    _problem=TextEditingController(),_error=TextEditingController(),_remarks=TextEditingController(),
    _total=TextEditingController(),_paid=TextEditingController(),_historyInput=TextEditingController();
  final _history=<String>[],_editing=<String>{};
  int? _historyEditIndex;
  final _historyEditController=TextEditingController();
  final _backup=<String,String>{};
  String _status='Pending';
  String _deliveryDate='';
  bool _companyMsg=false,_problemMsg=false,_remarksMsg=false;
  bool _messageEditing=false,_includeCharges=true,_includePaid=true,_includeDue=true;\n  final _messageController=TextEditingController();
  bool get _new=>widget.record==null;
  Map<String,TextEditingController> get _fields=>{'Serial Number':_serial,'Code Date':_dateCode,
    'Customer Name':_name,'Mobile Number':_phone,'Received Date':_receivedDate,'Company':_company,'Problem':_problem,
    'Board Name':_board,'Error Code':_error,'Remarks':_remarks,'Total':_total,'Paid':_paid};
  double _amount(TextEditingController c)=>double.tryParse(c.text.trim())??0;
  double get _due=>(_amount(_total)-_amount(_paid)).clamp(0,double.infinity).toDouble();
  @override void initState(){super.initState();final r=widget.record;
    _serial.text=r?.serial??widget.newSerial;_dateCode.text=r?.dateCode??widget.newDateCode;
    _deliveryDate=r?.deliveryDate??'';
    _name.text=r?.name??'';_phone.text=r?.phone??'';_receivedDate.text=r?.date??'${DateTime.now().day.toString().padLeft(2,'0')}/${DateTime.now().month.toString().padLeft(2,'0')}/${DateTime.now().year}';_board.text=r?.boardType??'';
    _company.text=r?.company??'';_problem.text=r?.problem??'';_error.text=r?.errorCode??'';
    _remarks.text=r?.remarks??'';_total.text=(r?.total??0)==0?'':r!.total.toStringAsFixed(0);
    _paid.text=(r?.paid??0)==0?'':r!.paid.toStringAsFixed(0);_status=r?.status??'Pending';
    _history.addAll(r?.history??const []);
  }
  @override void dispose(){for(final c in _fields.values){c.dispose();}_historyInput.dispose();_historyEditController.dispose();_messageController.dispose();super.dispose();}
  Future<void> _updateDateCode() async {
    final p=_receivedDate.text.trim().split(RegExp(r'[/.-]'));
    if(p.length!=3)return;
    final day=int.tryParse(p[0]),month=int.tryParse(p[1]);
    if(day==null||month==null||month<1||month>12)return;
    final prefs=await SharedPreferences.getInstance();
    final codes=prefs.getStringList('rj_aircon_month_codes')??['J','F','M','A','M','JN','JL','AG','S','O','N','D'];
    if(mounted)setState(()=>_dateCode.text='\${day}/\${codes[month-1]}');
  }
  Future<void> _persistCurrent() async {
    if(_new)return;
    final p=await SharedPreferences.getInstance(); const key='rj_aircon_pcb_records';
    final raw=p.getString(key); if(raw==null)return;
    final rows=(jsonDecode(raw) as List).map((e)=>Map<String,dynamic>.from(e)).toList();
    final i=rows.indexWhere((e)=>e['id']==widget.record!.id); if(i<0)return;
    final now=DateTime.now();
    if(_status=='Delivered'&&_deliveryDate.isEmpty)_deliveryDate='\${now.day.toString().padLeft(2,'0')}/\${now.month.toString().padLeft(2,'0')}/\${now.year}';
    rows[i]={
      'id':widget.record!.id,'serial':_serial.text.trim(),'dateCode':_dateCode.text.trim(),
      'date':_receivedDate.text.trim(),'deliveryDate':_deliveryDate,'name':_name.text.trim(),
      'phone':_phone.text.trim(),'boardType':_board.text.trim(),'company':_company.text.trim(),
      'problem':_problem.text.trim(),'errorCode':_error.text.trim(),'remarks':_remarks.text.trim(),
      'status':_status,'total':_amount(_total),'paid':_amount(_paid),'history':_history,
    };
    await p.setString(key,jsonEncode(rows));
  }
  void _startEdit(String key){setState((){_backup[key]=_fields[key]?.text??_status;_editing.add(key);});}
  void _cancelEdit(String key){setState((){if(_fields[key]!=null){_fields[key]!.text=_backup[key]??'';}
    if(key=='Status')_status=_backup[key]??'Pending';_editing.remove(key);_backup.remove(key);});}
  Future<void> _saveLine(String key) async {
    if(key=='Received Date') await _updateDateCode();
    setState(() { _editing.remove(key); _backup.remove(key); });
    await _persistCurrent();
    if (key == 'Status' && _status == 'Delivered' && _deliveryDate.isEmpty) {
      final now = DateTime.now();
      _deliveryDate = '${now.day.toString().padLeft(2,'0')}/${now.month.toString().padLeft(2,'0')}/${now.year}';
    }
    if (key == 'Status' && widget.record != null) {
      try {
        final prefs = await SharedPreferences.getInstance();
        const storageKey = 'rj_aircon_pcb_records';
        final raw = prefs.getString(storageKey);
        if (raw != null) {
          final rows = (jsonDecode(raw) as List).map((e) => Map<String, dynamic>.from(e)).toList();
          final index = rows.indexWhere((e) => e['id'] == widget.record!.id);
          if (index >= 0) {
            rows[index]['status'] = _status;
            rows[index]['deliveryDate'] = _deliveryDate;
            await prefs.setString(storageKey, jsonEncode(rows));
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Status saved successfully')));
          }
        }
      } catch (_) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save status. Please try again.')));
      }
    }
  }
  Future<void> _deleteLine(String key)async{
    final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text('Delete $key?'),
      content:const Text('Clear this detail?'),actions:[
        TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Delete'))]));
    if(yes==true)setState((){if(key=='Status'){_status='Pending';}else{_fields[key]?.clear();}});
  }
  Widget _detailLine(String key,{String? shown,bool numeric=false}){
    final c=_fields[key],editing=_editing.contains(key);
    return Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),
      decoration:const BoxDecoration(color:Colors.white,border:Border(bottom:BorderSide(color:Color(0xFFD7E1EA)))),
      child:Column(children:[
        Row(children:[
          Expanded(flex:4,child:Text(key,style:const TextStyle(fontWeight:FontWeight.w600,fontSize:14))),
          const Text(':  '),
          Expanded(flex:6,child:key == 'Status' && editing
            ? DropdownButtonFormField<String>(
                value: _status, isExpanded: true,
                decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                items: const ['Pending', 'In Progress', 'Completed', 'Delivered'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                onChanged: (v) { if (v != null) setState(() => _status = v); },
              )
            : editing&&c!=null?TextField(controller:c,
              keyboardType:numeric?const TextInputType.numberWithOptions(decimal:true):TextInputType.text,
              decoration:const InputDecoration(isDense:true,contentPadding:EdgeInsets.all(8),border:OutlineInputBorder()),
              onChanged:(_){if(numeric)setState((){});})
            :Text(shown??(key == 'Status' ? _status : c?.text)??'—',style:const TextStyle(fontWeight:FontWeight.w600,fontSize:14))),
          if(!_new&&!editing)PopupMenuButton<String>(padding:EdgeInsets.zero,
            icon:const Icon(Icons.more_vert,color:Color(0xFF0878D1)),
            onSelected:(v){if(v=='edit')_startEdit(key);if(v=='delete')_deleteLine(key);},
            itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('Edit')),PopupMenuItem(value:'delete',child:Text('Delete'))]),
        ]),
        if(editing)Row(mainAxisAlignment:MainAxisAlignment.end,children:[
          FilledButton.tonalIcon(onPressed:()=>_saveLine(key),icon:const Icon(Icons.check,size:17),label:const Text('Save')),
          const SizedBox(width:6),OutlinedButton.icon(onPressed:()=>_cancelEdit(key),icon:const Icon(Icons.close,size:17),label:const Text('Cancel')),
        ]),
      ]));
  }
  Widget _historyInlineRow(int index,String value) {
    final editing=_historyEditIndex==index;
    return Padding(padding:const EdgeInsets.symmetric(horizontal:10,vertical:4),child:Column(children:[
      Row(children:[
        Expanded(child:editing?TextField(controller:_historyEditController,decoration:const InputDecoration(isDense:true,border:OutlineInputBorder())):Text(value)),
        if(!editing)IconButton(tooltip:'Edit',onPressed:(){_historyEditController.text=value;setState(()=>_historyEditIndex=index);},icon:const Icon(Icons.edit,color:Color(0xFF0878D1))),
        IconButton(tooltip:'Delete',onPressed:()async{setState(()=>_history.removeAt(index));await _persistCurrent();},icon:const Icon(Icons.delete_outline,color:Colors.red)),
      ]),
      if(editing)Row(mainAxisAlignment:MainAxisAlignment.end,children:[
        TextButton(onPressed:()=>setState(()=>_historyEditIndex=null),child:const Text('Cancel')),
        FilledButton(onPressed:()async{setState((){_history[index]=_historyEditController.text.trim();_historyEditIndex=null;});await _persistCurrent();},child:const Text('Save')),
      ]),
    ]));
  }
  Widget _section(String title,IconData icon,List<Widget> rows)=>Container(margin:const EdgeInsets.only(bottom:12),
    clipBehavior:Clip.antiAlias,decoration:BoxDecoration(color:Colors.white,border:Border.all(color:const Color(0xFF8DB5D6)),
      borderRadius:BorderRadius.circular(10)),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Container(color:const Color(0xFF0878D1),padding:const EdgeInsets.symmetric(horizontal:12,vertical:8),
          child:Row(children:[Icon(icon,color:Colors.white),const SizedBox(width:8),
            Text(title,style:const TextStyle(color:Colors.white,fontSize:17,fontWeight:FontWeight.bold))]),),...rows]));
  Widget _newField(String label,TextEditingController c,{bool numeric=false})=>Padding(padding:const EdgeInsets.all(8),
    child:TextField(controller:c,keyboardType:numeric?TextInputType.number:TextInputType.text,
      onChanged:label=='Received Date'?(_)=>_updateDateCode():null,
      decoration:InputDecoration(labelText:label,isDense:true,border:const OutlineInputBorder())));
  String _messageText(){
    final b=StringBuffer('Dear ${_name.text.trim().isEmpty?'Customer':_name.text.trim()},\\n\\n');
    b.writeln('Your PCB repair update:');
    b.writeln('Serial Number: ${_serial.text}');
    if(_companyMsg&&_company.text.isNotEmpty)b.writeln('Company: ${_company.text}');
    if(_problemMsg&&_problem.text.isNotEmpty)b.writeln('Problem: ${_problem.text}');
    b.writeln('Status: $_status');
    if(_includeCharges&&_amount(_total)>0)b.writeln('Repair charges: ₹${_amount(_total).toStringAsFixed(0)}');
    if(_includePaid&&_amount(_paid)>0)b.writeln('Paid: ₹${_amount(_paid).toStringAsFixed(0)}');
    if(_includeDue&&_due>0)b.writeln('Due: ₹${_due.toStringAsFixed(0)}');
    if(_remarksMsg&&_remarks.text.isNotEmpty)b.writeln('Remarks: ${_remarks.text}');
    b.writeln('\\nPAVANASUTHA AC PCB SERVICE CENTRE');
    return b.toString();
  }
  String _currentMessage(){ if(_messageController.text.isEmpty)_messageController.text=_messageText(); return _messageController.text; }
  Future<void> _previewMessage()async{
    final msg=_currentMessage();
    await showDialog<void>(context:context,builder:(c)=>AlertDialog(title:const Text('Message Preview'),
      content:SingleChildScrollView(child:SelectableText(msg)),actions:[
        TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Close')),
        FilledButton.icon(onPressed:(){Clipboard.setData(ClipboardData(text:msg));Navigator.pop(c);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Message copied')));},
          icon:const Icon(Icons.copy),label:const Text('Copy'))]));
  }
  Future<void> _sendWhatsApp() async {
    final phone=_phone.text.replaceAll(RegExp(r'[^0-9]'),'');
    if(phone.isEmpty){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Customer mobile number is missing')));return;}
    final normalized=phone.length==10?'91$phone':phone;
    final uri=Uri.parse('https://wa.me/$normalized?text=${Uri.encodeComponent(_currentMessage())}');
    final ok=await launchUrl(uri,mode:LaunchMode.externalApplication);
    if(!ok&&mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Could not open WhatsApp')));
  }
  Future<void> _saveRecord() async {
    if(_name.text.trim().isEmpty||_phone.text.trim().isEmpty||_board.text.trim().isEmpty){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Enter customer name, phone and board name')));return;}
    final now=DateTime.now(),old=widget.record;
    if (_status == 'Delivered' && _deliveryDate.isEmpty) {
      _deliveryDate = '${now.day.toString().padLeft(2,'0')}/${now.month.toString().padLeft(2,'0')}/${now.year}';
    }
    final value=RepairRecord(id:old?.id??now.microsecondsSinceEpoch.toString(),serial:_serial.text.trim(),dateCode:_dateCode.text.trim(),date:_receivedDate.text.trim(),deliveryDate:_deliveryDate,name:_name.text.trim(),phone:_phone.text.trim(),boardType:_board.text.trim(),company:_company.text.trim(),problem:_problem.text.trim(),errorCode:_error.text.trim(),remarks:_remarks.text.trim(),status:_status,total:_amount(_total),paid:_amount(_paid),history:List<String>.from(_history));
    if(_new){Navigator.pop(context,value);return;}
    await _persistCurrent();
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Changes saved')));
  }
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(_new?'New PCB Repair':'PCB Repair Details'),
      backgroundColor:const Color(0xFF0878D1),foregroundColor:Colors.white,
      actions:[if(!_new)IconButton(tooltip:'Message',onPressed:_previewMessage,icon:const Icon(Icons.message_outlined)),
        IconButton(tooltip:'Save',onPressed:_saveRecord,icon:const Icon(Icons.save_outlined))]),
    body:ListView(padding:const EdgeInsets.all(10),children:[
      _section('Board Details',Icons.person,_new?[
        _newField('Serial Number',_serial),_newField('Code Date',_dateCode),_newField('Received Date',_receivedDate),_newField('Customer Name',_name),
        _newField('Mobile Number',_phone,numeric:true),
        Padding(padding:const EdgeInsets.all(8),child:DropdownButtonFormField<String>(
          value: const ['Blue Star','Lloyd','Voltas','Whirlpool','Onida','Hitachi','Daikin','LG','Samsung'].contains(_company.text) ? _company.text : null,
          decoration:const InputDecoration(labelText:'Company / Brand',isDense:true,border:OutlineInputBorder()),
          items:const ['Blue Star','Lloyd','Voltas','Whirlpool','Onida','Hitachi','Daikin','LG','Samsung']
            .map((brand)=>DropdownMenuItem(value:brand,child:Text(brand))).toList(),
          onChanged:(value)=>setState(()=>_company.text=value??''))),
        _newField('Problem',_problem),
        _newField('Board Name',_board),_newField('Error Code',_error),_newField('Remarks',_remarks),
        Padding(padding:const EdgeInsets.all(8),child:DropdownButtonFormField<String>(value:_status,
          decoration:const InputDecoration(labelText:'Status',border:OutlineInputBorder()),
          items:const ['Pending','In Progress','Completed','Delivered']
            .map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(v)=>setState(()=>_status=v??'Pending'))),
      ]:[
        _detailLine('Serial Number'),_detailLine('Code Date'),_detailLine('Customer Name'),_detailLine('Mobile Number',numeric:true),_detailLine('Received Date'),
        _detailLine('Company'),_detailLine('Problem'),_detailLine('Board Name'),_detailLine('Error Code'),
        _detailLine('Received Date'),_detailLine('Delivery Date',shown:_deliveryDate.isEmpty?'—':_deliveryDate),
        _detailLine('Status',shown:_status),
      ]),
      _section('Payment Details',Icons.currency_rupee,_new?[
        _newField('Total Amount',_total,numeric:true),_newField('Paid Amount',_paid,numeric:true),
        Padding(padding:const EdgeInsets.all(9),child:Text('Due: ₹${_due.toStringAsFixed(0)}')),
      ]:[
        _detailLine('Total',shown:'₹${_amount(_total).toStringAsFixed(0)}',numeric:true),
        _detailLine('Paid',shown:'₹${_amount(_paid).toStringAsFixed(0)}',numeric:true),
        Container(color:const Color(0xFFEAF4FF),padding:const EdgeInsets.all(10),
          child:Row(mainAxisAlignment:MainAxisAlignment.spaceAround,children:[
            Text('Total\n₹${_amount(_total).toStringAsFixed(0)}',textAlign:TextAlign.center),
            Text('Paid\n₹${_amount(_paid).toStringAsFixed(0)}',textAlign:TextAlign.center,style:const TextStyle(color:Colors.green)),
            Text('Due\n₹${_due.toStringAsFixed(0)}',textAlign:TextAlign.center,style:const TextStyle(color:Colors.red))])),
      ]),
      _section('Payment History',Icons.history,[
        Padding(padding:const EdgeInsets.all(8),child:Row(children:[
          Expanded(child:TextField(controller:_historyInput,decoration:const InputDecoration(labelText:'Date — Amount',isDense:true))),
          IconButton(onPressed:(){if(_historyInput.text.trim().isNotEmpty)setState((){_history.add(_historyInput.text.trim());_historyInput.clear();});},
            icon:const Icon(Icons.add_circle,color:Color(0xFF0878D1)))])),
        ..._history.asMap().entries.map((e)=>_historyInlineRow(e.key,e.value)),
      ]),
      _section('Remarks',Icons.edit_note,[_new?_newField('Remarks',_remarks):_detailLine('Remarks')]),
      if(!_new)...[
        _section('WhatsApp Business Message',Icons.chat,[
          Padding(padding:const EdgeInsets.fromLTRB(10,8,10,2),child:Row(children:[
            const Expanded(child:Text('Message Preview',style:TextStyle(fontWeight:FontWeight.bold,fontSize:15))),
            TextButton.icon(onPressed:()=>setState(()=>_messageEditing=!_messageEditing),
              icon:Icon(_messageEditing?Icons.check:Icons.edit),label:Text(_messageEditing?'Done':'Edit')),
          ])),
          CheckboxListTile(value:_companyMsg,onChanged:(v)=>setState((){_companyMsg=v??false;_messageController.clear();}),title:const Text('Company'),dense:true,contentPadding:const EdgeInsets.symmetric(horizontal:10)),
          CheckboxListTile(value:_problemMsg,onChanged:(v)=>setState((){_problemMsg=v??false;_messageController.clear();}),title:const Text('Problem'),dense:true,contentPadding:const EdgeInsets.symmetric(horizontal:10)),
          CheckboxListTile(value:_includeCharges,onChanged:(v)=>setState((){_includeCharges=v??false;_messageController.clear();}),title:const Text('Repair Charges'),dense:true,contentPadding:const EdgeInsets.symmetric(horizontal:10)),
          CheckboxListTile(value:_includePaid,onChanged:(v)=>setState((){_includePaid=v??false;_messageController.clear();}),title:const Text('Paid'),dense:true,contentPadding:const EdgeInsets.symmetric(horizontal:10)),
          CheckboxListTile(value:_includeDue,onChanged:(v)=>setState((){_includeDue=v??false;_messageController.clear();}),title:const Text('Due'),dense:true,contentPadding:const EdgeInsets.symmetric(horizontal:10)),
          CheckboxListTile(value:_remarksMsg,onChanged:(v)=>setState((){_remarksMsg=v??false;_messageController.clear();}),title:const Text('Remarks'),dense:true,contentPadding:const EdgeInsets.symmetric(horizontal:10)),
          Padding(padding:const EdgeInsets.all(10),child:TextField(controller:_messageController,readOnly:!_messageEditing,
            maxLines:10,decoration:const InputDecoration(border:OutlineInputBorder(),filled:true,fillColor:Color(0xFFF7FAFD)))),
          Padding(padding:const EdgeInsets.fromLTRB(10,2,10,10),child:Wrap(spacing:8,runSpacing:8,children:[
            OutlinedButton.icon(onPressed:_previewMessage,icon:const Icon(Icons.visibility_outlined),label:const Text('Preview')),
            OutlinedButton.icon(onPressed:(){Clipboard.setData(ClipboardData(text:_currentMessage()));ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Message copied')));},icon:const Icon(Icons.copy),label:const Text('Copy')),
            FilledButton.icon(onPressed:_sendWhatsApp,icon:const Icon(Icons.send),label:const Text('Send WhatsApp')),
          ])),
        ]),
      ],
      SizedBox(height:50,child:FilledButton.icon(onPressed:_saveRecord,icon:const Icon(Icons.save),label:Text(_new?'SAVE RECORD':'SAVE CHANGES'))),
    ]));
}
