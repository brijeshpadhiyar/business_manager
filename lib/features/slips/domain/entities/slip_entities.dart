import 'dart:typed_data';

/// Bilingual document types supported in StitchFlow slips.
enum SlipDocumentType {
  stockIssueChallan,
  returnQcSlip,
  paymentReceipt,
  workerKhataStatement,
  partyDispatchChallan,
  buyerReturnCreditNote,
  partyPaymentReceipt,
  partyKhataStatement;

  bool get isPartySlip =>
      this == partyDispatchChallan ||
      this == buyerReturnCreditNote ||
      this == partyPaymentReceipt ||
      this == partyKhataStatement;
}

/// Single tabular row inside a Karigar slip or Khata statement.
final class SlipLineItem {
  const SlipLineItem({
    required this.title,
    this.subtitle,
    this.quantityText,
    this.rateText,
    this.amountPaise,
    this.timestampUtcMillis,
  });

  final String title;
  final String? subtitle;
  final String? quantityText;
  final String? rateText;
  final int? amountPaise;
  final int? timestampUtcMillis;
}

/// Immutable, pure-Dart payload for generating WhatsApp text, Indigo Thread
/// HTML/PDF printouts, and branded PNG receipt images via `RepaintBoundary`.
final class WorkerSlipData {
  const WorkerSlipData({
    required this.type,
    required this.referenceId,
    required this.businessNameEn,
    required this.businessNameGu,
    this.businessPhone,
    this.businessAddress,
    this.businessGstin,
    this.businessUpiId,
    this.businessBankDetails,
    this.businessMapUrl,
    this.businessLogo,
    this.businessLogoMime,
    this.footerNote,
    required this.workerName,
    this.workerPhone,
    required this.transactionAtUtcMillis,
    required this.items,
    this.primaryAmountPaise,
    this.outstandingPayablePaise = 0,
    this.advanceCreditPaise = 0,
    this.periodLabelEn,
    this.periodLabelGu,
    this.notes,
  });

  final SlipDocumentType type;
  final String referenceId;
  final String businessNameEn;
  final String businessNameGu;
  final String? businessPhone;
  final String? businessAddress;
  final String? businessGstin;
  final String? businessUpiId;

  /// One line: account holder, account number, IFSC, bank.
  final String? businessBankDetails;

  /// Google Maps link for the saved workshop pin.
  final String? businessMapUrl;
  final Uint8List? businessLogo;
  final String? businessLogoMime;

  /// Owner's footer note printed at the bottom of every slip.
  final String? footerNote;
  final String workerName;
  final String? workerPhone;
  final int transactionAtUtcMillis;
  final List<SlipLineItem> items;
  final int? primaryAmountPaise;
  final int outstandingPayablePaise;
  final int advanceCreditPaise;
  final String? periodLabelEn;
  final String? periodLabelGu;
  final String? notes;

  String shopNameForLocale(String localeCode) =>
      localeCode == 'gu' ? businessNameGu : businessNameEn;

  String? periodForLocale(String localeCode) =>
      localeCode == 'gu' ? periodLabelGu : periodLabelEn;
}
