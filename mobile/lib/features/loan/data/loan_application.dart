import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import 'bank.dart';
import 'ev.dart';

class LoanDetails {
  const LoanDetails({
    required this.fullName,
    required this.birthDate,
    required this.idNumber,
    required this.married,
    required this.province,
    required this.district,
    required this.commune,
    required this.yearsDriving,
    required this.incomeCents,
    required this.otherLoansCents,
  });

  final String fullName, idNumber, province, district, commune;
  final DateTime birthDate;
  final bool married;
  final int yearsDriving;

  /// Per month.
  final int incomeCents, otherLoansCents;

  /// What the driver keeps each month after their other loans and this one. Below zero: cannot afford it.
  int leftAfter(Quote quote) => incomeCents - otherLoansCents - quote.monthlyCents;
}

/// What the steps before the details form have collected.
typedef LoanDraft = ({Ev ev, List<Bank> banks, Map<BankDoc, List<PlatformFile>> papers});

/// [needs] is the paper a bank asked for, when its status is docsRequested.
typedef BankAnswer = ({LenderStatus status, BankDoc? needs});

typedef BranchVisit = ({Bank bank, String branch, DateTime at});

class LoanApplication {
  const LoanApplication({
    required this.ev,
    required this.details,
    required this.banks,
    required this.papers,
    this.sentAt,
    this.visit,
  });

  final Ev ev;
  final LoanDetails details;
  final Map<Bank, BankAnswer> banks;
  final Map<BankDoc, List<PlatformFile>> papers;
  final DateTime? sentAt;

  /// Set once the driver accepts an offer and books a visit.
  final BranchVisit? visit;

  /// Every paper the picked banks ask for.
  Set<BankDoc> get docs => {for (final b in banks.keys) ...b.docs};
  int get papersMissing => docs.where((d) => papers[d]?.isEmpty ?? true).length;

  LoanApplication copyWith({
    Map<Bank, BankAnswer>? banks,
    Map<BankDoc, List<PlatformFile>>? papers,
    DateTime? sentAt,
    BranchVisit? visit,
  }) => LoanApplication(
    ev: ev,
    details: details,
    banks: banks ?? this.banks,
    papers: papers ?? this.papers,
    sentAt: sentAt ?? this.sentAt,
    visit: visit ?? this.visit,
  );

  LoanApplication withAnswer(Bank bank, BankAnswer answer) =>
      copyWith(banks: {...banks, bank: answer});

  /// Adds files. A bank that was asking for this paper goes back to waiting.
  LoanApplication withPapers(BankDoc doc, List<PlatformFile> files) => copyWith(
    papers: {
      ...papers,
      doc: [...?papers[doc], ...files],
    },
    banks: {
      for (final MapEntry(:key, :value) in banks.entries)
        key: value.needs == doc && files.isNotEmpty
            ? (status: LenderStatus.pending, needs: null)
            : value,
    },
  );
}

/// The sent application, or null before the driver applies.
/// In memory only; load and send it through `api` once the API has the route.
final currentApplication = ValueNotifier<LoanApplication?>(null);
