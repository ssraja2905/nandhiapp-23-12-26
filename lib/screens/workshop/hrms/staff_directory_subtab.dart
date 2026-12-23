import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../models/models.dart';
import '../../../models/permissions_models.dart';
import '../../../repository/nandhi_repository.dart';
import '../../../theme/nandhi_theme.dart';
import '../../../widgets/brand_widgets.dart';
import 'reassign_job_cards_dialog.dart';
import '../../../widgets/nandhi_dropin_motion.dart';
import '../../../widgets/nandhi_motion_widgets.dart';

class StaffDirectorySubTab extends StatefulWidget {
  final NandhiRepository repo;
  final String workshopId;
  final List<WorkshopEmployee> staff;
  final VoidCallback onAddStaffClick;

  const StaffDirectorySubTab({
    super.key,
    required this.repo,
    required this.workshopId,
    required this.staff,
    required this.onAddStaffClick,
  });

  @override
  State<StaffDirectorySubTab> createState() => _StaffDirectorySubTabState();
}

class _StaffDirectorySubTabState extends State<StaffDirectorySubTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  EmployeeRole? _selectedRoleFilter;
  bool _showInactiveOnly = false;
  String? _actionBannerMessage;

  static const List<EmployeeRole> _filterRoles = [
    EmployeeRole.owner,
    EmployeeRole.manager,
    EmployeeRole.serviceAdvisor,
    EmployeeRole.technician,
    EmployeeRole.inventoryManager,
    EmployeeRole.accountant,
    EmployeeRole.helper,
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _roleCategoryName(EmployeeRole role) {
    switch (role) {
      case EmployeeRole.owner:
        return 'Owner';
      case EmployeeRole.manager:
      case EmployeeRole.floorSupervisor:
        return 'Manager';
      case EmployeeRole.serviceAdvisor:
        return 'Service Advisor';
      case EmployeeRole.technician:
      case EmployeeRole.masterTechnician:
      case EmployeeRole.acElectricalSpecialist:
      case EmployeeRole.alignmentTechnician:
        return 'Technician';
      case EmployeeRole.inventoryManager:
        return 'Inventory Manager';
      case EmployeeRole.accountant:
        return 'Accountant';
      case EmployeeRole.helper:
      case EmployeeRole.detailerWasher:
        return 'Helper';
    }
  }

  bool _matchesRoleFilter(EmployeeRole empRole, EmployeeRole filterRole) {
    return _roleCategoryName(empRole) == _roleCategoryName(filterRole);
  }

  List<JobCard> _openJobsFor(WorkshopEmployee emp) {
    return widget.repo.jobCards.where((jc) {
      if (jc.workshopId != widget.workshopId) return false;
      if (!jc.stage.isActiveFloorStage) return false;
      final empName = emp.name.trim().toLowerCase();
      return jc.assignedTechnician.trim().toLowerCase() == empName ||
          jc.serviceAdvisorName.trim().toLowerCase() == empName;
    }).toList();
  }

  Future<void> _handleDeactivate(WorkshopEmployee emp) async {
    final openJobs = _openJobsFor(emp);
    final activeStaff = widget.staff.where((e) => e.isActive).toList();
    if (openJobs.isNotEmpty) {
      await showDialog(
        context: context,
        builder: (ctx) => ReassignJobCardsDialog(
          employee: emp,
          openJobs: openJobs,
          activeStaff: activeStaff,
          onConfirmReassignmentAndDeactivate: (targetId) {
            widget.repo.deactivateEmployee(
              emp.id,
              reassignToEmployeeId: targetId,
              who: widget.repo.activeStaffRole.displayName,
            );
            if (!mounted) return;
            setState(() {
              _actionBannerMessage =
                  '${emp.name} deactivated & ${openJobs.length} open job card(s) reassigned.';
            });
          },
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Deactivate Staff Member?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text(
          '${emp.name} (${emp.employeeId}) will be marked inactive and paused from duty rosters & cloud login.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          SizedBox(

            width: 190,

            child: NandhiHoldToConfirmButton(

              label: 'Deactivate',

              onConfirmed: () => Navigator.pop(ctx, true),

            ),

          )],
      ),
    );
    if (confirm == true) {
      widget.repo.deactivateEmployee(
        emp.id,
        who: widget.repo.activeStaffRole.displayName,
      );
      if (mounted) {
        setState(() {
          _actionBannerMessage = '${emp.name} has been deactivated.';
        });
      }
    }
  }

  Future<void> _handleDelete(WorkshopEmployee emp) async {
    final openJobs = _openJobsFor(emp);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Staff Record?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text(
          openJobs.isNotEmpty
              ? '${emp.name} has ${openJobs.length} open job card(s). Force-deleting will unassign those jobs and permanently remove the staff record.'
              : 'Permanently remove ${emp.name} (${emp.employeeId}) from the HRMS directory? This cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          SizedBox(

            width: 190,

            child: NandhiHoldToConfirmButton(

              label: 'Delete',

              onConfirmed: () => Navigator.pop(ctx, true),

            ),

          )],
      ),
    );
    if (confirm == true) {
      final res = widget.repo.deleteEmployeeWithResult(
        emp.id,
        who: widget.repo.activeStaffRole.displayName,
        forceDelete: true,
      );
      if (mounted) {
        setState(() {
          _actionBannerMessage = res.message;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res.message)),
        );
      }
    }
  }

  Future<void> _showViewStaffDialog(WorkshopEmployee emp) async {
    final role = widget.repo.activeStaffRole;
    final canViewSalary = WorkshopRolePermissionManager.canViewSalary(role);
    final canManage = WorkshopRolePermissionManager.canDeactivateOrReassignStaff(role);
    final openJobs = _openJobsFor(emp);
    final recentAttendance = widget.repo.dailyAttendance
        .where((a) => a.workshopId == widget.workshopId && a.employeeId == emp.id)
        .take(5)
        .toList();

    await showDialog(
      context: context,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        return AlertDialog(
          title: Row(
            children: [
              CircleAvatar(
                backgroundColor: NandhiColors.primaryBlueSoft,
                child: Text(
                  emp.name.isNotEmpty ? emp.name[0].toUpperCase() : 'S',
                  style: const TextStyle(fontWeight: FontWeight.w800, color: NandhiColors.primaryBlue),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(emp.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    Text(
                      '${emp.employeeId} • ${emp.role.displayName}',
                      style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: !emp.loginEnabled
                          ? NandhiColors.errorRedBg
                          : (emp.authUid != null ? NandhiColors.successGreenBg : NandhiColors.primaryBlueSoft),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          !emp.loginEnabled
                              ? Icons.lock_outline
                              : (emp.authUid != null ? Icons.cloud_done : Icons.cloud_queue),
                          size: 16,
                          color: !emp.loginEnabled
                              ? NandhiColors.errorRed
                              : (emp.authUid != null ? NandhiColors.successGreenDark : NandhiColors.primaryBlue),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            !emp.loginEnabled
                                ? 'Cloud Login Disabled — Staff cannot sign in to Floor Workbench'
                                : (emp.authUid != null
                                    ? 'Cloud Account Linked (UID: ${emp.authUid})'
                                    : 'Cloud Ready — First sign-in with ${emp.email.isEmpty ? emp.phone : emp.email} will auto-link'),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: !emp.loginEnabled
                                  ? NandhiColors.errorRed
                                  : (emp.authUid != null ? NandhiColors.successGreenDark : NandhiColors.primaryBlueDark),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  _DetailLine('Status', '${emp.isActive ? "ACTIVE" : "INACTIVE"} • ${emp.status.displayName}'),
                  _DetailLine('Phone', emp.phone),
                  _DetailLine('Email', emp.email.isEmpty ? 'Not set' : emp.email),
                  _DetailLine('Branch / Shift', '${emp.branchId} • ${emp.shift}'),
                  _DetailLine('Joined Date', emp.joinedDate),
                  _DetailLine(
                    'Salary & Incentive',
                    canViewSalary
                        ? '₹${NumberFormat('#,##,###').format(emp.monthlySalary)}/mo • ${emp.commissionPercent}% commission'
                        : '₹•••••• (Owner/Manager Only)',
                  ),
                  _DetailLine(
                    'Performance',
                    '${emp.jobsCompletedThisMonth} jobs • ${emp.efficiencyScore}% eff • ${emp.customerRating.toStringAsFixed(1)}★',
                  ),
                  if (emp.skills.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const Text('Skills & Certifications', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: emp.skills
                          .map((sk) => Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text(sk, style: const TextStyle(fontSize: 11)),
                              ))
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Text(
                    'Assigned Active Job Cards (${openJobs.length})',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  if (openJobs.isEmpty)
                    Text('No active floor jobs assigned right now.', style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant))
                  else
                    ...openJobs.take(4).map(
                          (jc) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '• ${jc.jobCardNumber} (${jc.vehicleRegNumber}) — ${jc.stage.displayName}',
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                  const SizedBox(height: 10),
                  Text(
                    'Recent Attendance (${recentAttendance.length})',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  if (recentAttendance.isEmpty)
                    Text('No recent punch records.', style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant))
                  else
                    ...recentAttendance.map(
                          (a) => Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Text(
                              '• ${a.date}: ${a.status.displayName} (In: ${a.checkInTime}${a.checkOutTime != null ? ', Out: ${a.checkOutTime}' : ''})',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                        ),
                ],
              ),
            ),
          ),
          actions: [
            if (canManage) ...[
              TextButton(
                style: TextButton.styleFrom(foregroundColor: NandhiColors.errorRed),
                onPressed: () {
                  Navigator.pop(ctx);
                  _handleDelete(emp);
                },
                child: const Text('Delete'),
              ),
              MotionOutlinedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _showEditStaffDialog(emp);
                },
                child: const Text('Edit'),
              ),
            ],
            MotionElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showEditStaffDialog(WorkshopEmployee emp) async {
    final callerRole = widget.repo.activeStaffRole;
    final canChangeRoles = WorkshopRolePermissionManager.canChangeRoles(callerRole);
    final canEditSalary = WorkshopRolePermissionManager.canEditSalary(callerRole);

    final nameCtrl = TextEditingController(text: emp.name);
    final empIdCtrl = TextEditingController(text: emp.employeeId);
    final phoneCtrl = TextEditingController(text: emp.phone);
    final emailCtrl = TextEditingController(text: emp.email);
    final salaryCtrl = TextEditingController(text: emp.monthlySalary.toString());
    final commCtrl = TextEditingController(text: emp.commissionPercent.toString());
    final shiftCtrl = TextEditingController(text: emp.shift);
    final branchCtrl = TextEditingController(text: emp.branchId);
    final skillsCtrl = TextEditingController(text: emp.skills.join(', '));

    EmployeeRole selectedRole = emp.role;
    EmployeeWorkStatus selectedStatus = emp.status;
    bool loginEnabled = emp.loginEnabled;
    bool isActive = emp.isActive;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Edit Staff • ${emp.employeeId}', style: const TextStyle(fontWeight: FontWeight.w800)),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name *')),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: empIdCtrl, decoration: const InputDecoration(labelText: 'Employee ID'))),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(labelText: 'Phone *'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Cloud Login Email'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Active Status', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                          value: isActive,
                          onChanged: (v) => setDialogState(() => isActive = v),
                        ),
                      ),
                      Expanded(
                        child: SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Cloud Login', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                          value: loginEnabled,
                          onChanged: (v) => setDialogState(() => loginEnabled = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    canChangeRoles ? 'Role Assignment' : 'Role Assignment (Owner/Manager Only)',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: _filterRoles.map((r) {
                      final sel = _matchesRoleFilter(selectedRole, r);
                      return ChoiceChip(
                        label: Text(r.displayName, style: const TextStyle(fontSize: 11)),
                        selected: sel,
                        onSelected: canChangeRoles ? (_) => setDialogState(() => selectedRole = r) : null,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  const Text('Duty Status', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: EmployeeWorkStatus.values.map((st) {
                      return ChoiceChip(
                        label: Text(st.displayName, style: const TextStyle(fontSize: 11)),
                        selected: selectedStatus == st,
                        onSelected: (_) => setDialogState(() => selectedStatus = st),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  if (canEditSalary) ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: salaryCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Monthly Salary ₹'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: commCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Commission %'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Salary & Commission editing is restricted to Owner / Manager.',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    children: [
                      Expanded(child: TextField(controller: branchCtrl, decoration: const InputDecoration(labelText: 'Branch'))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: shiftCtrl, decoration: const InputDecoration(labelText: 'Shift'))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: skillsCtrl,
                    decoration: const InputDecoration(labelText: 'Skills (comma separated)'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            MotionElevatedButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty || phoneCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Name and Phone are required')),
                  );
                  return;
                }
                final parsedSkills = skillsCtrl.text
                    .split(',')
                    .map((s) => s.trim())
                    .where((s) => s.isNotEmpty)
                    .toList();
                final updated = emp.copyWith(
                  name: nameCtrl.text.trim(),
                  employeeId: empIdCtrl.text.trim().isEmpty ? emp.employeeId : empIdCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
                  email: emailCtrl.text.trim().toLowerCase(),
                  role: canChangeRoles ? selectedRole : emp.role,
                  status: isActive ? selectedStatus : EmployeeWorkStatus.offDuty,
                  isActive: isActive,
                  loginEnabled: loginEnabled,
                  monthlySalary: canEditSalary ? (int.tryParse(salaryCtrl.text.trim()) ?? emp.monthlySalary) : emp.monthlySalary,
                  commissionPercent:
                      canEditSalary ? (double.tryParse(commCtrl.text.trim()) ?? emp.commissionPercent) : emp.commissionPercent,
                  branchId: branchCtrl.text.trim().isEmpty ? emp.branchId : branchCtrl.text.trim(),
                  shift: shiftCtrl.text.trim().isEmpty ? emp.shift : shiftCtrl.text.trim(),
                  skills: parsedSkills.isEmpty ? emp.skills : parsedSkills,
                );
                widget.repo.updateEmployee(
                  updated,
                  who: callerRole.displayName,
                  callerRole: callerRole,
                );
                Navigator.pop(ctx);
                if (mounted) {
                  setState(() {
                    _actionBannerMessage = 'Updated ${updated.name} (${updated.role.displayName}).';
                  });
                }
              },
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
    empIdCtrl.dispose();
    phoneCtrl.dispose();
    emailCtrl.dispose();
    salaryCtrl.dispose();
    commCtrl.dispose();
    shiftCtrl.dispose();
    branchCtrl.dispose();
    skillsCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final activeRole = widget.repo.activeStaffRole;
    final canViewSalary = WorkshopRolePermissionManager.canViewSalary(activeRole);
    final canManageStaff = WorkshopRolePermissionManager.canDeactivateOrReassignStaff(activeRole);

    final filtered = widget.staff.where((emp) {
      if (_showInactiveOnly) {
        if (emp.isActive) return false;
      } else {
        if (!emp.isActive) return false;
      }
      if (_selectedRoleFilter != null && !_matchesRoleFilter(emp.role, _selectedRoleFilter!)) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        final matches = emp.name.toLowerCase().contains(q) ||
            emp.employeeId.toLowerCase().contains(q) ||
            emp.phone.toLowerCase().contains(q) ||
            emp.email.toLowerCase().contains(q) ||
            emp.skills.any((s) => s.toLowerCase().contains(q));
        if (!matches) return false;
      }
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_actionBannerMessage != null) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: NandhiColors.successGreenBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: NandhiColors.emeraldGreen.withOpacity(0.5)),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle, size: 17, color: NandhiColors.successGreenDark),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _actionBannerMessage!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: NandhiColors.successGreenDark,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Dismiss',
                  icon: const Icon(Icons.close, size: 18, color: NandhiColors.successGreenDark),
                  onPressed: () => setState(() => _actionBannerMessage = null),
                ),
              ],
            ),
          ),
        ],
        Row(
          children: [
            Expanded(
              child: NandhiExpandingSearchPill(
 controller: _searchCtrl,
 onChanged: (v) => setState(() => _searchQuery = v),
 hintText: 'Search staff, EMP ID, mobile, email, skills...',
 ),
            ),
            if (canManageStaff) ...[
              const SizedBox(width: 8),
              SizedBox(
                height: 48,
                child: MotionElevatedButton.icon(
                  onPressed: widget.onAddStaffClick,
                  icon: const Icon(Icons.person_add, size: 17),
                  label: const Text('Add Staff'),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: FilterChip(
                  label: const Text('All Roles'),
                  selected: _selectedRoleFilter == null && !_showInactiveOnly,
                  onSelected: (_) => setState(() {
                    _selectedRoleFilter = null;
                    _showInactiveOnly = false;
                  }),
                ),
              ),
              ..._filterRoles.map((r) {
                final sel = _selectedRoleFilter == r && !_showInactiveOnly;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(r.displayName),
                    selected: sel,
                    onSelected: (_) => setState(() {
                      _showInactiveOnly = false;
                      _selectedRoleFilter = sel ? null : r;
                    }),
                  ),
                );
              }),
              FilterChip(
                label: Text('Inactive Only (${widget.staff.where((e) => !e.isActive).length})'),
                selected: _showInactiveOnly,
                onSelected: (v) => setState(() => _showInactiveOnly = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (filtered.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  _showInactiveOnly
                      ? 'No inactive staff records found.'
                      : 'No staff members match the current filter.',
                  style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          )
        else
          ...filtered.map((emp) {
            final openJobsCount = _openJobsFor(emp).length;
            final cloudBadgeText = !emp.loginEnabled
                ? 'LOGIN OFF'
                : (emp.authUid != null ? 'CLOUD LINKED' : 'CLOUD READY');
            final cloudBadgeColor = !emp.loginEnabled
                ? NandhiColors.errorRed
                : (emp.authUid != null ? NandhiColors.emeraldGreen : NandhiColors.primaryBlue);

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: NandhiColors.primaryBlueSoft,
                          child: Text(
                            emp.name.isNotEmpty ? emp.name[0].toUpperCase() : 'S',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: NandhiColors.primaryBlue,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    emp.name,
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                                  ),
                                  StatusBadge(text: emp.employeeId, color: NandhiColors.secondaryNavyLight),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${emp.role.displayName} • ${emp.branchId} • ${emp.shift}',
                                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${emp.phone}${emp.email.isNotEmpty ? ' • ${emp.email}' : ''}',
                                style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            StatusBadge(
                              text: emp.isActive ? 'ACTIVE' : 'INACTIVE',
                              color: emp.isActive ? NandhiColors.emeraldGreen : NandhiColors.errorRed,
                            ),
                            const SizedBox(height: 4),
                            StatusBadge(text: cloudBadgeText, color: cloudBadgeColor),
                          ],
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _MetricTile(
                            label: 'Monthly Salary',
                            value: canViewSalary
                                ? '₹${NumberFormat('#,##,###').format(emp.monthlySalary)}'
                                : '₹•••••• (Owner Only)',
                            cs: cs,
                          ),
                        ),
                        Expanded(
                          child: _MetricTile(
                            label: 'Rating',
                            value: '${emp.customerRating.toStringAsFixed(1)} ★',
                            cs: cs,
                          ),
                        ),
                        Expanded(
                          child: _MetricTile(
                            label: 'Efficiency',
                            value: '${emp.efficiencyScore}%',
                            cs: cs,
                          ),
                        ),
                        Expanded(
                          child: _MetricTile(
                            label: 'Active Orders',
                            value: '$openJobsCount',
                            cs: cs,
                          ),
                        ),
                      ],
                    ),
                    if (emp.skills.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: emp.skills
                            .map((s) => Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: cs.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(s, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                                ))
                            .toList(),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        SizedBox(
                          height: 48,
                          child: MotionOutlinedButton.icon(
                            onPressed: () => _showViewStaffDialog(emp),
                            icon: const Icon(Icons.visibility_outlined, size: 16),
                            label: const Text('View'),
                          ),
                        ),
                        if (canManageStaff) ...[
                          SizedBox(
                            height: 48,
                            child: MotionOutlinedButton.icon(
                              onPressed: () => _showEditStaffDialog(emp),
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: const Text('Edit'),
                            ),
                          ),
                          if (emp.isActive)
                            SizedBox(
                              height: 48,
                              child: MotionOutlinedButton.icon(
                                style: OutlinedButton.styleFrom(foregroundColor: NandhiColors.accentOrange),
                                onPressed: () => _handleDeactivate(emp),
                                icon: const Icon(Icons.pause_circle_outline, size: 16),
                                label: const Text('Deactivate'),
                              ),
                            )
                          else
                            SizedBox(
                              height: 48,
                              child: MotionElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: NandhiColors.emeraldGreen,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () {
                                  widget.repo.reactivateEmployee(
                                    emp.id,
                                    who: activeRole.displayName,
                                  );
                                  setState(() {
                                    _actionBannerMessage = '${emp.name} reactivated.';
                                  });
                                },
                                icon: const Icon(Icons.check_circle_outline, size: 16),
                                label: const Text('Activate'),
                              ),
                            ),
                          SizedBox(
                            height: 48,
                            child: TextButton.icon(
                              style: TextButton.styleFrom(foregroundColor: NandhiColors.errorRed),
                              onPressed: () => _handleDelete(emp),
                              icon: const Icon(Icons.delete_outline, size: 16),
                              label: const Text('Delete'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _DetailLine extends StatelessWidget {
  final String label;
  final String value;
  const _DetailLine(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              '$label:',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final ColorScheme cs;
  const _MetricTile({required this.label, required this.value, required this.cs});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis),
      ],
    );
  }
}
