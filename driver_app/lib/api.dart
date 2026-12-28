import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'dates.dart';
import 'money.dart';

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
    required this.hasEv,
    this.fuelPerDay,
    this.kmPerDay,
    this.invitedBy,
  });

  factory Driver.fromJson(Map<String, dynamic> json) => Driver(
    fullName: json['full_name'] as String,
    phone: json['phone'] as String,
    hasEv: json['has_ev'] as bool,
    fuelPerDay: json['fuel_per_day'] as String?,
    kmPerDay: json['km_per_day'] as int?,
    invitedBy: json['invited_by']?['full_name'] as String?,
  );

  final String fullName;
  final String phone;

  /// Opens the Tasks tab. Only the backend decides this.
  final bool hasEv;

  /// US dollars, like "12.00". Null until the driver answers.
  final String? fuelPerDay;
  final int? kmPerDay;

  /// The name of the friend whose code they typed. Null if they typed none.
  final String? invitedBy;

  bool get hasAnswered => fuelPerDay != null && kmPerDay != null;
}

/// This driver's own code, and how many friends used it.
class Invites {
  const Invites({
    required this.code,
    required this.dollarsPerFriend,
    required this.usedCode,
    required this.gotLoan,
  });

  factory Invites.fromJson(Map<String, dynamic> json) => Invites(
    code: json['code'] as String,
    dollarsPerFriend: json['dollars_per_friend'] as int,
    usedCode: json['used_code'] as int,
    gotLoan: json['got_loan'] as int,
  );

  final String code;
  final int dollarsPerFriend;
  final int usedCode;
  final int gotLoan;
}

/// The backend's estimate for this driver with one car, in whole US dollars.
class Savings {
  const Savings({
    required this.fuelPerMonth,
    required this.chargingPerMonth,
    required this.savedPerMonth,
  });

  factory Savings.fromJson(Map<String, dynamic> json) => Savings(
    fuelPerMonth: json['fuel_per_month'] as int,
    chargingPerMonth: json['charging_per_month'] as int,
    savedPerMonth: json['saved_per_month'] as int,
  );

  final int fuelPerMonth;
  final int chargingPerMonth;

  /// Below zero when the EV would cost more than fuel.
  final int savedPerMonth;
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
    required this.loanProductId,
    required this.bank,
    required this.name,
    required this.interestRate,
    required this.isFlat,
    required this.paymentPerMonth,
    required this.totalInterest,
  });

  factory LoanOffer.fromJson(Map<String, dynamic> json) => LoanOffer(
    loanProductId: json['loan_product_id'] as String,
    bank: json['bank'] as String,
    name: json['name'] as String,
    interestRate: json['interest_rate'] as String,
    isFlat: json['interest_type'] == 'flat',
    paymentPerMonth: json['payment_per_month'] as int,
    totalInterest: json['total_interest'] as int,
  );

  final String loanProductId;
  final String bank;
  final String name;

  /// Percent per year, like "9.50".
  final String interestRate;

  /// Flat: interest on the full loan. If false: only on what is still owed.
  final bool isFlat;
  final int paymentPerMonth;
  final int totalInterest;

  String get interestInWords => _interestInWords(interestRate, isFlat: isFlat);
}

/// Like "9.5% a year on what you still owe".
String _interestInWords(String interestRate, {required bool isFlat}) {
  // Shows "9.50" as "9.5", and "6.00" as "6".
  final rate = interestRate.replaceFirst(RegExp(r'\.?0+$'), '');
  return isFlat
      ? '$rate% a year on the full loan'
      : '$rate% a year on what you still owe';
}

/// The loans for one car, deposit and number of months, cheapest first.
class LoanOffers {
  const LoanOffers({
    required this.depositPercent,
    required this.months,
    required this.price,
    required this.deposit,
    required this.loanAmount,
    required this.offers,
  });

  factory LoanOffers.fromJson(
    Map<String, dynamic> json, {
    required int depositPercent,
    required int months,
  }) => LoanOffers(
    depositPercent: depositPercent,
    months: months,
    price: json['price'] as String,
    deposit: json['deposit'] as String,
    loanAmount: json['loan_amount'] as String,
    offers: [
      for (final offer in json['offers'] as List) LoanOffer.fromJson(offer),
    ],
  );

