import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../data/outbox.dart';
import '../../widgets/common.dart';
import '../../widgets/score_mark.dart';

enum _Channel {
  whatsapp('WhatsApp'),
  sms('SMS'),
  email('E-mail');

  const _Channel(this.label);
  final String label;
}

/// Sign-in with a code received on the phone: no password to remember.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  static const _resendAfter = 45;

  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _code = TextEditingController();
  _Channel _channel = .whatsapp;

  /// Set once a code was sent.
  String? _challengeId;
  String? _codeError;
  bool _checking = false;
  int _wait = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _phone.dispose();
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  bool get _byEmail => _channel == .email;

  /// Senegalese numbers are typed without their prefix.
  String get _destination {
    if (_byEmail) return _email.text.trim();
    final digits = _phone.text.replaceAll(RegExp(r'[^\d+]'), '');
    return digits.startsWith('+') ? digits : '+221$digits';
  }

  Future<void> _requestCode() async {
    if (_challengeId == null && !_form.currentState!.validate()) return;
    final body = await ref.read(apiProvider).post('/auth/otp/request', {
      'channel': _channel.name,
      'destination': _destination,
    });
    if (!mounted) return;
    setState(() {
      _challengeId = body['challengeId'] as String;
      _code.clear();
      _codeError = null;
      _wait = _resendAfter;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _wait--);
      if (_wait == 0) timer.cancel();
    });
  }

  Future<void> _verify(String code) async {
    if (code.length != 6 || _checking) return;
    setState(() => _checking = true);
    try {
      final body = await ref.read(apiProvider).post('/auth/otp/verify', {
        'challengeId': _challengeId,
        'code': code,
      });
      final tokens = (
        access: body['accessToken'] as String,
        refresh: body['refreshToken'] as String,
      );
      await _ownPhoneData(tokens);
      // The router then opens the home screen.
      await ref.read(sessionProvider.notifier).save(tokens);
    } on ApiException catch (e) {
      if (!mounted) return;
      _code.clear();
      setState(() => _codeError = e.message);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  /// After a session that expired, the phone may still hold the classes and
  /// copies of another teacher: they must not be shown, nor sent from here.
  Future<void> _ownPhoneData(Tokens tokens) async {
    final db = ref.read(databaseProvider);
    final teacher = teacherIdOf(tokens);
    if (await db.cached('teacher') != teacher) {
      await ref.read(outboxProvider.notifier).clear();
      await db.cache('teacher', teacher);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colors.surface,
    body: SingleChildScrollView(
      child: Column(
        children: [
          const _Header(),
          PageWidth(
            max: 460,
            child: Padding(
              padding: const .fromLTRB(24, 28, 24, 32),
              child: _challengeId == null ? _askAddress() : _askCode(),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _askAddress() => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: .stretch,
      children: [
        LabeledField(
          label: 'Recevoir mon code par',
          child: SegmentedButton<_Channel>(
            showSelectedIcon: false,
            segments: [
              for (final c in _Channel.values)
                ButtonSegment(value: c, label: Text(c.label)),
            ],
            selected: {_channel},
            onSelectionChanged: (s) => setState(() => _channel = s.single),
          ),
        ),
        if (_byEmail)
          LabeledField(
            label: 'Adresse e-mail',
            child: TextFormField(
              key: const ValueKey('email'),
              controller: _email,
              keyboardType: .emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(hintText: 'nom@exemple.sn'),
              validator: (v) =>
                  v != null && RegExp(r'^\S+@\S+\.\S+$').hasMatch(v.trim())
                  ? null
                  : 'Adresse e-mail incomplète',
            ),
          )
        else
          LabeledField(
            label: 'Numéro de téléphone',
            child: TextFormField(
              key: const ValueKey('phone'),
              controller: _phone,
              keyboardType: .phone,
              autofillHints: const [AutofillHints.telephoneNumberNational],
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d +]')),
              ],
              decoration: InputDecoration(
                // Unlike prefixText, visible before the field is touched.
                prefixIcon: Padding(
                  padding: const .only(left: 16, right: 10),
                  child: Text('+221', style: context.text.bodyLarge),
                ),
                prefixIconConstraints: const BoxConstraints(),
                hintText: '77 123 45 67',
              ),
              validator: (_) =>
                  RegExp(
                    r'^(\+2217\d{8}|\+(?!221)\d{8,15})$',
                  ).hasMatch(_destination)
                  ? null
                  : 'Numéro incomplet, par exemple 77 123 45 67',
            ),
          ),
        const SizedBox(height: 4),
        ActionButton(label: 'Recevoir mon code', onPressed: _requestCode),
      ],
    ),
  );

  Widget _askCode() => Column(
    crossAxisAlignment: .stretch,
    children: [
      LabeledField(
        label: 'Code à 6 chiffres',
        child: TextField(
          controller: _code,
          autofocus: true,
          enabled: !_checking,
          keyboardType: .number,
          textAlign: .center,
          maxLength: 6,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: context.text.headlineMedium!.copyWith(
            letterSpacing: 10,
            fontFeatures: tabular,
          ),
          decoration: InputDecoration(
            counterText: '',
            errorText: _codeError,
            helperText: 'Envoyé par ${_channel.label} à $_destination',
          ),
          onChanged: _verify,
        ),
      ),
      if (_checking)
        const Center(
          child: Padding(padding: .all(12), child: CircularProgressIndicator()),
        ),
      ActionButton(
        kind: .text,
        label: _wait > 0
            ? 'Renvoyer le code dans $_wait s'
            : 'Renvoyer le code',
        onPressed: _wait > 0 ? null : _requestCode,
      ),
      TextButton(
        onPressed: () => setState(() => _challengeId = null),
        child: Text(_byEmail ? 'Changer d’adresse' : 'Changer de numéro'),
      ),
    ],
  );
}

/// A sheet of ruled paper, with a mark in red ink.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.ink.paper,
    child: RuledPaper(
      child: SafeArea(
        bottom: false,
        child: PageWidth(
          max: 560,
          child: Padding(
            padding: const .fromLTRB(48, 36, 24, 27),
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Row(
                  mainAxisAlignment: .spaceBetween,
                  children: [
                    Text(
                      'CorrigeIA',
                      style: context.text.titleLarge!.copyWith(
                        color: context.colors.primary,
                      ),
                    ),
                    Transform.rotate(
                      angle: -0.12,
                      child: const ScoreMark(
                        score: 16.5,
                        maxScore: 20,
                        validated: true,
                        size: 104,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  'Photographiez les copies, gardez le dernier mot.',
                  style: context.text.displaySmall!.copyWith(
                    fontSize: 31,
                    // One line of text per strong line of the paper.
                    height: 36 / 31,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
