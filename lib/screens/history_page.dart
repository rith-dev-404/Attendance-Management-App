import 'package:atendease_app/providers/attendance_provider.dart';
import 'package:atendease_app/widgets/activity_card.dart';
import 'package:atendease_app/Core/app_color.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with TickerProviderStateMixin {
  String _selectedFilter = 'All';
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      setState(() {
        switch (_tabController.index) {
          case 0:
            _selectedFilter = 'All';
            break;
          case 1:
            _selectedFilter = 'Attendance';
            break;
          case 2:
            _selectedFilter = 'Leaves';
            break;
        }
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _refreshData() async {
    await Provider.of<AttendanceProvider>(
      context,
      listen: false,
    ).loadAttendanceData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSegmentControl(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refreshData,
                child: Consumer<AttendanceProvider>(
                  builder: (context, attendanceProvider, child) {
                    final filteredRecords = attendanceProvider
                        .getFilteredRecords(_selectedFilter);
                    return filteredRecords.isEmpty
                        ? _buildEmptyState()
                        : ListView.builder(
                            padding: const EdgeInsets.all(20),
                            itemCount: filteredRecords.length,
                            itemBuilder: (context, index) {
                              return ActivityCard(
                                record: filteredRecords[index],
                              );
                            },
                          );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Text(
            'History',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.textMain,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentControl() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFFE5E7EB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(),
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.textSub,
        labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        tabs: const [
          Tab(text: 'All'),
          Tab(text: 'Attendance'),
          Tab(text: 'Leaves'),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined, size: 64, color: AppColors.textSub),
          SizedBox(height: 16),
          Text(
            'No records found',
            style: TextStyle(fontSize: 16, color: AppColors.textSub),
          ),
        ],
      ),
    );
  }
}