  /// The choice these loans were asked for.
  final int depositPercent;
  final int months;

  /// US dollars, like "2500.00".
  final String price;
  final String deposit;
  final String loanAmount;
  final List<LoanOffer> offers;
}

/// Where and when the bank meets the driver.
class Meeting {
  const Meeting({
    required this.at,
    required this.branch,
    required this.address,
    required this.phone,
    required this.mapsUrl,
  });

  factory Meeting.fromJson(DateTime at, Map<String, dynamic> branch) => Meeting(
    at: inCambodia(at),
    branch: branch['name'] as String,
    address: branch['address'] as String,
    phone: branch['phone'] as String,
    mapsUrl: branch['maps_url'] as String?,
  );

  /// The day and time on a clock in Cambodia.
  final DateTime at;
  final String branch;
  final String address;
  final String phone;

  /// A Google Maps link, if Switch added one.
  final String? mapsUrl;
}

/// Started and cancelled come after the meeting with the bank.
enum ApplicationStatus { waiting, approved, refused, started, cancelled }

/// A loan this driver asked a bank for.
class LoanApplication {
  const LoanApplication({
    required this.id,
    required this.status,
    required this.loanProductId,
    required this.bank,
    required this.carName,
    required this.carPhoto,
    required this.deposit,
    required this.loanAmount,
    required this.interestInWords,
    required this.paymentPerMonth,
    required this.months,
    required this.appliedAt,
    required this.answeredAt,
    required this.closedAt,
    required this.refusalReason,
    required this.meeting,
    required this.hasNewAnswer,
  });

  factory LoanApplication.fromJson(Map<String, dynamic> json) {
    final {'brand': brand, 'model': model, 'year': year} = json['car'] as Map;
    final loan = json['loan_product'] as Map<String, dynamic>;
    return LoanApplication(
      id: json['id'] as String,
      status: .values.byName(json['status'] as String),
      loanProductId: loan['id'] as String,
      bank: loan['bank']['name'] as String,
      carName: '$brand $model $year',
      carPhoto: json['car']['photo'] as String?,
      deposit: json['deposit'] as String,
      loanAmount: json['loan_amount'] as String,
      interestInWords: _interestInWords(
        json['interest_rate'] as String,
        isFlat: json['interest_type'] == 'flat',
      ),
      // Whole dollars, like when they applied.
      paymentPerMonth: double.parse(json['payment_per_month'] as String)
          .round(),
      months: json['months'] as int,
      appliedAt: inCambodia(DateTime.parse(json['created_at'] as String)),
      answeredAt: switch (json['decided_at']) {
        final String at => inCambodia(DateTime.parse(at)),
        _ => null,
      },
      closedAt: switch (json['closed_at']) {
        final String at => inCambodia(DateTime.parse(at)),
        _ => null,
      },
      refusalReason: json['refusal_reason'] as String?,
      meeting: switch ((json['meeting_at'], json['branch'])) {
        (final String at, final Map<String, dynamic> branch) =>
          Meeting.fromJson(DateTime.parse(at), branch),
        _ => null,
      },
      hasNewAnswer: json['has_new_answer'] as bool,
    );
  }

  final String id;
  final ApplicationStatus status;
  final String loanProductId;
  final String bank;
  final String carName;
  final String? carPhoto;

  /// US dollars, like "2500.00".
  final String deposit;
  final String loanAmount;
  final String interestInWords;
  final int paymentPerMonth;
  final int months;

  /// These 3 are on a clock in Cambodia.
  final DateTime appliedAt;

  /// When the bank said yes or no.
  final DateTime? answeredAt;

  /// When the loan started or didn't go ahead.
  final DateTime? closedAt;

  /// What the bank typed. Null unless they refused or it didn't go ahead.
  final String? refusalReason;

  /// Null unless they approved. The oldest approved ones don't have one either.
  final Meeting? meeting;

  /// The bank answered or changed the meeting, and the driver hasn't seen it yet.
  final bool hasNewAnswer;
}

