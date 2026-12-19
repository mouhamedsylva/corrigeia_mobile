/// Set at build time: `flutter run --dart-define=API_URL=https://…`.
/// By default, the computer running the Android emulator.
const apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://10.0.2.2:3000',
);
