/// Contract for checking network availability before remote data requests.
///
/// A concrete implementation (e.g., backed by connectivity_plus) will be wired
/// in dependency injection during the Supabase integration phase.
abstract interface class NetworkInfo {
  Future<bool> get isConnected;
}