/// The documents a driver needs before they can apply for a loan.
enum DocumentKind {
  idCard('id_card', 'ID card', minPhotos: 2, maxPhotos: 2),
  grabIncome('grab_income', 'Grab income screenshot'),
  drivingLicence('driving_licence', 'Driving licence'),
  addressProof(
    'address_proof',
    'Family book or proof of address',
    maxPhotos: 5,
  );

  const DocumentKind(
    this.backendName,
    this.label, {
    this.minPhotos = 1,
    this.maxPhotos = 1,
  });

  final String backendName;
  final String label;

  /// The ID card needs both sides.
  final int minPhotos;

  /// With 1, a new photo replaces the old one.
  final int maxPhotos;

  /// What to add, for a document that can have more than one photo.
  String? hint(int photos) => switch (photos) {
    0 when this == idCard => '2 photos: front and back',
    1 when this == idCard => '1 of 2 photos. Add the other side.',
    0 when maxPhotos > 1 => 'Up to $maxPhotos photos',
    _ => null,
  };
}

/// One photo of a document. The photo itself comes from Api.documentPhoto.
class DriverDocument {
  const DriverDocument({required this.id, required this.kind});

  factory DriverDocument.fromJson(Map<String, dynamic> json) => DriverDocument(
    id: json['id'] as String,
    kind: DocumentKind.values.firstWhere(
      (kind) => kind.backendName == json['kind'],
    ),
  );

  final String id;
  final DocumentKind kind;
}

enum TaskType { trips, distance }

enum RewardType { percent, dollars }

/// What a task gives: some percent or dollars off one charge.
class Discount {
  const Discount({required this.type, required this.amount, required this.max});

  factory Discount.fromJson(Map<String, dynamic> json) => Discount(
    type: .values.byName(json['reward_type'] as String),
    amount: json['reward_amount'] as String,
    max: json['reward_max'] as String?,
  );

  final RewardType type;

  /// Percent or US dollars, like "20.00".
  final String amount;

  /// The most US dollars a percent can take off. Null for dollars.
  final String? max;
}

/// A goal that earns a discount on charging, with this driver's own progress.
class DriverTask {
  const DriverTask({
    required this.id,
    required this.type,
    required this.goal,
    required this.progress,
    required this.discount,
    required this.endsOn,
    required this.hasEnded,
    required this.isClaimed,
  });

  factory DriverTask.fromJson(Map<String, dynamic> json) => DriverTask(
    id: json['id'] as String,
    type: .values.byName(json['type'] as String),
    goal: json['goal'] as int,
    progress: json['progress'] as int,
    discount: .fromJson(json),
    endsOn: DateTime.parse(json['ends_on'] as String),
    hasEnded: json['has_ended'] as bool,
    isClaimed: json['is_claimed'] as bool,
  );

  final String id;
  final TaskType type;

  /// How many trips or km.
  final int goal;

  /// The backend adds this up. It can be more than the goal.
  final int progress;
  final Discount discount;

  /// The last day that counts.
  final DateTime endsOn;
  final bool hasEnded;
  final bool isClaimed;

  /// Only shows the button. The backend checks it again.
  bool get canClaim => progress >= goal && !isClaimed;
}

/// A discount this driver claimed.
class Reward {
  const Reward({
    required this.id,
    required this.taskType,
    required this.goal,
    required this.discount,
    required this.useBy,
    required this.hasExpired,
    required this.usedOn,
  });

  factory Reward.fromJson(Map<String, dynamic> json) => Reward(
    id: json['id'] as String,
    taskType: .values.byName(json['task_type'] as String),
    goal: json['goal'] as int,
    discount: .fromJson(json),
    useBy: DateTime.parse(json['use_by'] as String),
    hasExpired: json['has_expired'] as bool,
    usedOn: switch (json['used_on']) {
      final String day => DateTime.parse(day),
      _ => null,
    },
  );

  final String id;

  /// What they did for it.
  final TaskType taskType;
  final int goal;
  final Discount discount;

  /// The last day it works.
  final DateTime useBy;
  final bool hasExpired;

  /// The day it paid for a charge. Null until then.
  final DateTime? usedOn;
}

/// A reward this driver can use for one bill.
class BillReward {
  const BillReward({required this.reward, required this.centsOff});

