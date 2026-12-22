/// Where one bank is with an application. Same states as `application_lenders` in the database.
enum LenderStatus { pending, docsRequested, offered, declined }

enum BankDoc { idCard, familyBook, income, bills, address }

/// What the driver pays for one EV at one bank. Worked out by the server; the app only shows it.
typedef Quote = ({int upfrontCents, int monthlyCents});

class Bank {
  const Bank({
    required this.name,
    required this.interest,
    required this.depositPct,
    required this.months,
    required this.docs,
    required this.quotes,
    required this.branches,
    this.feeCents,
  });

  final String name;

  /// Per year, as text because a bank may give a range.
  final String interest;
  final int depositPct, months;

  /// Null when the bank does not publish it.
  final int? feeCents;
  final List<BankDoc> docs;

  /// By EV name, at the bank's lowest rate and longest term.
  final Map<String, Quote> quotes;
  final List<String> branches;
}

// SAMPLE data until the API has banks.
// ACLEDA: rate, 85% limit for new EVs, 60 months, ID, family book and address are from its car loan page.
// Three months of income records and utility bills are from its financial lease page. Both public
// (acledabank.com.kh, read Dec 2026). Not agreed for the pilot. Its fee is not published.
const sampleBanks = [
  Bank(
    name: 'ACLEDA Bank',
    interest: '11% – 18%',
    depositPct: 15,
    months: 60,
    docs: BankDoc.values,
    branches: ['Toul Kork', 'Sen Sok'],
    quotes: {
      'Volta City 5': (upfrontCents: 328500, monthlyCents: 40474),
      'Sora e-Sedan': (upfrontCents: 373500, monthlyCents: 46018),
      'Volta Ride 7': (upfrontCents: 383250, monthlyCents: 47219),
    },
  ),
];
