/// What the backend could not serve when it answers a connect with 2332.
enum UnavailableReason {
  /// The requested location; also what an answer without a reason means.
  location,

  /// Only the city: its country still has servers of the same kind.
  city,

  /// The favorite IP.
  favoriteIp;

  static UnavailableReason from(String? reason) => switch (reason) {
    'city_unavailable' => city,
    'target_ip_unavailable' || 'target_ip_instance' => favoriteIp,
    _ => location,
  };
}