  factory BillReward.fromJson(Map<String, dynamic> json) => BillReward(
    reward: .fromJson(json),
    centsOff: toCents(json['discount'] as String),
  );

  final Reward reward;

  /// What it takes off this bill. The backend works this out.
  final int centsOff;
}

/// One charge to pay. All the money is in cents, so adding it up is exact.
class Bill {
  const Bill({
    required this.id,
    required this.stationName,
    required this.kwh,
    required this.total,
    required this.createdAt,
    required this.isPaid,
    required this.receipt,
    required this.balance,
    required this.rewards,
  });

  factory Bill.fromJson(Map<String, dynamic> json) => Bill(
    id: json['id'] as String,
    stationName: json['station_name'] as String,
    kwh: double.parse(json['kwh'] as String),
    total: toCents(json['total'] as String),
    createdAt: inCambodia(DateTime.parse(json['created_at'] as String)),
    isPaid: json['is_paid'] as bool,
    receipt: switch (json['receipt']) {
      final Map<String, dynamic> receipt => .fromJson(receipt),
      _ => null,
    },
    balance: toCents(json['balance'] as String),
    rewards: [for (final reward in json['rewards'] as List) .fromJson(reward)],
  );

  final String id;
  final String stationName;
  final double kwh;

  /// "24 kWh", or "24.5 kWh"
  String get energy => '${'$kwh'.replaceFirst(RegExp(r'\.0$'), '')} kWh';

  final int total;

  /// In Cambodia's time.
  final DateTime createdAt;
  final bool isPaid;

  /// Only if this driver paid it, not someone else.
  final Receipt? receipt;

  /// What is in the driver's Grab wallet.
  final int balance;

  /// The biggest discount first.
  final List<BillReward> rewards;
}

/// What the driver gets back after paying. The money is in cents.
class Receipt {
  const Receipt({
    required this.discount,
    required this.paid,
    required this.paidAt,
    required this.balance,
  });

  factory Receipt.fromJson(Map<String, dynamic> json) => Receipt(
    discount: toCents(json['discount'] as String),
    paid: toCents(json['paid'] as String),
    paidAt: inCambodia(DateTime.parse(json['paid_at'] as String)),
    balance: toCents(json['balance'] as String),
  );

  final int discount;
  final int paid;

  /// In Cambodia's time.
  final DateTime paidAt;

  /// What is left in the wallet.
  final int balance;
}

/// A place to charge the car.
class ChargingStation {
  const ChargingStation({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.powerKw,
    required this.ports,
    required this.pricePerKwh,
    required this.openingHours,
  });

  factory ChargingStation.fromJson(Map<String, dynamic> json) =>
      ChargingStation(
        id: json['id'] as String,
        name: json['name'] as String,
        address: json['address'] as String,
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        powerKw: json['power_kw'] as int,
        ports: {
          for (final (field, plug) in const [
            ('ccs2_ports', 'CCS2'),
            ('gbt_ports', 'GB/T'),
            ('type2_ports', 'Type 2'),
          ])
            if (json[field] case final int count when count > 0) plug: count,
        },
        pricePerKwh: json['price_per_kwh'] as String?,
        openingHours: json['opening_hours'] as String?,
      );

  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;

  /// The fastest charger. More kW means less waiting.
  final int powerKw;

  /// How many cables of each shape, like {'CCS2': 4}. It has to fit the car.
  final Map<String, int> ports;

  /// US dollars, like "0.3400". Null when nobody knows it.
  final String? pricePerKwh;
  final String? openingHours;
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

  /// Saves whose code this driver typed. Returns the updated driver.
  Future<Driver> addInviteCode(String token, String code) async =>
      Driver.fromJson(
        await _send(
          'POST',
          '/driver/invite-code',
          token: token,
          body: {'code': code},
        ),
      );

