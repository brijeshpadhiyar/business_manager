/// One Indian state or union territory with its GST state code.
final class IndianState {
  const IndianState(this.code, this.name, this.capitalLat, this.capitalLng);

  /// Two-digit GST state code (first two characters of a GSTIN).
  final String code;

  /// Official English name. Proper noun, shown as-is in every language.
  final String name;

  /// Capital city coordinates, used to centre the address map picker.
  final double capitalLat;
  final double capitalLng;
}

/// GST state codes (CBIC list). Code 25 was merged into 26 in 2020.
abstract final class IndianStates {
  static const List<IndianState> all = [
    IndianState('01', 'Jammu and Kashmir', 34.0837, 74.7973),
    IndianState('02', 'Himachal Pradesh', 31.1048, 77.1734),
    IndianState('03', 'Punjab', 30.7333, 76.7794),
    IndianState('04', 'Chandigarh', 30.7333, 76.7794),
    IndianState('05', 'Uttarakhand', 30.3165, 78.0322),
    IndianState('06', 'Haryana', 30.7333, 76.7794),
    IndianState('07', 'Delhi', 28.6139, 77.2090),
    IndianState('08', 'Rajasthan', 26.9124, 75.7873),
    IndianState('09', 'Uttar Pradesh', 26.8467, 80.9462),
    IndianState('10', 'Bihar', 25.5941, 85.1376),
    IndianState('11', 'Sikkim', 27.3389, 88.6065),
    IndianState('12', 'Arunachal Pradesh', 27.0844, 93.6053),
    IndianState('13', 'Nagaland', 25.6751, 94.1086),
    IndianState('14', 'Manipur', 24.8170, 93.9368),
    IndianState('15', 'Mizoram', 23.7271, 92.7176),
    IndianState('16', 'Tripura', 23.8315, 91.2868),
    IndianState('17', 'Meghalaya', 25.5788, 91.8933),
    IndianState('18', 'Assam', 26.1433, 91.7898),
    IndianState('19', 'West Bengal', 22.5726, 88.3639),
    IndianState('20', 'Jharkhand', 23.3441, 85.3096),
    IndianState('21', 'Odisha', 20.2961, 85.8245),
    IndianState('22', 'Chhattisgarh', 21.2514, 81.6296),
    IndianState('23', 'Madhya Pradesh', 23.2599, 77.4126),
    IndianState('24', 'Gujarat', 23.2156, 72.6369),
    IndianState(
      '26',
      'Dadra and Nagar Haveli and Daman and Diu',
      20.3974,
      72.8328,
    ),
    IndianState('27', 'Maharashtra', 19.0760, 72.8777),
    IndianState('29', 'Karnataka', 12.9716, 77.5946),
    IndianState('30', 'Goa', 15.4909, 73.8278),
    IndianState('31', 'Lakshadweep', 10.5667, 72.6417),
    IndianState('32', 'Kerala', 8.5241, 76.9366),
    IndianState('33', 'Tamil Nadu', 13.0827, 80.2707),
    IndianState('34', 'Puducherry', 11.9416, 79.8083),
    IndianState('35', 'Andaman and Nicobar Islands', 11.6234, 92.7265),
    IndianState('36', 'Telangana', 17.3850, 78.4867),
    IndianState('37', 'Andhra Pradesh', 16.5062, 80.6480),
    IndianState('38', 'Ladakh', 34.1526, 77.5771),
    IndianState('97', 'Other Territory', 20.5937, 78.9629),
  ];

  /// Geographic centre of India, used when no state is known.
  static const double indiaLat = 20.5937;
  static const double indiaLng = 78.9629;

  static IndianState? byCode(String? code) {
    if (code == null) return null;
    for (final s in all) {
      if (s.code == code) return s;
    }
    return null;
  }

  /// Matches a state name returned by a geocoder (case and spacing ignored).
  static IndianState? byName(String? name) {
    final key = _norm(name);
    if (key.isEmpty) return null;
    for (final s in all) {
      if (_norm(s.name) == key) return s;
    }
    return null;
  }

  static bool isValidCode(String? code) => byCode(code) != null;

  static String _norm(String? v) =>
      (v ?? '').toLowerCase().replaceAll('&', 'and').replaceAll(RegExp(r'[^a-z]'), '');
}
