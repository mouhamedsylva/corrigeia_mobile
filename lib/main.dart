import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/session.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final font in ['Bricolage', 'Figtree']) {
      yield LicenseEntryWithLineBreaks([
        font,
      ], await rootBundle.loadString('assets/fonts/OFL-$font.txt'));
    }
  });
  await initializeDateFormatting('fr');
  final tokens = await const TokenStore().read();
  runApp(
    ProviderScope(
      overrides: [initialTokensProvider.overrideWithValue(tokens)],
      observers: const [ErrorLog()],
      // Errors are shown at once, with a button to try again.
      retry: (_, _) => null,
      child: const CorrigeApp(),
    ),
  );
}
