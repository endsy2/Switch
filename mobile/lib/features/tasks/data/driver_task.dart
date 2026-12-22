enum TaskKind { distance, trips, charging }

class DriverTask {
  const DriverTask({
    required this.kind,
    required this.titleKm,
    required this.titleEn,
    required this.progress,
    required this.goal,
    this.discountPct = 0,
    this.creditCents = 0,
    this.daysLeft = 0,
    this.claimed = false,
  });

  final TaskKind kind;
  final String titleKm, titleEn;
  final int progress, goal;

  /// The reward is a charging discount or, when that is 0, charging credit.
  final int discountPct, creditCents;
  final int daysLeft;
  final bool claimed;

  bool get done => progress >= goal;
  bool get claimable => done && !claimed;
  double get fraction => (progress / goal).clamp(0, 1).toDouble();

  /// Battery cells: one per unit, or ten equal parts for big goals such as 300 km.
  int get cells => goal <= 20 ? goal : 10;
  int get cellsOn => (progress * cells ~/ goal).clamp(0, cells);

  DriverTask claim() => DriverTask(
    kind: kind,
    titleKm: titleKm,
    titleEn: titleEn,
    progress: progress,
    goal: goal,
    discountPct: discountPct,
    creditCents: creditCents,
    daysLeft: daysLeft,
    claimed: true,
  );
}

/// What the driver should see first: a reward to claim, else the one closest to done.
DriverTask? nextReward(List<DriverTask> tasks) {
  final open = tasks.where((x) => !x.claimed).toList()
    ..sort((a, b) => b.fraction.compareTo(a.fraction));
  return open.firstOrNull;
}

/// Bonus per friend who switches, by the vehicle they switch to.
const referralBonusCents = (moto: 1500, tuktuk: 2500, car: 5000);

// ponytail: sample data from Figma. Replace with `api.get('/tasks')` once the API has that route.
const sampleInvite = (code: 'DARA50', switched: 1, earnedCents: 5000);

const sampleTasks = [
  DriverTask(
    kind: TaskKind.distance,
    titleKm: 'បើកបរ 300 គ.ម',
    titleEn: 'Drive 300 km',
    progress: 300,
    goal: 300,
    discountPct: 20,
  ),
  DriverTask(
    kind: TaskKind.trips,
    titleKm: 'បញ្ចប់ដំណើរ 20',
    titleEn: 'Complete 20 trips',
    progress: 14,
    goal: 20,
    discountPct: 10,
    daysLeft: 3,
  ),
  DriverTask(
    kind: TaskKind.charging,
    titleKm: 'សាកថ្ម 3 ដង',
    titleEn: 'Charge 3 times',
    progress: 2,
    goal: 3,
    creditCents: 200,
    daysLeft: 3,
  ),
  DriverTask(
    kind: TaskKind.charging,
    titleKm: 'សាកម៉ោងទំនេរ 2 ដង',
    titleEn: 'Charge off-peak 2 times',
    progress: 0,
    goal: 2,
    discountPct: 15,
    daysLeft: 3,
  ),
  DriverTask(
    kind: TaskKind.trips,
    titleKm: 'បញ្ចប់ដំណើរ 10',
    titleEn: 'Complete 10 trips',
    progress: 10,
    goal: 10,
    discountPct: 10,
    claimed: true,
  ),
  DriverTask(
    kind: TaskKind.charging,
    titleKm: 'សាកថ្ម 1 ដង',
    titleEn: 'Charge once',
    progress: 1,
    goal: 1,
    creditCents: 200,
    claimed: true,
  ),
];
