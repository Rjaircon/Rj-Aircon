import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:app_links/app_links.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
      return snapshot.data == null ? const AdminLoginPage() : const DashboardPage();
    },
  );
}

class AdminLoginPage extends StatefulWidget {
  const AdminLoginPage({super.key});
  @override
  State<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  bool _phoneMode = false;
  bool _codeSent = false;
  bool _emailLinkSent = false;
  StreamSubscription<Uri>? _emailLinkSubscription;
  bool _busy = false;
  String? _verificationId;
  int? _resendToken;

  @override
  void initState() {
    super.initState();
    _phone.text = '9177023450';
    _email.text = 'rjaircon.knr@gmail.com';
    unawaited(_listenForEmailLinks());
  }

  @override
  void dispose() {
    _email.dispose();
    _phone.dispose();
    _otp.dispose();
    _emailLinkSubscription?.cancel();
    super.dispose();
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _openDashboard() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const DashboardPage()),
    );
  }

  Future<void> _listenForEmailLinks() async {
    final appLinks = AppLinks();
    try {
      final initialLink = await appLinks.getInitialLink();
      if (initialLink != null) await _completeEmailLink(initialLink.toString());
    } catch (_) {
      // Continue listening for links received while the app is open.
    }
    _emailLinkSubscription = appLinks.uriLinkStream.listen(
      (uri) => _completeEmailLink(uri.toString()),
      onError: (_) => _message('Could not open the email sign-in link.'),
    );
  }

  Future<void> _completeEmailLink(String link) async {
    if (!FirebaseAuth.instance.isSignInWithEmailLink(link) || _busy) return;
    setState(() => _busy = true);
    try {
      await FirebaseAuth.instance.signInWithEmailLink(
        email: 'rjaircon.knr@gmail.com',
        emailLink: link,
      );
      _openDashboard();
    } on FirebaseAuthException catch (e) {
      _message(e.message ?? 'Email sign-in link is invalid or expired. Request a new link.');
    } catch (_) {
      _message('Could not complete email sign-in. Request a new link.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendEmailLink() async {
    setState(() => _busy = true);
    try {
      final settings = ActionCodeSettings(
        url: 'https://rj-aircon-shop-46ec5.firebaseapp.com/finishSignIn',
        handleCodeInApp: true,
        androidPackageName: 'rj.aircon.rj_aircon',
        androidInstallApp: true,
        androidMinimumVersion: '1',
      );
      await FirebaseAuth.instance.sendSignInLinkToEmail(
        email: 'rjaircon.knr@gmail.com',
        actionCodeSettings: settings,
      );
      if (!mounted) return;
      setState(() => _emailLinkSent = true);
      _message('Sign-in link sent to rjaircon.knr@gmail.com. Open that email and tap the link.');
    } on FirebaseAuthException catch (e) {
      _message(e.message ?? 'Could not send email sign-in link');
    } catch (_) {
      _message('Could not send email sign-in link. Check your internet connection.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _formattedPhone() {
    var value = _phone.text.trim().replaceAll(RegExp(r'[^0-9+]'), '');
    if (value.startsWith('+')) return value;
    if (value.length == 10) return '+91$value';
    if (value.startsWith('91') && value.length == 12) return '+$value';
    return value;
  }

  Future<void> _sendPhoneCode() async {
    final phone = _formattedPhone();
    if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone)) {
      _message('Enter a valid mobile number with country code');
      return;
    }
    setState(() => _busy = true);
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phone,
        forceResendingToken: _resendToken,
        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            await FirebaseAuth.instance.signInWithCredential(credential);
            _openDashboard();
          } on FirebaseAuthException catch (e) {
            _message(e.message ?? 'Phone verification failed');
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          _message(e.message ?? 'Could not send OTP');
        },
        codeSent: (String verificationId, int? resendToken) {
          if (!mounted) return;
          setState(() {
            _verificationId = verificationId;
            _resendToken = resendToken;
            _codeSent = true;
          });
          _message('OTP sent to $phone');
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
      );
    } on FirebaseAuthException catch (e) {
      _message(e.message ?? 'Could not send OTP');
    } catch (_) {
      _message('Could not send OTP. Check your internet connection.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyPhoneCode() async {
    if (_verificationId == null || _otp.text.trim().length != 6) {
      _message('Enter the 6-digit OTP');
      return;
    }
    setState(() => _busy = true);
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: _otp.text.trim(),
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
      _openDashboard();
    } on FirebaseAuthException catch (e) {
      _message(e.code == 'invalid-verification-code'
          ? 'Incorrect OTP. Try again.'
          : (e.message ?? 'OTP verification failed'));
    } catch (_) {
      _message('OTP verification failed');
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
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Email')),
                    ButtonSegment(value: true, label: Text('Mobile OTP')),
                  ],
                  selected: {_phoneMode},
                  onSelectionChanged: _busy ? null : (selection) => setState(() {
                    _phoneMode = selection.first;
                    _codeSent = false;
                    _emailLinkSent = false;
                    _otp.clear();
                  }),
                ),
                const SizedBox(height: 18),
                if (!_phoneMode) ...[
                  const Text('Admin Email', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF25384A))),
                  const SizedBox(height: 8),
                  TextField(controller: _email, readOnly: true, keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(prefixIcon: const Icon(Icons.email_outlined),
                      filled: true, fillColor: const Color(0xFFF7FAFD),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)))),
                  if (_emailLinkSent) ...[
                    const SizedBox(height: 14),
                    const Padding(padding: EdgeInsets.only(top: 12), child: Text('Open the email sent to rjaircon.knr@gmail.com and tap the sign-in link to log in.', textAlign: TextAlign.center)),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(height: 52, child: FilledButton(
                    onPressed: _busy ? null : _sendEmailLink,
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0878D1), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
                    child: _busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('SEND EMAIL SIGN-IN LINK', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: .5)))),
                  if (_emailLinkSent) Align(alignment: Alignment.centerRight,
                    child: TextButton(onPressed: _busy ? null : _sendEmailLink, child: const Text('Resend Email Link'))),
                ] else ...[
                  const Text('Mobile Number', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF25384A))),
                  const SizedBox(height: 8),
                  TextField(controller: _phone, readOnly: true, keyboardType: TextInputType.phone,
                    decoration: InputDecoration(hintText: '+91 9177023450', prefixIcon: const Icon(Icons.phone_android),
                      filled: true, fillColor: const Color(0xFFF7FAFD),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)))),
                  if (_codeSent) ...[
                    const SizedBox(height: 14),
                    TextField(controller: _otp, keyboardType: TextInputType.number, maxLength: 6,
                      decoration: InputDecoration(labelText: 'Enter OTP', prefixIcon: const Icon(Icons.password),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)))),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(height: 52, child: FilledButton(
                    onPressed: _busy ? null : (_codeSent ? _verifyPhoneCode : _sendPhoneCode),
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0878D1), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
                    child: _busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(_codeSent ? 'VERIFY OTP' : 'SEND OTP', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1)))),
                  if (_codeSent) Align(alignment: Alignment.centerRight,
                    child: TextButton(onPressed: _busy ? null : _sendPhoneCode, child: const Text('Resend OTP'))),
                ],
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

