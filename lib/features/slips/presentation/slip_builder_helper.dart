import 'dart:typed_data';

import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/utils/indian_states.dart';
import 'package:business_manager/core/utils/money_formatter.dart';
import 'package:business_manager/features/accounting/domain/entities/accounting_entities.dart';
import 'package:business_manager/features/business_profile/domain/entities/business_profile_entity.dart';
import 'package:business_manager/features/business_profile/domain/repositories/business_profile_repository.dart';
import 'package:business_manager/features/parties/domain/entities/party_entities.dart';
import 'package:business_manager/features/slips/domain/entities/slip_entities.dart';

/// Builds [WorkerSlipData] payloads cleanly from operational domain models
/// while fetching the live [BusinessProfileEntity] from DI.
abstract final class SlipBuilderHelper {
  static Future<(BusinessProfileEntity?, Uint8List?)> _loadBusiness() async {
    if (!getIt.isRegistered<BusinessProfileRepository>()) return (null, null);
    final repo = getIt<BusinessProfileRepository>();
    try {
      final profile = await repo.getProfile();
      Uint8List? logo;
      try {
        logo = await repo.readLogoBytes();
      } catch (_) {
        logo = null;
      }
      return (profile, logo);
    } catch (_) {
      return (null, null);
    }
  }

  /// Address, city, state and PIN on one line.
  static String? _fullAddress(BusinessProfileEntity? p) {
    if (p == null) return null;
    final parts = <String>[
      for (final v in [
        p.address,
        p.city,
        IndianStates.byCode(p.stateCode)?.name,
        p.pinCode,
      ])
        if (v != null && v.trim().isNotEmpty) v.trim(),
    ];
    return parts.isEmpty ? null : parts.join(', ');
  }

  static String? _bankLine(BusinessProfileEntity? p) {
    if (p == null) return null;
    final parts = <String>[
      for (final v in [
        p.bankAccountName,
        p.bankAccountNo == null ? null : 'A/c ${p.bankAccountNo}',
        p.bankIfsc == null ? null : 'IFSC ${p.bankIfsc}',
        p.bankName,
      ])
        if (v != null && v.trim().isNotEmpty) v.trim(),
    ];
    return parts.isEmpty ? null : parts.join(' • ');
  }

  static String? _mapUrl(BusinessProfileEntity? p) =>
      (p == null || !p.hasLocation)
      ? null
      : 'https://maps.google.com/?q=${p.latitude},${p.longitude}';

  /// PNG files start with 0x89 'P'; everything else is treated as JPEG.
  static String _logoMime(Uint8List bytes) =>
      bytes.length > 1 && bytes[0] == 0x89 && bytes[1] == 0x50
      ? 'image/png'
      : 'image/jpeg';

  static Future<WorkerSlipData> buildStockIssueChallan({
    required String movementId,
    required String lotNumber,
    required String designName,
    required String colourName,
    required String processName,
    required String workerName,
    required int quantity,
    required int ratePaise,
    required int transactionAtUtcMillis,
    int outstandingPayablePaise = 0,
    int advanceCreditPaise = 0,
    String? notes,
  }) async {
    final (profile, logo) = await _loadBusiness();
    final refShort = movementId.length > 8
        ? movementId.substring(0, 8).toUpperCase()
        : movementId.toUpperCase();
    return WorkerSlipData(
      type: SlipDocumentType.stockIssueChallan,
      referenceId: 'CH-$refShort',
      businessNameEn: profile?.nameEn ?? 'Business Manager',
      businessNameGu: profile?.nameGu ?? 'બિઝનેસ મેનેજર',
      businessPhone: profile?.phone,
      businessAddress: _fullAddress(profile),
      businessGstin: profile?.gstin,
      businessUpiId: profile?.upiId,
      businessBankDetails: _bankLine(profile),
      businessMapUrl: _mapUrl(profile),
      businessLogo: logo,
      businessLogoMime: logo == null ? null : _logoMime(logo),
      footerNote: profile?.slipFooter,
      workerName: workerName,
      transactionAtUtcMillis: transactionAtUtcMillis,
      items: [
        SlipLineItem(
          title: '$lotNumber • $designName • $colourName',
          subtitle: processName,
          quantityText: '$quantity pcs',
          rateText: '${MoneyFormatter.formatPaise(ratePaise)}/pc',
          amountPaise: quantity * ratePaise,
        ),
      ],
      primaryAmountPaise: quantity * ratePaise,
      outstandingPayablePaise: outstandingPayablePaise,
      advanceCreditPaise: advanceCreditPaise,
      notes: notes,
    );
  }

