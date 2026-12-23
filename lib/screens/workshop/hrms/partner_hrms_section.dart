import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../models/models.dart';
import '../../../models/permissions_models.dart';
import '../../../repository/nandhi_repository.dart';
import '../../../theme/nandhi_theme.dart';
import 'attendance_subtab.dart';
import 'leaves_subtab.dart';
import 'productivity_subtab.dart';
import 'staff_directory_subtab.dart';
import 'staff_role_switcher_bar.dart';
import '../../../widgets/nandhi_dropin_motion.dart';

class PartnerHrmsSection extends StatefulWidget {
  final String workshopId;

  const PartnerHrmsSection({super.key, required this.workshopId});

  @override
  State<PartnerHrmsSection> createState() => _PartnerHrmsSectionState();
}

class _PartnerHrmsSectionState extends State<PartnerHrmsSection> {
  // 1: Staff & Mechanics (default, matching Kotlin), 0: Attendance Register, 2: Productivity & Turnaround, 3: Leave Requests
  int _selectedSubTab = 1;

  static const List<String> _skillPresets = [
    'Periodic Service',
    'Engine Diagnostics',
    'AC & Electrical',
    'Wheel Alignment',
    'Brake & Suspension',
    'Bodywork & Paint',
    'Detailing & Wash',
  ];

  static const List<EmployeeRole> _addableRoles = [
    EmployeeRole.owner,
    EmployeeRole.manager,
    EmployeeRole.serviceAdvisor,
    EmployeeRole.technician,
    EmployeeRole.inventoryManager,
    EmployeeRole.accountant,
    EmployeeRole.helper,
  ];