class RepairRecord {
  RepairRecord({
    required this.id, required this.serial, required this.dateCode, required this.date,
    required this.name, required this.phone, required this.boardType, required this.company,
    required this.problem, required this.errorCode, required this.remarks, required this.status,
    required this.total, required this.paid, required this.history,
  });

  final String id;
  String serial, dateCode, date, name, phone, boardType, company, problem, errorCode, remarks, status;
  double total, paid;
  List<String> history;
  double get due => (total - paid).clamp(0, double.infinity).toDouble();

  Map<String, dynamic> toJson() => {
    'id': id, 'serial': serial, 'dateCode': dateCode, 'date': date, 'name': name,
    'phone': phone, 'boardType': boardType, 'company': company, 'problem': problem,
    'errorCode': errorCode, 'remarks': remarks, 'status': status, 'total': total,
    'paid': paid, 'history': history,
  };

  factory RepairRecord.fromJson(Map<String, dynamic> j) => RepairRecord(
    id: j['id'] ?? '', serial: j['serial'] ?? '', dateCode: j['dateCode'] ?? '',
    date: j['date'] ?? '', name: j['name'] ?? '', phone: j['phone'] ?? '',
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
  static const _storageKey = 'rj_aircon_pcb_records';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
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
    var maxNumber = 599;
    for (final r in _records) {
      final n = int.tryParse(r.serial.replaceAll(RegExp(r'[^0-9]'), ''));
      if (n != null && n > maxNumber) maxNumber = n;
    }
    return 'P${maxNumber + 1}';
  }

  String _dateCode(DateTime d) {
    const letters = 'JFMAMJJASOND';
    return '${d.day}/${letters[d.month - 1]}';
  }