  static Future<WorkerSlipData> buildReturnQcSlip({
    required String referenceId,
    required String lotNumber,
    required String designName,
    required String colourName,
    required String processName,
    required String workerName,
    required int goodQty,
    required int damagedQty,
    required int lostQty,
    required int shortageQty,
    required int labourEarnedPaise,
    required int transactionAtUtcMillis,
    int outstandingPayablePaise = 0,
    int advanceCreditPaise = 0,
    String? notes,
  }) async {
    final (profile, logo) = await _loadBusiness();
    final items = <SlipLineItem>[
      if (goodQty > 0)
        SlipLineItem(
          title: '$lotNumber • $designName • $colourName',
          subtitle: '$processName • Good Returned',
          quantityText: '$goodQty pcs',
          amountPaise: labourEarnedPaise > 0 ? labourEarnedPaise : null,
        ),
      if (damagedQty > 0)
        SlipLineItem(
          title: '$lotNumber • $designName • $colourName',
          subtitle: '$processName • Damaged',
          quantityText: '$damagedQty pcs',
        ),
      if (lostQty > 0)
        SlipLineItem(
          title: '$lotNumber • $designName • $colourName',
          subtitle: '$processName • Lost',
          quantityText: '$lostQty pcs',
        ),
      if (shortageQty > 0)
        SlipLineItem(
          title: '$lotNumber • $designName • $colourName',
          subtitle: '$processName • Shortage',
          quantityText: '$shortageQty pcs',
        ),
    ];

    return WorkerSlipData(
      type: SlipDocumentType.returnQcSlip,
      referenceId: referenceId,
      businessNameEn: profile?.nameEn ?? 'Business Manager',
      businessNameGu: profile?.nameGu ?? 'બિઝનેસ મેનેજર',
      businessPhone: profile?.phone,
      businessAddress: _fullAddress(profile),
      businessGstin: profile?.gstin,
      businessUpiId: profile?.upiId,
      businessBankDetails: _bankLine(profile),
      businessMapUrl: _mapUrl(profile),
      businessLogo: logo,
      businessLogoMime: logo == null ? null : _logoMime(logo),
      footerNote: profile?.slipFooter,
      workerName: workerName,
      transactionAtUtcMillis: transactionAtUtcMillis,
      items: items.isEmpty
          ? [
              SlipLineItem(
                title: '$lotNumber • $designName • $colourName',
                subtitle: '$processName • Pending QC',
              ),
            ]
          : items,
      primaryAmountPaise: labourEarnedPaise > 0 ? labourEarnedPaise : null,
      outstandingPayablePaise: outstandingPayablePaise,
      advanceCreditPaise: advanceCreditPaise,
      notes: notes,
    );
  }

  static Future<WorkerSlipData> buildPaymentReceipt({
    required String paymentId,
    required String workerName,
    String? workerPhone,
    required String paymentTypeLabel,
    required String paymentModeLabel,
    required int amountPaise,
    required int transactionAtUtcMillis,
    required int outstandingPayablePaise,
    required int advanceCreditPaise,
    String? referenceNo,
    String? notes,
  }) async {
    final (profile, logo) = await _loadBusiness();
    final refShort = (referenceNo != null && referenceNo.trim().isNotEmpty)
        ? referenceNo.trim()
        : 'PAY-${paymentId.length > 8 ? paymentId.substring(0, 8).toUpperCase() : paymentId.toUpperCase()}';
    return WorkerSlipData(
      type: SlipDocumentType.paymentReceipt,
      referenceId: refShort,
      businessNameEn: profile?.nameEn ?? 'Business Manager',
      businessNameGu: profile?.nameGu ?? 'બિઝનેસ મેનેજર',
      businessPhone: profile?.phone,
      businessAddress: _fullAddress(profile),
      businessGstin: profile?.gstin,
      businessUpiId: profile?.upiId,
      businessBankDetails: _bankLine(profile),
      businessMapUrl: _mapUrl(profile),
      businessLogo: logo,
      businessLogoMime: logo == null ? null : _logoMime(logo),
      footerNote: profile?.slipFooter,
      workerName: workerName,
      workerPhone: workerPhone,
      transactionAtUtcMillis: transactionAtUtcMillis,
      items: [
        SlipLineItem(
          title: paymentTypeLabel,
          subtitle: paymentModeLabel,
          amountPaise: amountPaise,
        ),
      ],
      primaryAmountPaise: amountPaise,
      outstandingPayablePaise: outstandingPayablePaise,
      advanceCreditPaise: advanceCreditPaise,
      notes: notes,
    );
  }