  Future<void> _showAddStaffDialog(NandhiRepository repo, int nextEmpNum) async {
    final nameCtrl = TextEditingController();
    final empIdCtrl = TextEditingController(text: 'EMP-${nextEmpNum.toString().padLeft(3, '0')}');
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final salaryCtrl = TextEditingController(text: '24000');
    final commCtrl = TextEditingController(text: '5');
    final shiftCtrl = TextEditingController(text: 'General (9 AM - 6 PM)');
    final branchCtrl = TextEditingController(text: 'Main Branch');

    EmployeeRole selectedRole = EmployeeRole.technician;
    bool loginEnabled = true;
    final Set<String> selectedSkills = {'Periodic Service'};

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Workshop Staff Member', style: TextStyle(fontWeight: FontWeight.w800)),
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
                          decoration: const InputDecoration(labelText: 'Mobile Number *'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email Address (for Cloud Login)',
                      hintText: 'staff@workshop.com',
                    ),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Cloud Login Access', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    subtitle: const Text(
                      'Allow this staff member to sign in with their email or phone',
                      style: TextStyle(fontSize: 11),
                    ),
                    value: loginEnabled,
                    onChanged: (v) => setDialogState(() => loginEnabled = v),
                  ),
                  const SizedBox(height: 6),
                  const Text('Assign Role *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: _addableRoles.map((r) {
                      return ChoiceChip(
                        label: Text(r.displayName, style: const TextStyle(fontSize: 11.5)),
                        selected: selectedRole == r,
                        onSelected: (_) => setDialogState(() => selectedRole = r),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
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
                  Row(
                    children: [
                      Expanded(child: TextField(controller: shiftCtrl, decoration: const InputDecoration(labelText: 'Shift'))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: branchCtrl, decoration: const InputDecoration(labelText: 'Branch'))),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text('Skills & Specializations', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: _skillPresets.map((sk) {
                      final active = selectedSkills.contains(sk);
                      return FilterChip(
                        label: Text(sk, style: const TextStyle(fontSize: 11)),
                        selected: active,
                        onSelected: (v) {
                          setDialogState(() {
                            if (v) {
                              selectedSkills.add(sk);
                            } else {
                              selectedSkills.remove(sk);
                            }
                          });
                        },
                      );
                    }).toList(),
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
                    const SnackBar(content: Text('Please enter Name and Mobile Number')),
                  );
                  return;
                }
                final nowFormatted = DateFormat('dd MMM yyyy').format(DateTime.now());
                final emp = WorkshopEmployee(
                  id: 'emp_${DateTime.now().millisecondsSinceEpoch}',
                  workshopId: widget.workshopId,
                  name: nameCtrl.text.trim(),
                  role: selectedRole,
                  phone: phoneCtrl.text.trim(),
                  email: emailCtrl.text.trim().toLowerCase(),
                  monthlySalary: int.tryParse(salaryCtrl.text.trim()) ?? 20000,
                  commissionPercent: double.tryParse(commCtrl.text.trim()) ?? 5.0,
                  status: EmployeeWorkStatus.onDuty,
                  skills: selectedSkills.isEmpty ? [selectedRole.displayName] : selectedSkills.toList(),
                  joinedDate: nowFormatted,
                  employeeId: empIdCtrl.text.trim().isEmpty
                      ? 'EMP-${nextEmpNum.toString().padLeft(3, '0')}'
                      : empIdCtrl.text.trim(),
                  branchId: branchCtrl.text.trim().isEmpty ? 'Main Branch' : branchCtrl.text.trim(),
                  shift: shiftCtrl.text.trim().isEmpty ? 'General (9 AM - 6 PM)' : shiftCtrl.text.trim(),
                  loginEnabled: loginEnabled,
                );
                repo.addEmployee(emp, who: repo.activeStaffRole.displayName);
                Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${emp.name} added to Workshop Staff')),
                  );
                }
              },
              child: const Text('Add Staff'),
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
  }

  Future<void> _showApplyLeaveDialog(NandhiRepository repo, List<WorkshopEmployee> activeStaff) async {
    if (activeStaff.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one active staff member before submitting leave.')),
      );
      return;
    }

    String selectedEmpId = activeStaff.first.id;
    String leaveType = 'Casual Leave';
    final fromCtrl = TextEditingController(
      text: DateFormat('dd MMM yyyy').format(DateTime.now().add(const Duration(days: 1))),
    );
    final toCtrl = TextEditingController(
      text: DateFormat('dd MMM yyyy').format(DateTime.now().add(const Duration(days: 2))),
    );
    final reasonCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Apply Staff Leave', style: TextStyle(fontWeight: FontWeight.w800)),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: activeStaff.any((e) => e.id == selectedEmpId) ? selectedEmpId : activeStaff.first.id,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Staff Member'),
                    items: activeStaff
                        .map((e) => DropdownMenuItem(value: e.id, child: Text('${e.name} (${e.leaveBalance}d left)')))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => selectedEmpId = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: leaveType,
                    decoration: const InputDecoration(labelText: 'Leave Type'),
                    items: const ['Casual Leave', 'Sick Leave', 'Earned Leave', 'Emergency Leave']
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => leaveType = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: fromCtrl, decoration: const InputDecoration(labelText: 'Start Date')),
                  const SizedBox(height: 8),
                  TextField(controller: toCtrl, decoration: const InputDecoration(labelText: 'End Date')),
                  const SizedBox(height: 8),
                  TextField(controller: reasonCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Reason *')),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            MotionElevatedButton(
              onPressed: () {
                if (reasonCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Please enter a leave reason')),
                  );
                  return;
                }
                final emp = activeStaff.where((e) => e.id == selectedEmpId).firstOrNull ?? activeStaff.first;
                repo.submitLeaveApplication(
                  LeaveApplication(
                    id: 'leave_${DateTime.now().millisecondsSinceEpoch}',
                    workshopId: widget.workshopId,
                    employeeId: emp.id,
                    employeeName: emp.name,
                    leaveType: leaveType,
                    startDate: fromCtrl.text.trim(),
                    endDate: toCtrl.text.trim(),
                    reason: reasonCtrl.text.trim(),
                    leaveBalanceRemaining: emp.leaveBalance,
                    appliedAt: DateFormat('dd MMM yyyy').format(DateTime.now()),
                  ),
                );
                Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Leave request submitted for ${emp.name}')),
                  );
                }
              },
              child: const Text('Submit Request'),
            ),
          ],
        ),
      ),
    );

    fromCtrl.dispose();
    toCtrl.dispose();
    reasonCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<NandhiRepository>();
    final staff = repo.workshopEmployees.where((e) => e.workshopId == widget.workshopId).toList();
    final activeStaff = staff.where((e) => e.isActive).toList();
    final attendance = repo.dailyAttendance.where((a) => a.workshopId == widget.workshopId).toList();
    final leaves = repo.leaveApplications.where((l) => l.workshopId == widget.workshopId).toList();

    final today = DateFormat('dd MMM yyyy').format(DateTime.now());
    final presentCount = attendance
        .where((a) =>
            a.date == today &&
            (a.status == AttendanceStatus.present ||
                a.status == AttendanceStatus.late ||
                a.status == AttendanceStatus.halfDay))
        .length;
    final bayTechCount = activeStaff.where((e) => WorkshopRolePermissionManager.isTechnicianRole(e.role)).length;
    final totalWage = activeStaff.fold<int>(0, (sum, e) => sum + e.monthlySalary);
    final canViewSalary = WorkshopRolePermissionManager.canViewSalary(repo.activeStaffRole);
    final pendingLeavesCount = leaves.where((l) => l.status == ApprovalStatus.pending).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      children: [
        StaffRoleSwitcherBar(repo: repo, workshopId: widget.workshopId),
        Row(
          children: [
            Expanded(
              child: _HrmsKpiCard(
                label: 'Staff Strength',
                value: '${activeStaff.length}',
                sub: '${staff.length - activeStaff.length} inactive',
                color: NandhiColors.primaryBlue,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _HrmsKpiCard(
                label: 'Present Today',
                value: '$presentCount/${activeStaff.length}',
                sub: 'Live roster',
                color: NandhiColors.emeraldGreen,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _HrmsKpiCard(
                label: 'Bay Techs',
                value: '$bayTechCount',
                sub: 'Floor specialists',
                color: NandhiColors.accentOrange,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _HrmsKpiCard(
                label: 'Monthly Wage',
                value: canViewSalary ? '₹${NumberFormat('#,##,###').format(totalWage)}' : '₹••••••',
                sub: canViewSalary ? 'Active payroll' : 'Owner Only',
                color: const Color(0xFF7C3AED),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _HrmsTabChip(
                label: 'Staff & Mechanics (${staff.length})',
                selected: _selectedSubTab == 1,
                onTap: () => setState(() => _selectedSubTab = 1),
              ),
              _HrmsTabChip(
                label: 'Attendance Register',
                selected: _selectedSubTab == 0,
                onTap: () => setState(() => _selectedSubTab = 0),
              ),
              _HrmsTabChip(
                label: 'Productivity & Turnaround',
                selected: _selectedSubTab == 2,
                onTap: () => setState(() => _selectedSubTab = 2),
              ),
              _HrmsTabChip(
                label: pendingLeavesCount > 0 ? 'Leave Requests ($pendingLeavesCount)' : 'Leave Requests',
                selected: _selectedSubTab == 3,
                onTap: () => setState(() => _selectedSubTab = 3),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_selectedSubTab == 1)
          StaffDirectorySubTab(
            repo: repo,
            workshopId: widget.workshopId,
            staff: staff,
            onAddStaffClick: () => _showAddStaffDialog(repo, staff.length + 1),
          )
        else if (_selectedSubTab == 0)
          AttendanceSubTab(
            repo: repo,
            workshopId: widget.workshopId,
            activeStaff: activeStaff,
            attendance: attendance,
          )
        else if (_selectedSubTab == 2)
          ProductivitySubTab(staff: staff)
        else
          LeavesSubTab(
            repo: repo,
            activeStaff: activeStaff,
            leaves: leaves,
            onApplyLeaveClick: () => _showApplyLeaveDialog(repo, activeStaff),
          ),
      ],
    );
  }
}

class _HrmsKpiCard extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final Color color;
  const _HrmsKpiCard({required this.label, required this.value, required this.sub, required this.color});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(sub, style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _HrmsTabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _HrmsTabChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
        selected: selected,
        selectedColor: NandhiColors.primaryBlueSoft,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