  Future<void> _openForm([RepairRecord? record]) async {
    final result = await Navigator.push<RepairRecord>(
      context,
      MaterialPageRoute(builder: (_) => PcbRepairFormPage(
        record: record,
        newSerial: _nextSerial(),
        newDateCode: _dateCode(DateTime.now()),
      )),
    );
    if (result == null) return;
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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('PCB Repair'), backgroundColor: Colors.white),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _openForm(),
      icon: const Icon(Icons.add), label: const Text('Add New'),
    ),
    body: _loading ? const Center(child: CircularProgressIndicator()) :
      _records.isEmpty
        ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.memory_outlined, size: 58, color: Color(0xFF8AA6BD)),
            SizedBox(height: 12), Text('No PCB repair records yet', style: TextStyle(color: Color(0xFF607D8B))),
            SizedBox(height: 5), Text('Tap Add New to create your first record', style: TextStyle(color: Color(0xFF90A4AE))),
          ]))
        : ListView.separated(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
            itemCount: _records.length,
            separatorBuilder: (_, __) => const SizedBox(height: 9),
            itemBuilder: (context, i) {
              final r = _records[i];
              final complete = r.status == 'Complete' || r.status == 'Delivered';
              return Card(
                color: Colors.white, elevation: 1,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                  onTap: () => _openForm(r),
                  title: Row(children: [
                    Text(r.serial, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0755B5))),
                    const SizedBox(width: 8),
                    Text(r.dateCode, style: const TextStyle(fontSize: 11, color: Colors.blueGrey)),
                    const Spacer(),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(color: complete ? const Color(0xFFE4F5EB) : const Color(0xFFFFF3DF), borderRadius: BorderRadius.circular(20)),
                      child: Text(r.status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: complete ? Colors.green.shade800 : Colors.orange.shade900))),
                  ]),
                  subtitle: Padding(padding: const EdgeInsets.only(top: 6), child: Text('${r.name}  •  ${r.boardType}\nDue: ₹${r.due.toStringAsFixed(0)}', maxLines: 2)),
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) { if (v == 'edit') _openForm(r); if (v == 'delete') _delete(r); },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ),
              );
            },
          ),
  );
}

class PcbRepairFormPage extends StatefulWidget {
  const PcbRepairFormPage({super.key, this.record, required this.newSerial, required this.newDateCode});
  final RepairRecord? record;
  final String newSerial, newDateCode;
  @override
  State<PcbRepairFormPage> createState() => _PcbRepairFormPageState();
}

class _PcbRepairFormPageState extends State<PcbRepairFormPage> {
  final _serial = TextEditingController(), _dateCode = TextEditingController(),
    _name = TextEditingController(), _phone = TextEditingController(),
    _board = TextEditingController(), _company = TextEditingController(),
    _problem = TextEditingController(), _error = TextEditingController(),
    _remarks = TextEditingController(), _total = TextEditingController(),
    _paid = TextEditingController(), _historyNote = TextEditingController();
  String _status = 'Pending';
  final List<String> _history = [];
  bool _companyInMessage = false, _problemInMessage = false, _remarksInMessage = false;

  @override
  void initState() {
    super.initState();
    final r = widget.record;
    _serial.text = r?.serial ?? widget.newSerial;
    _dateCode.text = r?.dateCode ?? widget.newDateCode;
    _name.text = r?.name ?? '';
    _phone.text = r?.phone ?? '';
    _board.text = r?.boardType ?? '';
    _company.text = r?.company ?? '';
    _problem.text = r?.problem ?? '';
    _error.text = r?.errorCode ?? '';
    _remarks.text = r?.remarks ?? '';
    _total.text = r == null || r.total == 0 ? '' : r.total.toStringAsFixed(0);
    _paid.text = r == null || r.paid == 0 ? '' : r.paid.toStringAsFixed(0);
    _status = r?.status ?? 'Pending';
    _history.addAll(r?.history ?? const []);
  }

  @override
  void dispose() {
    for (final c in [_serial, _dateCode, _name, _phone, _board, _company, _problem, _error, _remarks, _total, _paid, _historyNote]) {
      c.dispose();
    }
    super.dispose();
  }

