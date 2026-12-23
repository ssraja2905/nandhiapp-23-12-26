import 'models.dart';

/// Role-based module permissions for workshop staff — parity with Kotlin `PermissionsModels.kt`.
enum AppModule {
  customers('Customers & 360 CRM'),
  jobCards('Job Cards & Work Orders'),
  estimates('Estimates & Quotations'),
  invoices('Invoices & Billing'),
  payments('Payments & Collections'),
  inventory('Spares & Inventory'),
  purchases('Purchases & GRN'),
  expenses('Workshop Expenses'),
  reports('Reports & Analytics'),
  hr('HRMS & Staff Directory');

  final String displayName;
  const AppModule(this.displayName);
}

class RolePermissions {
  final bool canView;
  final bool canEdit;

  const RolePermissions({
    required this.canView,
    required this.canEdit,
  });
}

class WorkshopRolePermissionManager {
  const WorkshopRolePermissionManager._();

  static Map<AppModule, RolePermissions> getPermissions(EmployeeRole role) {
    switch (role) {
      case EmployeeRole.owner:
      case EmployeeRole.manager:
      case EmployeeRole.floorSupervisor:
        return {
          for (final m in AppModule.values)
            m: const RolePermissions(canView: true, canEdit: true),
        };
      case EmployeeRole.serviceAdvisor:
        return const {
          AppModule.customers: RolePermissions(canView: true, canEdit: true),
          AppModule.jobCards: RolePermissions(canView: true, canEdit: true),
          AppModule.estimates: RolePermissions(canView: true, canEdit: true),
          AppModule.invoices: RolePermissions(canView: true, canEdit: true),
          AppModule.payments: RolePermissions(canView: true, canEdit: true),
          AppModule.inventory: RolePermissions(canView: true, canEdit: false),
          AppModule.purchases: RolePermissions(canView: false, canEdit: false),
          AppModule.expenses: RolePermissions(canView: false, canEdit: false),
          AppModule.reports: RolePermissions(canView: false, canEdit: false),
          AppModule.hr: RolePermissions(canView: false, canEdit: false),
        };
      case EmployeeRole.technician:
      case EmployeeRole.masterTechnician:
      case EmployeeRole.acElectricalSpecialist:
      case EmployeeRole.alignmentTechnician:
        return const {
          AppModule.customers: RolePermissions(canView: false, canEdit: false),
          AppModule.jobCards: RolePermissions(canView: true, canEdit: true),
          AppModule.estimates: RolePermissions(canView: false, canEdit: false),
          AppModule.invoices: RolePermissions(canView: false, canEdit: false),
          AppModule.payments: RolePermissions(canView: false, canEdit: false),
          AppModule.inventory: RolePermissions(canView: true, canEdit: false),
          AppModule.purchases: RolePermissions(canView: false, canEdit: false),
          AppModule.expenses: RolePermissions(canView: false, canEdit: false),
          AppModule.reports: RolePermissions(canView: false, canEdit: false),
          AppModule.hr: RolePermissions(canView: false, canEdit: false),
        };
      case EmployeeRole.inventoryManager:
        return const {
          AppModule.customers: RolePermissions(canView: false, canEdit: false),
          AppModule.jobCards: RolePermissions(canView: true, canEdit: false),
          AppModule.estimates: RolePermissions(canView: false, canEdit: false),
          AppModule.invoices: RolePermissions(canView: false, canEdit: false),
          AppModule.payments: RolePermissions(canView: false, canEdit: false),
          AppModule.inventory: RolePermissions(canView: true, canEdit: true),
          AppModule.purchases: RolePermissions(canView: true, canEdit: true),
          AppModule.expenses: RolePermissions(canView: false, canEdit: false),
          AppModule.reports: RolePermissions(canView: true, canEdit: false),
          AppModule.hr: RolePermissions(canView: false, canEdit: false),
        };
      case EmployeeRole.accountant:
        return const {
          AppModule.customers: RolePermissions(canView: true, canEdit: false),
          AppModule.jobCards: RolePermissions(canView: true, canEdit: false),
          AppModule.estimates: RolePermissions(canView: true, canEdit: false),
          AppModule.invoices: RolePermissions(canView: true, canEdit: true),
          AppModule.payments: RolePermissions(canView: true, canEdit: true),
          AppModule.inventory: RolePermissions(canView: true, canEdit: false),
          AppModule.purchases: RolePermissions(canView: true, canEdit: true),
          AppModule.expenses: RolePermissions(canView: true, canEdit: true),
          AppModule.reports: RolePermissions(canView: true, canEdit: false),
          AppModule.hr: RolePermissions(canView: true, canEdit: false),
        };
      case EmployeeRole.helper:
      case EmployeeRole.detailerWasher:
        return const {
          AppModule.customers: RolePermissions(canView: false, canEdit: false),
          AppModule.jobCards: RolePermissions(canView: true, canEdit: false),
          AppModule.estimates: RolePermissions(canView: false, canEdit: false),
          AppModule.invoices: RolePermissions(canView: false, canEdit: false),
          AppModule.payments: RolePermissions(canView: false, canEdit: false),
          AppModule.inventory: RolePermissions(canView: false, canEdit: false),
          AppModule.purchases: RolePermissions(canView: false, canEdit: false),
          AppModule.expenses: RolePermissions(canView: false, canEdit: false),
          AppModule.reports: RolePermissions(canView: false, canEdit: false),
          AppModule.hr: RolePermissions(canView: false, canEdit: false),
        };
    }
  }

  static bool canViewModule(EmployeeRole role, AppModule module) =>
      getPermissions(role)[module]?.canView ?? false;

  static bool canEditModule(EmployeeRole role, AppModule module) =>
      getPermissions(role)[module]?.canEdit ?? false;

  static bool canViewSalary(EmployeeRole role) =>
      role == EmployeeRole.owner ||
      role == EmployeeRole.manager ||
      role == EmployeeRole.floorSupervisor;

  static bool canEditSalary(EmployeeRole role) =>
      role == EmployeeRole.owner || role == EmployeeRole.manager;

  static bool canViewFinancialReports(EmployeeRole role) =>
      role == EmployeeRole.owner || role == EmployeeRole.manager;

  static bool canIssueRefunds(EmployeeRole role) =>
      role == EmployeeRole.owner || role == EmployeeRole.manager;

  static bool canAdjustStock(EmployeeRole role) =>
      role == EmployeeRole.owner || role == EmployeeRole.manager;

  static bool canChangeRoles(EmployeeRole role) =>
      role == EmployeeRole.owner || role == EmployeeRole.manager;

  static bool canDeactivateOrReassignStaff(EmployeeRole role) =>
      role == EmployeeRole.owner || role == EmployeeRole.manager;

  static bool canApproveLeaves(EmployeeRole role) =>
      role == EmployeeRole.owner ||
      role == EmployeeRole.manager ||
      role == EmployeeRole.floorSupervisor;

  static bool isTechnicianRole(EmployeeRole role) =>
      role == EmployeeRole.technician ||
      role == EmployeeRole.masterTechnician ||
      role == EmployeeRole.acElectricalSpecialist ||
      role == EmployeeRole.alignmentTechnician;
}
