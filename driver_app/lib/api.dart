import 'dart:convert';

import 'package:http/http.dart' as http;

/// Where the backend is. For testing, change it with --dart-define=API_URL=...
const _apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'https://switch-api.komnottra.org',
);

/// The backend answered, but refused the request.
class ApiException implements Exception {
  const ApiException(this.statusCode);

  final int statusCode;
}

class Driver {
  const Driver({
    required this.fullName,
    required this.phone,
    this.fuelPerDay,
    this.kmPerDay,
  });

  factory Driver.fromJson(Map<String, dynamic> json) => Driver(
    fullName: json['full_name'] as String,
    phone: json['phone'] as String,
    fuelPerDay: json['fuel_per_day'] as String?,
    kmPerDay: json['km_per_day'] as int?,
  );

  final String fullName;
  final String phone;

  /// US dollars, like "12.00". Null until the driver answers.
  final String? fuelPerDay;
  final int? kmPerDay;

  bool get hasAnswered => fuelPerDay != null && kmPerDay != null;
}

/// The backend's estimate for this driver with one car, in whole US dollars.
class Savings {
  const Savings({
    required this.fuelPerMonth,
    required this.chargingPerMonth,
    required this.savedPerMonth,
    required this.fullChargeCost,
    required this.fullChargeDays,
  });

  factory Savings.fromJson(Map<String, dynamic> json) => Savings(
    fuelPerMonth: json['fuel_per_month'] as int,
    chargingPerMonth: json['charging_per_month'] as int,
    savedPerMonth: json['saved_per_month'] as int,
    fullChargeCost: json['full_charge_cost'] as int,
    fullChargeDays: (json['full_charge_days'] as num).toDouble(),
  );

  final int fuelPerMonth;
  final int chargingPerMonth;

  /// Below zero when the EV would cost more than fuel.
  final int savedPerMonth;
  final int fullChargeCost;
  final double fullChargeDays;
}

class Car {
  const Car({
    required this.id,
    required this.brand,
    required this.model,
    required this.year,
    required this.price,
    required this.rangeKm,
    this.photo,
    this.savings,
  });

  factory Car.fromJson(Map<String, dynamic> json) => Car(
    id: json['id'] as String,
    brand: json['brand'] as String,
    model: json['model'] as String,
    year: json['year'] as int,
    price: json['price'] as String,
    rangeKm: json['range_km'] as int,
    photo: json['photo'] as String?,
    savings: switch (json['savings']) {
      final Map<String, dynamic> savings => Savings.fromJson(savings),
      _ => null,
    },
  );

  final String id;
  final String brand;
  final String model;
  final int year;

  /// US dollars, like "24500.50". Kept as text so it stays exact.
  final String price;
  final int rangeKm;

  /// A file name. Api.photoUrl turns it into an address.
  final String? photo;

  /// Null if the driver hasn't answered, or the car has no battery size.
  final Savings? savings;

  String get name => '$brand $model';
}

/// One bank's loan for one car. The dollars are the backend's estimate.
class LoanOffer {
  const LoanOffer({
    required this.bank,
    required this.name,
    required this.interestRate,
    required this.isFlat,
    required this.paymentPerMonth,
    required this.totalInterest,
  });

  factory LoanOffer.fromJson(Map<String, dynamic> json) => LoanOffer(
    bank: json['bank'] as String,
    name: json['name'] as String,
    interestRate: json['interest_rate'] as String,
    isFlat: json['interest_type'] == 'flat',
    paymentPerMonth: json['payment_per_month'] as int,
    totalInterest: json['total_interest'] as int,
  );

  final String bank;
  final String name;

  /// Percent per year, like "9.50".
  final String interestRate;

  /// Flat: interest on the full loan. If false: only on what is still owed.
  final bool isFlat;
  final int paymentPerMonth;
  final int totalInterest;
}

/// The loans for one car, deposit and number of months, cheapest first.
class LoanOffers {
  const LoanOffers({
    required this.months,
    required this.deposit,
    required this.loanAmount,
    required this.offers,
  });

  factory LoanOffers.fromJson(
    Map<String, dynamic> json, {
    required int months,
  }) => LoanOffers(
    months: months,
    deposit: json['deposit'] as String,
    loanAmount: json['loan_amount'] as String,
    offers: [
      for (final offer in json['offers'] as List) LoanOffer.fromJson(offer),
    ],
  );

  /// The number of months these loans were asked for.
  final int months;

  /// US dollars, like "2500.00".
  final String deposit;
  final String loanAmount;
  final List<LoanOffer> offers;
}

// resolve() lets the browser version use a short address like /api.
Uri _address(String path) => Uri.base.resolve('$_apiUrl$path');

/// The only place in the app that calls the backend.
class Api {
  Api({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Returns the login token.
  Future<String> login(String phone, String password) async {
    final data = await _send(
      'POST',
      '/driver/login',
      body: {'phone': phone, 'password': password},
    );
    return data['token'] as String;
  }

  Future<Driver> me(String token) async =>
      Driver.fromJson(await _send('GET', '/driver/me', token: token));

  /// Saves the 2 answers about their driving. Returns the updated driver.
  Future<Driver> saveDriving(
    String token,
    String fuelPerDay,
    int kmPerDay,
  ) async => Driver.fromJson(
    await _send(
      'PATCH',
      '/driver/me',
      token: token,
      body: {'fuel_per_day': fuelPerDay, 'km_per_day': kmPerDay},
    ),
  );

  Future<List<Car>> cars(String token) async {
    final data = await _send('GET', '/driver/cars', token: token) as List;
    return [for (final car in data) Car.fromJson(car)];
  }

  Future<LoanOffers> loanOffers(
    String token, {
    required String carId,
    required int depositPercent,
    required int months,
  }) async => LoanOffers.fromJson(
    await _send(
      'GET',
      '/driver/loan-offers'
          '?car_id=$carId&deposit_percent=$depositPercent&months=$months',
      token: token,
    ),
    months: months,
  );

  static String photoUrl(String photo) => '${_address('/car-photos/$photo')}';

  Future<void> logout(String token) =>
      _send('POST', '/driver/logout', token: token);

  /// Returns the JSON answer: a map, a list, or null if it was empty.
  Future<dynamic> _send(
    String method,
    String path, {
    String? token,
    Object? body,
  }) async {
    final request = http.Request(method, _address(path));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final response = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 15));
    if (response.statusCode >= 400) throw ApiException(response.statusCode);
    if (response.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }
}
