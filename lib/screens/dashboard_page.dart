import 'dart:io';

import 'package:atendease_app/providers/attendance_provider.dart';
import 'package:atendease_app/providers/user_provider.dart';
import 'package:atendease_app/screens/history_page.dart';
import 'package:atendease_app/screens/leave_page.dart';
import 'package:atendease_app/screens/profile_page.dart';
import 'package:atendease_app/widgets/bottom_navigation.dart';
import 'package:atendease_app/widgets/stats_card.dart';
import 'package:atendease_app/widgets/activity_card.dart';
import 'package:atendease_app/Core/app_color.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;
  late List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      const _DashboardContent(),
      const HistoryScreen(),
      const LeaveScreen(),
      const ProfileScreen(),
    ];
  }

  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _showExitDialog();
        }
      },
      child: Scaffold(
        body: IndexedStack(index: _selectedIndex, children: _screens),
        bottomNavigationBar: BottomNavigation(
          selectedIndex: _selectedIndex,
          onItemSelected: _onItemTapped,
        ),
      ),
    );
  }

  void _showExitDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit App'),
        content: const Text('Are you sure you want to exit?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context, true);
              exit(0);
            },
            child: const Text('Exit'),
          ),
        ],
      ),
    );
  }
}

class _DashboardContent extends StatefulWidget {
  const _DashboardContent();

  @override
  State<_DashboardContent> createState() => _DashboardContentState();
}

