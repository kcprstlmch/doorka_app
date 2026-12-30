import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

List<Factor> verifiedTotp(User? user) => (user?.factors ?? const <Factor>[])
    .where(
      (f) =>
          f.factorType == FactorType.totp && f.status == FactorStatus.verified,
    )
    .toList();

bool requiresTotp(Session session) =>
    verifiedTotp(session.user).isNotEmpty &&
    Supabase.instance.client.auth.mfa
            .getAuthenticatorAssuranceLevel()
            .currentLevel !=
        AuthenticatorAssuranceLevels.aal2;

class TwoFactorPage extends StatefulWidget {
  const TwoFactorPage({super.key, this.login = false});
  final bool login;
  @override
  State<TwoFactorPage> createState() => _TwoFactorState();
}

class _TwoFactorState extends State<TwoFactorPage> {
  final _auth = Supabase.instance.client.auth;
  final _code = TextEditingController();
  late final _account = _auth.currentUser?.id;
  AuthMFAEnrollResponse? _pending;
  String? _selected;
  String? _error;
  bool _busy = false;
  bool _showKey = false;

  bool get _active =>
      mounted && _account != null && _account == _auth.currentUser?.id;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit(String? factor) async {
    if (_busy || !_active) return;
    if (factor != null && _code.text.length != 6) {
      setState(
        () => _error = 'Wpisz sześć cyfr z aplikacji uwierzytelniającej.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (factor == null) {
        if (widget.login) return;
        final result = await _auth.mfa.enroll(issuer: 'Doorka');
        if (_active) setState(() => _pending = result);
      } else {
        await _auth.mfa.challengeAndVerify(factorId: factor, code: _code.text);
        if (!mounted || !_active) return;
        _code.clear();
        if (!widget.login) {
          setState(() => _pending = null);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Potwierdzono drugi składnik logowania.'),
            ),
          );
          Navigator.of(context).pop();
        }
      }
    } catch (_) {
      if (_active) {
        setState(
          () => _error = factor == null
              ? 'Nie udało się rozpocząć konfiguracji. Sprawdź połączenie.'
              : 'Sprawdź połączenie i spróbuj ponownie z aktualnym kodem.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final factors = verifiedTotp(_auth.currentUser);
    final factor = _pending?.id ?? _selected ?? factors.firstOrNull?.id;
    final enrollment = _pending?.totp;
    final verified =
        !widget.login &&
        factors.isNotEmpty &&
        _auth.mfa.getAuthenticatorAssuranceLevel().currentLevel ==
            AuthenticatorAssuranceLevels.aal2;
    return Scaffold(
      appBar: AppBar(title: const Text('Weryfikacja dwuetapowa')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            if (verified)
              const Text('Drugi składnik logowania jest aktywny.')
            else ...[
              if (factor == null)
                const Text(
                  'Dodaj konto Doorka do aplikacji uwierzytelniającej. Przy następnym logowaniu w telefonie wpiszesz również sześciocyfrowy kod. Zachowaj dostęp do tej aplikacji.',
                ),
              if (enrollment != null) ...[
                const Text(
                  'Zeskanuj kod drugim urządzeniem lub wpisz klucz ręcznie. Nie udostępniaj klucza ani zrzutu ekranu.',
                ),
                Center(
                  child: ColoredBox(
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: SvgPicture.string(
                        enrollment.qrCode.split(',').skip(1).join(','),
                        width: 190,
                        height: 190,
                      ),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _showKey = !_showKey),
                  child: Text(
                    _showKey
                        ? 'Ukryj klucz'
                        : 'Pokaż klucz do ręcznego wpisania',
                  ),
                ),
                if (_showKey) Text(enrollment.secret),
              ],
              if (factors.length > 1)
                DropdownButton<String>(
                  value: factor,
                  isExpanded: true,
                  items: [
                    for (var i = 0; i < factors.length; i++)
                      DropdownMenuItem(
                        value: factors[i].id,
                        child: Text(
                          factors[i].friendlyName ?? 'Urządzenie ${i + 1}',
                        ),
                      ),
                  ],
                  onChanged: (v) => setState(() => _selected = v),
                ),
              if (factor != null)
                TextField(
                  controller: _code,
                  enabled: !_busy,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Kod z aplikacji uwierzytelniającej',
                  ),
                  onSubmitted: (_) => _submit(factor),
                ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : () => _submit(factor),
                child: Text(
                  factor == null ? 'Rozpocznij konfigurację' : 'Potwierdź kod',
                ),
              ),
            ],
            if (widget.login)
              TextButton(
                onPressed: _busy
                    ? null
                    : () => _auth.signOut(scope: SignOutScope.local),
                child: const Text('Wyloguj się'),
              ),
          ],
        ),
      ),
    );
  }
}
