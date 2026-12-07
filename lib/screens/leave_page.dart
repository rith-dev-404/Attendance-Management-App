// ignore_for_file: use_build_context_synchronously

import 'package:atendease_app/providers/attendance_provider.dart';
import 'package:atendease_app/providers/leave_provider.dart';
import 'package:atendease_app/Core/app_color.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class LeaveScreen extends StatefulWidget {
  const LeaveScreen({super.key});

  @override
  State<LeaveScreen> createState() => _LeaveScreenState();
}

class _LeaveScreenState extends State<LeaveScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  bool _isSubmitting = false;

  String _selectedLeaveType = 'Annual';
  String _selectedDuration = 'Full Day';
  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<LeaveProvider>(context, listen: false).loadLeaveBalances();
      Provider.of<LeaveProvider>(context, listen: false).loadLeaveHistory();
    });
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  num _calculateDays() {
    if (_selectedDuration == 'Full Day') {
      return 1;
    } else if (_selectedDuration == 'Morning' ||
        _selectedDuration == 'Afternoon') {
      return 0.5;
    } else {
      final int difference = _toDate.difference(_fromDate).inDays;
      if (difference == 0) {
        return 1;
      }
      return difference + 1;
    }
  }
Future<void> _submitLeave() async {
    if (_isSubmitting) return; // <--- FIX: Stops double taps immediately

    if (_formKey.currentState!.validate()) {
      setState(() => _isSubmitting = true); // <--- FIX: Lock the button

      final leaveProvider = Provider.of<LeaveProvider>(context, listen: false);
      final attendanceProvider = Provider.of<AttendanceProvider>(context, listen: false);

      final requestedDays = _calculateDays();
      
      final fromStr = DateFormat('MMM d, yyyy').format(_fromDate);
      final toStr = DateFormat('MMM d, yyyy').format(_toDate);
      final dateRange = (fromStr == toStr) ? fromStr : '$fromStr - $toStr';
      
      final richReason = '$dateRange , ${_reasonController.text} (${requestedDays.toString()} day)';

      if (!leaveProvider.canRequestLeave(_selectedLeaveType, requestedDays)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Insufficient leave balance!'),
            backgroundColor: AppColors.danger,
          ),
        );
        setState(() => _isSubmitting = false); // <--- FIX: Unlock on error
        return;
      }

      final success = await leaveProvider.submitLeaveRequest(
        type: _selectedLeaveType,
        duration: _selectedDuration,
        fromDate: _fromDate,
        toDate: _toDate,
        reason: richReason,
      );