  static Future<WorkerSlipData> buildKhataStatement({
    required WorkerLedgerDetail detail,
    required List<WorkerLedgerLine> visibleLines,
    required int generatedAtUtcMillis,
  }) async {
    final (profile, logo) = await _loadBusiness();
    final summary = detail.summary;
    final items = visibleLines
        .take(25)
        .map(
          (line) => SlipLineItem(
            title: line.title,
            subtitle: line.subtitle ?? line.notes,
            amountPaise: line.amountPaise,
            timestampUtcMillis: line.transactionAt,
          ),
        )
        .toList();

    return WorkerSlipData(
      type: SlipDocumentType.workerKhataStatement,
      referenceId:
          'KH-${summary.workerId.length > 6 ? summary.workerId.substring(0, 6).toUpperCase() : summary.workerId.toUpperCase()}',
      businessNameEn: profile?.nameEn ?? 'Business Manager',
      businessNameGu: profile?.nameGu ?? 'બિઝનેસ મેનેજર',
      businessPhone: profile?.phone,
      businessAddress: _fullAddress(profile),
      businessGstin: profile?.gstin,
      businessUpiId: profile?.upiId,
      businessBankDetails: _bankLine(profile),
      businessMapUrl: _mapUrl(profile),
      businessLogo: logo,
      businessLogoMime: logo == null ? null : _logoMime(logo),
      footerNote: profile?.slipFooter,
      workerName: summary.workerName,
      workerPhone: summary.workerPhone,
      transactionAtUtcMillis: generatedAtUtcMillis,
      items: items,
      primaryAmountPaise: summary.earnedLabourPaise,
      outstandingPayablePaise: summary.outstandingPayablePaise,
      advanceCreditPaise: summary.advanceCreditBalancePaise,
    );
  }

  static Future<WorkerSlipData> buildPartyDispatchChallan({
    required DispatchChallanView view,
    required String discountLabel,
    required String otherChargesLabel,
    int outstandingReceivablePaise = 0,
    int advanceCreditPaise = 0,
  }) async {
    final (profile, logo) = await _loadBusiness();
    final c = view.challan;
    final items = [
      for (final item in view.items)
        SlipLineItem(
          title:
              '${item.lotNumber} • ${item.designName} • ${item.colourName}',
          quantityText: '${item.quantity} pcs',
          rateText: '${MoneyFormatter.formatPaise(item.ratePaise)}/pc',
          amountPaise: item.lineTotalPaise,
        ),
      if (c.discountPaise > 0)
        SlipLineItem(
          title: discountLabel,
          amountPaise: -c.discountPaise,
        ),
      if (c.otherChargesPaise > 0)
        SlipLineItem(
          title: otherChargesLabel,
          amountPaise: c.otherChargesPaise,
        ),
    ];

    return WorkerSlipData(
      type: SlipDocumentType.partyDispatchChallan,
      referenceId: c.challanNumber,
      businessNameEn: profile?.nameEn ?? 'Business Manager',
      businessNameGu: profile?.nameGu ?? 'બિઝનેસ મેનેજર',
      businessPhone: profile?.phone,
      businessAddress: _fullAddress(profile),
      businessGstin: profile?.gstin,
      businessUpiId: profile?.upiId,
      businessBankDetails: _bankLine(profile),
      businessMapUrl: _mapUrl(profile),
      businessLogo: logo,
      businessLogoMime: logo == null ? null : _logoMime(logo),
      footerNote: profile?.slipFooter,
      workerName: view.partyName,
      workerPhone: view.partyPhone,
      transactionAtUtcMillis: c.transactionAt,
      items: items,
      primaryAmountPaise: c.netAmountPaise,
      outstandingPayablePaise: outstandingReceivablePaise,
      advanceCreditPaise: advanceCreditPaise,
      notes: c.notes,
    );
  }