  double _number(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;
  double get _due => (_number(_total) - _number(_paid)).clamp(0, double.infinity).toDouble();

  Widget _field(String label, TextEditingController c, {bool number = false, int lines = 1, String? hint}) =>
    Padding(padding: const EdgeInsets.only(bottom: 13), child: TextField(
      controller: c, keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      maxLines: lines, decoration: InputDecoration(labelText: label, hintText: hint, filled: true,
        fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
      onChanged: (_) { if (c == _total || c == _paid) setState(() {}); },
    ));

  Widget _check(String label, bool value, ValueChanged<bool> change) => CheckboxListTile(
    value: value, onChanged: (v) => setState(() => change(v ?? false)),
    dense: true, contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading,
    title: Text(label, style: const TextStyle(fontSize: 13)),
  );

  void _save() {
    if (_name.text.trim().isEmpty || _phone.text.trim().isEmpty || _board.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter customer name, phone and board type')));
      return;
    }
    final now = DateTime.now();
    final old = widget.record;
    final record = RepairRecord(
      id: old?.id ?? now.microsecondsSinceEpoch.toString(),
      serial: _serial.text.trim(), dateCode: _dateCode.text.trim(),
      date: old?.date ?? '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}',
      name: _name.text.trim(), phone: _phone.text.trim(), boardType: _board.text.trim(),
      company: _company.text.trim(), problem: _problem.text.trim(), errorCode: _error.text.trim(),
      remarks: _remarks.text.trim(), status: _status, total: _number(_total), paid: _number(_paid),
      history: List<String>.from(_history),
    );
    Navigator.pop(context, record);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.record == null ? 'New PCB Repair' : 'PCB Repair Details'),
      backgroundColor: Colors.white, actions: [
        IconButton(tooltip: 'Save', onPressed: _save, icon: const Icon(Icons.save_outlined)),
      ]),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      _section('Repair Details', [
        Row(children: [
          Expanded(child: _field('Serial Number', _serial)),
          const SizedBox(width: 10),
          Expanded(child: _field('Date Code', _dateCode)),
        ]),
        _field('Customer Name', _name),
        _field('Mobile Number', _phone, number: true),
        _field('Board Type / Name', _board),
        _field('Company (optional)', _company),
        _check('Include Company in WhatsApp message', _companyInMessage, (v) => _companyInMessage = v),
        _field('Problem (optional)', _problem, lines: 2),
        _check('Include Problem in WhatsApp message', _problemInMessage, (v) => _problemInMessage = v),
        _field('Error Code (optional)', _error),
        _field('Remarks (optional)', _remarks, lines: 2),
        _check('Include Remarks in WhatsApp message', _remarksInMessage, (v) => _remarksInMessage = v),
        DropdownButtonFormField<String>(
          value: _status, decoration: InputDecoration(labelText: 'Status', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
          items: const ['Pending', 'In Progress', 'Complete', 'Customer Decline Completed', 'Delivered']
            .map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: (v) => setState(() => _status = v ?? 'Pending'),
        ),
      ]),
      const SizedBox(height: 14),
      _section('Payment Details', [
        Row(children: [
          Expanded(child: _field('Total Amount', _total, number: true)),
          const SizedBox(width: 10),
          Expanded(child: _field('Paid Amount', _paid, number: true)),
        ]),
        Container(width: double.infinity, padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: const Color(0xFFEAF4FF), borderRadius: BorderRadius.circular(12)),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Due Amount', style: TextStyle(fontWeight: FontWeight.w700)),
            Text('₹${_due.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFB45309), fontSize: 18)),
          ]),
        ),
      ]),
      const SizedBox(height: 14),
      _section('Payment History', [
        Row(children: [
          Expanded(child: TextField(controller: _historyNote, decoration: const InputDecoration(labelText: 'Payment note', hintText: 'e.g. Advance ₹500'))),
          IconButton(onPressed: () {
            if (_historyNote.text.trim().isNotEmpty) {
              setState(() { _history.add(_historyNote.text.trim()); _historyNote.clear(); });
            }
          }, icon: const Icon(Icons.add_circle, color: Color(0xFF0878D1), size: 30)),
        ]),
        if (_history.isEmpty) const Text('No payment history added', style: TextStyle(color: Colors.blueGrey))
        else ..._history.asMap().entries.map((e) => ListTile(
          dense: true, contentPadding: EdgeInsets.zero, title: Text(e.value),
          trailing: IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: () => setState(() => _history.removeAt(e.key))),
        )),
      ]),
      const SizedBox(height: 18),
      SizedBox(height: 52, child: FilledButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('SAVE RECORD'))),
      const SizedBox(height: 30),
    ]),
  );

  Widget _section(String title, List<Widget> children) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: const Color(0xFFEAF3FC), borderRadius: BorderRadius.circular(16)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Color(0xFF174A78))),
      const SizedBox(height: 14), ...children,
    ]),
  );
}
