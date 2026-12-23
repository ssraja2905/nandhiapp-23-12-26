import 'package:flutter/material.dart';
import '../../../models/models.dart';
import '../../../models/permissions_models.dart';
import '../../../repository/nandhi_repository.dart';
import '../../../theme/nandhi_theme.dart';

class StaffRoleSwitcherBar extends StatelessWidget {
  final NandhiRepository repo;
  final String workshopId;

  const StaffRoleSwitcherBar({
    super.key,
    required this.repo,
    required this.workshopId,
  });

  static const List<EmployeeRole> _switchableRoles = [
    EmployeeRole.owner,
    EmployeeRole.manager,
    EmployeeRole.serviceAdvisor,
    EmployeeRole.technician,
    EmployeeRole.inventoryManager,
    EmployeeRole.accountant,
    EmployeeRole.helper,
  ];

  @override
  Widget build(BuildContext context) {
    final activeRole = repo.activeStaffRole;
    final staff = repo.workshopEmployees
        .where((e) => e.workshopId == workshopId && e.isActive)
        .toList();
    final isTech = WorkshopRolePermissionManager.isTechnicianRole(activeRole);
    final activeEmp = staff.where((e) => e.id == repo.activeEmployeeId).firstOrNull ??
        staff.where((e) => e.role == activeRole).firstOrNull;

    final bgColor = isTech
        ? const Color(0xFF1E293B)
        : Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.55);
    final titleColor = isTech ? Colors.white : Theme.of(context).colorScheme.onSurface;
    final subColor = isTech
        ? const Color(0xFF94A3B8)
        : Theme.of(context).colorScheme.onSurfaceVariant;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isTech
              ? NandhiColors.amberWarning.withOpacity(0.6)
              : Theme.of(context).dividerColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isTech ? Icons.build_circle : Icons.verified_user_outlined,
                size: 18,
                color: isTech ? NandhiColors.amberWarning : NandhiColors.primaryBlue,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isTech
                          ? 'Technician Workbench Active (${activeEmp?.name ?? activeRole.displayName})'
                          : 'Active Staff RBAC Mode: ${activeRole.displayName}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: titleColor,
                      ),
                    ),
                    Text(
                      isTech
                          ? 'Financials, Billing & Admin controls restricted • Switch to Owner/Manager for full access'
                          : activeEmp != null
                              ? 'Signed in as ${activeEmp.name} (${activeEmp.employeeId})'
                              : 'Switch roles to preview & enforce live RBAC access across CRM/ERP/HRMS',
                      style: TextStyle(fontSize: 11, color: subColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _switchableRoles.map((r) {
                final selected = activeRole == r ||
                    (isTech && r == EmployeeRole.technician) ||
                    (activeRole == EmployeeRole.floorSupervisor && r == EmployeeRole.manager) ||
                    (activeRole == EmployeeRole.detailerWasher && r == EmployeeRole.helper);
                final matchedEmp = staff.where((e) => e.role == r).firstOrNull;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(
                      matchedEmp != null && r == EmployeeRole.technician
                          ? '${r.displayName} (${matchedEmp.name.split(' ').first})'
                          : r.displayName,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                    selected: selected,
                    selectedColor: isTech
                        ? NandhiColors.amberWarning.withOpacity(0.25)
                        : NandhiColors.primaryBlueSoft,
                    onSelected: (_) {
                      repo.setActiveStaffRole(r, employeeId: matchedEmp?.id);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          if (isTech && staff.where((e) => WorkshopRolePermissionManager.isTechnicianRole(e.role)).length > 1) ...[
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Text('Tech Identity: ', style: TextStyle(fontSize: 11, color: subColor, fontWeight: FontWeight.w700)),
                  ...staff
                      .where((e) => WorkshopRolePermissionManager.isTechnicianRole(e.role))
                      .map((emp) {
                    final sel = emp.id == activeEmp?.id;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ActionChip(
                        backgroundColor: sel ? NandhiColors.amberWarning : const Color(0xFF334155),
                        label: Text(
                          emp.name,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: sel ? Colors.black : Colors.white,
                          ),
                        ),
                        onPressed: () => repo.setActiveStaffRole(emp.role, employeeId: emp.id),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