  static Future<WorkerSlipData> buildPartyPaymentReceipt({
    required PartyEntity party,
    required PartyPaymentEntity payment,
    required int outstandingReceivablePaise,
    required int advanceCreditPaise,
  }) async {
    final (profile, logo) = await _loadBusiness();
    final refShort = payment.id.length > 8
        ? payment.id.substring(0, 8).toUpperCase()
        : payment.id.toUpperCase();
    return WorkerSlipData(
      type: SlipDocumentType.partyPaymentReceipt,
      referenceId: payment.referenceNo ?? 'PR-$refShort',
      businessNameEn: profile?.nameEn ?? 'Business Manager',
      businessNameGu: profile?.nameGu ?? 'બિઝનેસ મેનેજર',
      businessPhone: profile?.phone,
      businessAddress: _fullAddress(profile),
      businessGstin: profile?.gstin,
      businessUpiId: profile?.upiId,
      businessBankDetails: _bankLine(profile),
      businessMapUrl: _mapUrl(profile),
      businessLogo: logo,
      businessLogoMime: logo == null ? null : _logoMime(logo),
      footerNote: profile?.slipFooter,
      workerName: party.name,
      workerPhone: party.phone,
      transactionAtUtcMillis: payment.transactionAt,
      items: [
        SlipLineItem(
          title:
              '${payment.paymentType.dbValue} (${payment.paymentMode.dbValue})',
          subtitle: payment.referenceNo,
          amountPaise: payment.amountPaise,
        ),
      ],
      primaryAmountPaise: payment.amountPaise,
      outstandingPayablePaise: outstandingReceivablePaise,
      advanceCreditPaise: advanceCreditPaise,
      notes: payment.notes,
    );
  }

  static Future<WorkerSlipData> buildPartyKhataStatement({
    required PartyLedgerDetail detail,
    String? periodLabelEn,
    String? periodLabelGu,
  }) async {
    final (profile, logo) = await _loadBusiness();
    final s = detail.summary;
    final items = detail.entries
        .where((e) => !e.isReversed)
        .take(20)
        .map(
          (e) => SlipLineItem(
            title: e.description,
            subtitle: e.notes,
            amountPaise: e.debitPaise > 0 ? e.debitPaise : -e.creditPaise,
            timestampUtcMillis: e.transactionAt,
          ),
        )
        .toList();

    final refPrefix = detail.party.id.length > 6
        ? detail.party.id.substring(0, 6).toUpperCase()
        : detail.party.id.toUpperCase();
    return WorkerSlipData(
      type: SlipDocumentType.partyKhataStatement,
      referenceId: 'PK-$refPrefix',
      businessNameEn: profile?.nameEn ?? 'Business Manager',
      businessNameGu: profile?.nameGu ?? 'બિઝનેસ મેનેજર',
      businessPhone: profile?.phone,
      businessAddress: _fullAddress(profile),
      businessGstin: profile?.gstin,
      businessUpiId: profile?.upiId,
      businessBankDetails: _bankLine(profile),
      businessMapUrl: _mapUrl(profile),
      businessLogo: logo,
      businessLogoMime: logo == null ? null : _logoMime(logo),
      footerNote: profile?.slipFooter,
      workerName: detail.party.name,
      workerPhone: detail.party.phone,
      transactionAtUtcMillis: DateTime.now().millisecondsSinceEpoch,
      items: items,
      primaryAmountPaise: s.totalDispatchedNetPaise,
      outstandingPayablePaise: s.outstandingReceivablePaise,
      advanceCreditPaise: s.advanceCreditPaise,
      periodLabelEn: periodLabelEn,
      periodLabelGu: periodLabelGu,
    );
  }
}
