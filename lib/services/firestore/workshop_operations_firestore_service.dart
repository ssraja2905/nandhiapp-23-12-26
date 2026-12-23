import '../../models/models.dart';
import '../cloud_firestore_service.dart';
import 'firestore_error_handler.dart';
import 'firestore_schemas.dart';

/// Firestore service coordinating Workshop CRM, ERP, HRMS, Finance, and Staff Access sync
/// on the `nandhiapp-prod-db` database for Flutter Android & iOS.
class WorkshopOperationsFirestoreService {
  final CloudFirestoreService cloud;

  WorkshopOperationsFirestoreService({CloudFirestoreService? cloud})
      : cloud = cloud ?? CloudFirestoreService.instance;

  /// Queries a CRM/ERP/HRMS collection scoped by workshop/customer or admin full list,
  /// returning structured [FirestoreResult] so permission or network errors are surfaced rather than silently swallowed.
  Future<FirestoreResult<List<Map<String, dynamic>>>> listScopedRaw(
    String collection, {
    String? filterField,
    String? filterValue,
    int limit = 200,
  }) async {
    try {
      if (filterField != null && filterValue != null && filterValue.isNotEmpty) {
        final docs = await cloud.queryCollectionStrict(
          collection,
          filters: [FirestoreQueryFilter(field: filterField, value: filterValue)],
          limit: limit,
        );
        return FirestoreResult.success(docs);
      }
      final docs = await cloud.listCollection(collection, pageSize: limit);
      if (docs == null) {
        return FirestoreResult.failure(
          cloud.lastError ?? 'Failed to list $collection',
        );
      }
      return FirestoreResult.success(docs);
    } catch (e) {
      final errJson = handleFirestoreError(
        e,
        FirestoreOperationType.list,
        collection,
        cloudOverride: cloud,
      );
      return FirestoreResult.failure(e, errorJson: errJson);
    }
  }

  /// Queries `jobCards` for a workshop, automatically falling back to Technician-scoped queries
  /// (`technicianId == uid` and `technicianId == ''`) when Firestore rules deny unfiltered workshop listing
  /// (e.g. a Technician signed-in staff account).
  Future<FirestoreResult<List<Map<String, dynamic>>>> listJobCardsForWorkshopOrTech({
    required String workshopId,
    required String firebaseUid,
    bool forceTechnicianScope = false,
  }) async {
    if (workshopId.isEmpty) return FirestoreResult.success(const []);

    Future<List<Map<String, dynamic>>> fetchTechScoped() async {
      final byId = <String, Map<String, dynamic>>{};
      final results = await Future.wait([
        if (firebaseUid.isNotEmpty)
          cloud.queryCollectionStrict(
            FirestoreCollections.jobCards,
            filters: [
              FirestoreQueryFilter(field: 'workshopId', value: workshopId),
              FirestoreQueryFilter(field: 'technicianId', value: firebaseUid),
            ],
            limit: 200,
          ).catchError((_) => const <Map<String, dynamic>>[]),
        cloud.queryCollectionStrict(
          FirestoreCollections.jobCards,
          filters: [
            FirestoreQueryFilter(field: 'workshopId', value: workshopId),
            const FirestoreQueryFilter(field: 'technicianId', value: ''),
          ],
          limit: 200,
        ).catchError((_) => const <Map<String, dynamic>>[]),
      ]);
      for (final list in results) {
        for (final doc in list) {
          final id = (doc['id'] ?? doc['_documentId'] ?? '').toString();
          if (id.isNotEmpty) byId[id] = doc;
        }
      }
      return byId.values.toList();
    }

    if (forceTechnicianScope) {
      try {
        final docs = await fetchTechScoped();
        return FirestoreResult.success(docs);
      } catch (e) {
        final errJson = handleFirestoreError(
          e,
          FirestoreOperationType.list,
          FirestoreCollections.jobCards,
          cloudOverride: cloud,
        );
        return FirestoreResult.failure(e, errorJson: errJson);
      }
    }

    try {
      final docs = await cloud.queryCollectionStrict(
        FirestoreCollections.jobCards,
        filters: [FirestoreQueryFilter(field: 'workshopId', value: workshopId)],
        limit: 200,
      );
      return FirestoreResult.success(docs);
    } on FirestoreRestException catch (e) {
      if (e.statusCode == 403 || e.code.toUpperCase() == 'PERMISSION_DENIED') {
        try {
          final techDocs = await fetchTechScoped();
          return FirestoreResult.success(techDocs);
        } catch (fallbackErr) {
          final errJson = handleFirestoreError(
            fallbackErr,
            FirestoreOperationType.list,
            FirestoreCollections.jobCards,
            cloudOverride: cloud,
          );
          return FirestoreResult.failure(fallbackErr, errorJson: errJson);
        }
      }
      final errJson = handleFirestoreError(
        e,
        FirestoreOperationType.list,
        FirestoreCollections.jobCards,
        cloudOverride: cloud,
      );
      return FirestoreResult.failure(e, errorJson: errJson);
    } catch (e) {
      final errJson = handleFirestoreError(
        e,
        FirestoreOperationType.list,
        FirestoreCollections.jobCards,
        cloudOverride: cloud,
      );
      return FirestoreResult.failure(e, errorJson: errJson);
    }
  }

  /// Directly syncs `staff_access` lookup documents for an employee (permitted by `firestore.rules`
  /// for Owners & Managers), complementing the `provisionWorkshopStaffAccess` Cloud Function.
  Future<void> upsertStaffAccessDirect(
    WorkshopEmployee emp,
    List<String> keys, {
    String? updatedByUid,
  }) async {
    if (keys.isEmpty || !cloud.hasAuthToken) return;
    final cleanEmail = emp.email.trim().toLowerCase();
    final cleanPhone = emp.phone.trim();
    final activeFlag = emp.isActive && emp.loginEnabled;
    final roleUpper = emp.role.name.toUpperCase();
    for (final key in keys) {
      final payload = <String, dynamic>{
        'workshopId': emp.workshopId,
        'employeeId': emp.id,
        'name': emp.name.trim(),
        'email': cleanEmail,
        'phone': cleanPhone,
        'employeeRole': roleUpper,
        'isActive': activeFlag,
        'loginEnabled': emp.loginEnabled,
        if (updatedByUid != null && updatedByUid.isNotEmpty) 'updatedByUid': updatedByUid,
      };
      try {
        await cloud.createDocumentStrict(
          collectionPath: FirestoreCollections.staffAccess,
          docId: key,
          fields: payload,
          serverTimestampFields: const ['updatedAt'],
        );
      } catch (e) {
        handleFirestoreError(
          e,
          FirestoreOperationType.write,
          FirestoreCollections.staffAccessPath(key),
          cloudOverride: cloud,
        );
      }
    }
  }

  Future<void> deleteStaffAccessKeys(List<String> keys) async {
    if (keys.isEmpty || !cloud.hasAuthToken) return;
    for (final key in keys) {
      try {
        await cloud.deleteDocumentStrict(FirestoreCollections.staffAccess, key);
      } catch (e) {
        handleFirestoreError(
          e,
          FirestoreOperationType.delete,
          FirestoreCollections.staffAccessPath(key),
          cloudOverride: cloud,
        );
      }
    }
  }
}