if (success) {
        //  Update data (Auto-refresh logic) 
        await leaveProvider.loadLeaveBalances();
        await leaveProvider.loadLeaveHistory();
        await attendanceProvider.loadAttendanceData();

        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Text('Leave request submitted successfully!'),
              ],
            ),
            backgroundColor: Color(0xFF10B981), 
            behavior: SnackBarBehavior.floating, 
            duration: Duration(seconds: 3), 
          ),
        );

        // (Reset Form) 
        _reasonController.clear();
        setState(() {
          _selectedLeaveType = 'Annual';
          _selectedDuration = 'Full Day';
          _fromDate = DateTime.now();
          _toDate = DateTime.now();
        });
      }
      
      setState(() => _isSubmitting = false); // <--- FIX: Unlock when finished
    }
  }

  Future<void> _refreshData() async {
    await Provider.of<LeaveProvider>(context, listen: false).loadLeaveHistory();
    await Provider.of<LeaveProvider>(
      context,
      listen: false,
    ).loadLeaveBalances();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Scaffold auto push UI  Keyboard up
      resizeToAvoidBottomInset: true, 
      body: GestureDetector(
        // close Keyboard when User click outside
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: _refreshData,
            child: SingleChildScrollView(
              // using AlwaysScrollableScrollPhysics to RefreshIndicator 
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 20),
                  _buildLeaveBalanceCard(),
                  const SizedBox(height: 24),
                  _buildLeaveForm(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const Row(
      children: [
        Text(
          'Request Leave',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppColors.textMain,
          ),
        ),
      ],
    );
  }

  Widget _buildLeaveBalanceCard() {
    return Consumer<LeaveProvider>(
      builder: (context, leaveProvider, child) {
        final remainingDays = leaveProvider.getRemainingDays(_selectedLeaveType);
        final leaveTypeName = _getLeaveTypeName(_selectedLeaveType);
        
        final baseColor = _getLeaveColor(_selectedLeaveType);
        final darkColor = _getLeaveDarkColor(_selectedLeaveType);
        final leaveIcon = _getLeaveIcon(_selectedLeaveType);

        return AnimatedContainer( 
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [baseColor, darkColor],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: baseColor.withValues(alpha: 0.3), // Changed to withOpacity for SDK compatibility
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Available Balance',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.9), // Changed to withOpacity for SDK compatibility
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$remainingDays Days',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    leaveTypeName,
                    style: const TextStyle(fontSize: 13, color: Colors.white),
                  ),
                ],
              ),
              Icon(
                leaveIcon,
                size: 48,
                color: Colors.white.withValues(alpha: 0.2), // Changed to withOpacity for SDK compatibility
              ),
            ],
          ),
        );
      },
    );
  }

  Color _getLeaveColor(String type) {
    switch (type) {
      case 'Sick': return const Color(0xFFEF4444); 
      case 'Casual': return const Color(0xFFF59E0B); 
      case 'Special': return const Color(0xFF8B5CF6); 
      case 'Annual':
      default: return AppColors.primary; 
    }
  }

  Color _getLeaveDarkColor(String type) {
    switch (type) {
      case 'Sick': return const Color(0xFFB91C1C); 
      case 'Casual': return const Color(0xFFD97706); 
      case 'Special': return const Color(0xFF6D28D9); 
      case 'Annual':
      default: return AppColors.primaryDark; 
    }
  }

  IconData _getLeaveIcon(String type) {
    switch (type) {
      case 'Sick': return Icons.medical_services;
      case 'Casual': return Icons.circle; 
      case 'Special': return Icons.star;
      case 'Annual':
      default: return Icons.beach_access;
    }
  }

  String _getLeaveTypeName(String type) {
    switch (type) {
      case 'Annual':
        return 'Annual Leave';
      case 'Sick':
        return 'Sick Leave';
      case 'Casual':
        return 'Casual Leave';
      case 'Special':
        return 'Special Leave';
      default:
        return 'Leave';
    }
  }
  
  Widget _buildLeaveForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _selectedLeaveType,
            isExpanded: true, 
            menuMaxHeight: 350,
            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.blueGrey),
            decoration: InputDecoration(
              labelText: 'Leave Type',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              
            ),
            items: const [
              DropdownMenuItem(value: 'Annual', child: Text('Annual Leave')),
              DropdownMenuItem(value: 'Sick', child: Text('Sick Leave')),
              DropdownMenuItem(value: 'Casual', child: Text('Casual Leave')),
              DropdownMenuItem(value: 'Special', child: Text('Special Leave')),
            ],
            onChanged: (value) {
              setState(() {
                _selectedLeaveType = value!;
              });
            },
          ),

          const SizedBox(height: 20),

          DropdownButtonFormField<String>(
            initialValue: _selectedDuration,
            isExpanded: true, 
            menuMaxHeight: 350,
            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.blueGrey),
            decoration: const InputDecoration(labelText: 'Duration'),
            items: const [
              DropdownMenuItem(value: 'Full Day', child: Text('Full Day')),
              DropdownMenuItem(value: 'Morning', child: Text('Morning (AM)')),
              DropdownMenuItem(
                value: 'Afternoon',
                child: Text('Afternoon (PM)'),
              ),
              DropdownMenuItem(value: 'All Day', child: Text('All Day')),
            ],
            onChanged: (value) {
              setState(() {
                _selectedDuration = value!;
              });
            },
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  decoration: const InputDecoration(labelText: 'From Date'),
                  readOnly: true,
                  onTap: () => _selectDate(context, true),
                  controller: TextEditingController(
                    text: DateFormat('y-MM-dd').format(_fromDate),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please select from date';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextFormField(
                  decoration: InputDecoration(
                    labelText: 'To Date',
                    enabledBorder: _selectedDuration == 'All Day'
                        ? null
                        : OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4),
                            borderSide: const BorderSide(color: Colors.grey),
                          ),
                    disabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: const BorderSide(color: Colors.grey),
                    ),
                  ),
                  readOnly: true,
                  enabled: _selectedDuration == 'All Day',
                  onTap: _selectedDuration == 'All Day'
                      ? () => _selectDate(context, false)
                      : null,
                  controller: TextEditingController(
                    text: DateFormat('y-MM-dd').format(_toDate),
                  ),
                  style: _selectedDuration == 'All Day'
                      ? null
                      : const TextStyle(color: AppColors.textSub),
                  validator: (value) {
                    if (_selectedDuration == 'All Day') {
                      if (value == null || value.isEmpty) {
                        return 'Please select to date';
                      }
                      if (_toDate.isBefore(_fromDate)) {
                        return 'To date must be after from date';
                      }
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Total: ${_calculateDays()} Day${_calculateDays() != 1 ? 's' : ''}',
              style: const TextStyle(fontSize: 14, color: AppColors.textSub),
            ),
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _reasonController,
            decoration: const InputDecoration(
              labelText: 'Reason',
              hintText: 'Why do you need leave?',
            ),
            maxLines: 3,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter a reason';
              }
              if (value.trim().length < 4) {
                return 'Reason must be at least 10 characters';
              }
              return null;
            },
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _submitLeave,
              child: _isSubmitting 
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Submit Request'),
            ),
          ),

        ],
      ),
    );
  }

  Future<void> _selectDate(BuildContext context, bool isFromDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isFromDate ? _fromDate : _toDate,
      firstDate: isFromDate 
        ? DateTime.now().subtract(const Duration(days: 30)) 
        : _fromDate, 
    lastDate: DateTime.now().add(const Duration(days: 365)),
  );

    if (picked != null) {
      setState(() {
        if (isFromDate) {
          _fromDate = picked;
          if (_toDate.isBefore(_fromDate)) {
            _toDate = _fromDate;
          }
        } else {
          _toDate = picked;
        }
      });
    }
  }
}