class _DashboardContentState extends State<_DashboardContent> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AttendanceProvider>(
        context,
        listen: false,
      ).loadAttendanceData();
    });
  }

  void _toggleCheckIn(
    BuildContext context,
    bool isCheckedIn,
    bool hasCheckedInToday,
    bool isProcessing,
  ) {
    final attendanceProvider = Provider.of<AttendanceProvider>(
      context,
      listen: false,
    );

    if (isProcessing) return;

    if (hasCheckedInToday && !isCheckedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You have already completed your shift today!'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (isCheckedIn) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Check Out'),
          content: const Text('Are you sure you want to check out?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                attendanceProvider.toggleCheckIn();
              },
              child: const Text('Check Out'),
            ),
          ],
        ),
      );
    } else {
      attendanceProvider.toggleCheckIn();
    }
  }

  Future<void> _refreshData() async {
    await Provider.of<AttendanceProvider>(
      context,
      listen: false,
    ).loadAttendanceData();
  }

  // --- TECH LEAD LOGIC: Extract the real-world status for the Dashboard UI ---
  String _getShiftStatusText(AttendanceProvider provider) {
    if (!provider.isCheckedIn) return 'Shift starts at 08:00 AM';

    final today = DateTime.now().toIso8601String().split('T').first;
    
    try {
      // Find today's Check-In record to get the calculated status (OnTime/Late)
      final record = provider.attendanceHistory.firstWhere(
        (r) => r.type == 'Attendance' && r.date == today && r.title == 'Checked In',
      );
      return 'Working since ${provider.shiftStartTime} • ${record.status.toUpperCase()}';
    } catch (_) {
      // Safe fallback if record hasn't loaded yet
      return 'Working since ${provider.shiftStartTime}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final padding = screenHeight < 700 ? 12.0 : 20.0;
    final spacing = screenHeight < 700 ? 16.0 : 24.0;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _refreshData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              SizedBox(height: spacing),
              _buildCheckInCard(context),
              SizedBox(height: spacing),
              _buildStatsGrid(context),
              SizedBox(height: spacing),
              _buildRecentActivity(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmall = screenHeight < 700;
    final userProvider = Provider.of<UserProvider>(context);
    final userName = userProvider.userName;
    final userAvatar = userProvider.userAvatar;

    final hasNetworkImage = userAvatar.isNotEmpty;
    final fullAvatarUrl = userAvatar.startsWith('http')
        ? userAvatar
        : 'https://attendease-backend-oit9.onrender.com$userAvatar';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormat('EEEE, d MMM').format(DateTime.now()),
              style: TextStyle(
                fontSize: isSmall ? 12 : 14,
                color: AppColors.textSub,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Hi, $userName 👋',
              style: TextStyle(
                fontSize: isSmall ? 20 : 24,
                fontWeight: FontWeight.bold,
                color: AppColors.textMain,
              ),
            ),
          ],
        ),
        GestureDetector(
          onTap: () {
            final dashboardState = context.findAncestorStateOfType<_DashboardScreenState>();
            dashboardState?._onItemTapped(3);
          },
          child: CircleAvatar(
            radius: isSmall ? 20 : 25,
            backgroundColor: Colors.grey.shade200, 
            backgroundImage: hasNetworkImage
                ? NetworkImage(fullAvatarUrl) as ImageProvider
                : null, 
            child: !hasNetworkImage
                ? Icon(Icons.person, size: isSmall ? 24 : 30, color: Colors.grey)
                : null,
          ),
        ),
      ],
    );
  }

  Widget _buildCheckInCard(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmall = screenHeight < 700;
    final circleSize = isSmall ? 120.0 : 140.0;
    final cardPadding = isSmall ? 16.0 : 24.0;
    final iconSize = isSmall ? 49.0 : 52.0;
    return Consumer<AttendanceProvider>(
      builder: (context, attendanceProvider, child) {
        // --- logic to know it's locked ---
        final isCompleted = attendanceProvider.hasCheckedInToday && !attendanceProvider.isCheckedIn;

        return Card(
          child: Padding(
            padding: EdgeInsets.all(cardPadding),
            child: Column(
              children: [
                GestureDetector(
                  onTap: () => _toggleCheckIn(
                    context,
                    attendanceProvider.isCheckedIn,
                    attendanceProvider.hasCheckedInToday,
                    attendanceProvider.isProcessing,
                  ),
                  child: Container(
                    width: 400,
                    height: circleSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isCompleted
                        ? [Colors.grey.shade400, Colors.grey.shade600]
                        : attendanceProvider.isCheckedIn
                            ? [AppColors.danger, const Color(0xFFDC2626)]
                            : [AppColors.success, const Color(0xFF059669)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isCompleted 
                              ? Colors.grey.withValues(alpha: 0.4)
                              :attendanceProvider.isCheckedIn
                                ? AppColors.danger.withValues(alpha: 0.4) 
                                : AppColors.success.withValues(alpha: 0.4), 
                          blurRadius: isSmall ? 20 : 25,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                           Icons.fingerprint,
                            // isCompleted ? Icons.done : Icons.fingerprint,
                            color: Colors.white,
                            size: iconSize,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isCompleted 
                                ? 'Completed'
                                : attendanceProvider.isCheckedIn
                                    ? 'Check Out'
                                    : 'Check In',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(height: isSmall ? 12 : 20),
                // --- UI FIX: Dynamically show OnTime/Late right on the Dashboard! ---
                Text(
                  _getShiftStatusText(attendanceProvider),
                  style: TextStyle(
                    fontSize: 14,
                    // If they are Late, make the text red to warn them!
                    color: _getShiftStatusText(attendanceProvider).contains('LATE') 
                        ? AppColors.danger 
                        : AppColors.textSub,
                    fontWeight: _getShiftStatusText(attendanceProvider).contains('LATE')
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatsGrid(BuildContext context) {
    return Consumer<AttendanceProvider>(
      builder: (context, attendanceProvider, child) {
        return StatsGrid(
          totalHours: attendanceProvider.getTotalHoursFormatted(),
          totalDays: attendanceProvider.getTotalAttendanceDays(),
        );
      },
    );
  }

  Widget _buildRecentActivity(BuildContext context) {
    return Consumer<AttendanceProvider>(
      builder: (context, attendanceProvider, child) {
        return ActivityList(
          records: attendanceProvider.attendanceHistory,
          isLoading: attendanceProvider.isLoading,
          onViewAll: () {
            final dashboardState = context
                .findAncestorStateOfType<_DashboardScreenState>();
            dashboardState?._onItemTapped(1);
          },
        );
      },
    );
  }
}