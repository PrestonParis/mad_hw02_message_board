/// Build switches, passed with --dart-define.
///   USE_EMULATORS=true  -> Auth + Firestore use the local Emulator Suite
///   EMULATOR_HOST       -> 10.0.2.2 (Android emulator) by default
class Env {
  static const bool useEmulators = bool.fromEnvironment('USE_EMULATORS');
  static const String emulatorHost = String.fromEnvironment('EMULATOR_HOST', defaultValue: '10.0.2.2');
}
