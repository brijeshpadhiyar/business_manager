import 'package:business_manager/features/licensing/domain/entities/entitlement_entities.dart';
import 'package:business_manager/features/licensing/domain/repositories/entitlement_repository.dart';
import 'package:business_manager/features/licensing/domain/services/entitlement_policy.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

enum EntitlementLoadStatus { loading, ready, error }

final class EntitlementState {
  const EntitlementState({
    this.status = EntitlementLoadStatus.loading,
    this.snapshot,
    this.lastExtensionResult,
    this.errorCode,
  });

  final EntitlementLoadStatus status;
  final EntitlementSnapshot? snapshot;
  final TrialExtensionResult? lastExtensionResult;
  final String? errorCode;

  bool get isReady => status == EntitlementLoadStatus.ready && snapshot != null;
  bool get shouldShowTrialWelcome =>
      snapshot != null &&
      snapshot!.isTrial &&
      !snapshot!.hasSeenTrialWelcome;

  bool get isReadOnly => snapshot?.isReadOnly ?? false;
  bool get canMutate =>
      snapshot?.hasFeature(AppFeature.createOrEditData) ?? true;
  bool get canUseCloudSync => snapshot?.canUseCloudSync ?? false;

  EntitlementState copyWith({
    EntitlementLoadStatus? status,
    EntitlementSnapshot? snapshot,
    TrialExtensionResult? lastExtensionResult,
    bool clearExtensionResult = false,
    String? errorCode,
    bool clearError = false,
  }) {
    return EntitlementState(
      status: status ?? this.status,
      snapshot: snapshot ?? this.snapshot,
      lastExtensionResult: clearExtensionResult
          ? null
          : (lastExtensionResult ?? this.lastExtensionResult),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
    );
  }
}

/// Root centralized entitlement & access-control Cubit.
///
/// Exposed globally via `MultiBlocProvider` and `ChangeNotifier` bridge for
/// `GoRouter` redirects (`listenable`).
@lazySingleton
final class EntitlementCubit extends Cubit<EntitlementState> {
  EntitlementCubit(this._repository) : super(const EntitlementState());

  final EntitlementRepository _repository;
  final EntitlementRouterListenable routerListenable =
      EntitlementRouterListenable();

  Future<void> initialize() async {
    try {
      final snap = await _repository.initializeOrLoadEntitlement();
      emit(
        state.copyWith(
          status: EntitlementLoadStatus.ready,
          snapshot: snap,
          clearError: true,
        ),
      );
      routerListenable.notify();
    } catch (_) {
      emit(
        state.copyWith(
          status: EntitlementLoadStatus.error,
          errorCode: 'ENTITLEMENT_INIT_FAILED',
        ),
      );
    }
  }

  Future<void> refresh() async {
    try {
      final snap = await _repository.refreshEntitlement();
      emit(
        state.copyWith(
          status: EntitlementLoadStatus.ready,
          snapshot: snap,
          clearError: true,
        ),
      );
      routerListenable.notify();
    } catch (_) {
      // Keep last known snapshot on transient read issues.
    }
  }

  Future<void> completeTrialWelcome() async {
    final snap = await _repository.markTrialWelcomeSeen();
    emit(state.copyWith(status: EntitlementLoadStatus.ready, snapshot: snap));
    routerListenable.notify();
  }

  Future<void> acknowledgeReminder(int bucket) async {
    final snap = await _repository.acknowledgeReminderBucket(bucket);
    emit(state.copyWith(status: EntitlementLoadStatus.ready, snapshot: snap));
  }

  bool get isSecretKeyConfigured => _repository.isSecretKeyConfigured;

  bool verifySecretKey(String key) => _repository.verifySecretKey(key);

  Future<TrialExtensionResult> extendTrial({
    required String secretKey,
    required int days,
  }) async {
    final result = await _repository.extendTrialWithSecretKey(
      secretKey: secretKey,
      days: days,
    );
    emit(
      state.copyWith(
        status: EntitlementLoadStatus.ready,
        snapshot: result.snapshot,
        lastExtensionResult: result,
        clearError: true,
      ),
    );
    routerListenable.notify();
    return result;
  }

  Future<void> applyVerifiedSubscription({
    required SubscriptionPlan plan,
    required BillingCycle billingCycle,
    required int startedAtUtc,
    required int expiresAtUtc,
    int? verifiedAtUtc,
  }) async {
    final snap = await _repository.activateVerifiedSubscription(
      plan: plan,
      billingCycle: billingCycle,
      startedAtUtc: startedAtUtc,
      expiresAtUtc: expiresAtUtc,
      verifiedAtUtc: verifiedAtUtc,
    );
    emit(state.copyWith(status: EntitlementLoadStatus.ready, snapshot: snap));
    routerListenable.notify();
  }

  Future<void> setCloudSyncConsent(bool consented) async {
    final snap = await _repository.setCloudSyncConsent(consented);
    emit(state.copyWith(status: EntitlementLoadStatus.ready, snapshot: snap));
    routerListenable.notify();
  }

  bool hasFeature(AppFeature feature) {
    final snap = state.snapshot;
    if (snap == null) return feature == AppFeature.viewAndExportData;
    return snap.hasFeature(feature);
  }

  bool canAddWorker(int currentActiveCount) {
    final snap = state.snapshot;
    if (snap == null) return false;
    return const EntitlementPolicy().canAddWorker(snap, currentActiveCount);
  }

  bool canAddLot(int currentActiveCount) {
    final snap = state.snapshot;
    if (snap == null) return false;
    return const EntitlementPolicy().canAddLot(snap, currentActiveCount);
  }

  int? activeReminderBucket() {
    final snap = state.snapshot;
    if (snap == null) return null;
    final bucket = const EntitlementPolicy().reminderBucketFor(snap);
    if (bucket == null) return null;
    if (snap.lastReminderDayBucket == bucket) return null;
    return bucket;
  }

  @override
  Future<void> close() {
    routerListenable.dispose();
    return super.close();
  }
}

final class EntitlementRouterListenable extends ChangeNotifier {
  void notify() => notifyListeners();
}