  /// The backend refuses drivers without an EV.
  Future<Invites> invites(String token) async =>
      Invites.fromJson(await _send('GET', '/driver/invites', token: token));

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
    depositPercent: depositPercent,
    months: months,
  );

  /// Sends a loan application to the bank. The driver has agreed to share their
  /// details.
  Future<void> apply(
    String token, {
    required Car car,
    required LoanOffers offers,
    required LoanOffer offer,
  }) => _send(
    'POST',
    '/driver/loan-applications',
    token: token,
    body: {
      'car_id': car.id,
      'loan_product_id': offer.loanProductId,
      'deposit_percent': offers.depositPercent,
      'months': offers.months,
      // What they saw. The backend refuses if it is different by now.
      'payment_per_month': offer.paymentPerMonth,
      'agreed': true,
    },
  );

  /// This driver's own applications, newest first.
  Future<List<LoanApplication>> applications(String token) async {
    final data =
        await _send('GET', '/driver/loan-applications', token: token) as List;
    return [for (final item in data) LoanApplication.fromJson(item)];
  }

  /// Remembers that the driver saw the banks' answers to these.
  Future<void> markSeen(String token, List<String> applicationIds) => _send(
    'POST',
    '/driver/loan-applications/seen',
    token: token,
    body: {'application_ids': applicationIds},
  );

  /// The photos of documents this driver added, oldest first.
  Future<List<DriverDocument>> documents(String token) async {
    final data = await _send('GET', '/driver/documents', token: token) as List;
    return [for (final item in data) DriverDocument.fromJson(item)];
  }

  /// [replaces] is the id of the photo that goes away when this one is saved.
  Future<DriverDocument> addDocument(
    String token,
    DocumentKind kind,
    Uint8List photo, {
    String? replaces,
  }) async {
    final request = http.MultipartRequest('POST', _address('/driver/documents'))
      ..fields['kind'] = kind.backendName
      ..fields.addAll({'replaces': ?replaces})
      ..files.add(
        http.MultipartFile.fromBytes('photo', photo, filename: 'photo.jpg'),
      );
    final response = await _answer(request, token: token, timeout: _photoTime);
    return DriverDocument.fromJson(jsonDecode(response.body));
  }

  /// The picture itself. Unlike car photos, the backend checks the login first.
  Future<Uint8List> documentPhoto(String token, String documentId) async {
    final request = http.Request(
      'GET',
      _address('/driver/documents/$documentId/photo'),
    );
    final response = await _answer(request, token: token, timeout: _photoTime);
    return response.bodyBytes;
  }

  Future<void> removeDocument(String token, String documentId) =>
      _send('DELETE', '/driver/documents/$documentId', token: token);

  Future<List<ChargingStation>> chargingStations(String token) async {
    final data =
        await _send('GET', '/driver/charging-stations', token: token) as List;
    return [for (final item in data) ChargingStation.fromJson(item)];
  }

  /// The backend refuses drivers without an EV.
  Future<List<DriverTask>> tasks(String token) async {
    final data = await _send('GET', '/driver/tasks', token: token) as List;
    return [for (final item in data) DriverTask.fromJson(item)];
  }

  Future<void> claim(String token, String taskId) =>
      _send('POST', '/driver/tasks/$taskId/claim', token: token);

  /// This driver's own rewards. The ones that still work come first.
  Future<List<Reward>> rewards(String token) async {
    final data = await _send('GET', '/driver/rewards', token: token) as List;
    return [for (final item in data) Reward.fromJson(item)];
  }

  Future<Bill> bill(String token, String billId) async => Bill.fromJson(
    await _send('GET', '/driver/payments/$billId', token: token),
  );

  /// Pays from the driver's Grab wallet. Sends no price: the backend knows it.
  /// Paying the same bill again only gives the same receipt back.
  Future<Receipt> pay(String token, String billId, {String? rewardId}) async =>
      Receipt.fromJson(
        await _send(
          'POST',
          '/driver/payments/$billId/pay',
          token: token,
          body: {'reward_id': rewardId},
        ),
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
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final response = await _answer(request, token: token);
    if (response.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  /// Photos are much bigger than text, and phone internet can be slow.
  static const _photoTime = Duration(seconds: 60);

  /// Sends any request. Throws an ApiException if the backend refuses it.
  Future<http.Response> _answer(
    http.BaseRequest request, {
    String? token,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    final response = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(timeout);
    if (response.statusCode >= 400) throw ApiException(response.statusCode);
    return response;
  }
}
