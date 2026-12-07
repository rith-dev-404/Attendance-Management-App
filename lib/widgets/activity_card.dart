import 'package:atendease_app/Core/app_color.dart';
import 'package:atendease_app/models/attendance_leave.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// ==========================================
// 1. ACTIVITY CARD WIDGET
// ==========================================
class ActivityCard extends StatelessWidget {
  final AttendanceRecord record;

  const ActivityCard({super.key, required this.record});

  String _cleanSubtitle(String text) {
    if (!text.contains('T')) return text; 
    try {
      if (text.contains(' - ')) {
        final parts = text.split(' - ');
        final parsedDate = DateTime.tryParse(parts[1]);
        if (parsedDate != null) {
          final cleanTime = DateFormat('hh:mm a').format(parsedDate.toLocal());
          return '${parts[0]} - $cleanTime';
        }
      }
      final parsedDate = DateTime.tryParse(text);
      if (parsedDate != null) {
        return DateFormat('hh:mm a').format(parsedDate.toLocal());
      }
    } catch (_) {}
    return text;
  }

  Color _getStatusColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('reject') || s.contains('absent') || s.contains('danger') || s.contains('late')) return AppColors.danger; 
    if (s.contains('approve') || s.contains('ontime') || s.contains('present') || s.contains('success') || s.contains('completed')) return AppColors.success; 
    if (s.contains('pending') || s.contains('early')) return AppColors.warning; 
    return AppColors.primary; 
  }

  Color _getTypeColor(String title) {
    final t = title.toLowerCase();
    if (t.contains('sick')) return const Color(0xFFEF4444); 
    if (t.contains('casual')) return const Color(0xFFF59E0B); 
    if (t.contains('special')) return const Color(0xFF8B5CF6); 
    if (t.contains('out') || t.contains('completed')) return const Color(0xFF3B82F6); 
    if (t.contains('in')) return const Color(0xFF10B981); 
    return AppColors.primary; 
  }

  IconData _getTypeIcon(String title) {
    final t = title.toLowerCase();
    if (t.contains('sick')) return Icons.medical_services; 
    if (t.contains('casual')) return Icons.circle; 
    if (t.contains('special')) return Icons.star;
    if (t.contains('annual')) return Icons.beach_access;
    if (t.contains('out') || t.contains('completed')) return Icons.logout; 
    if (t.contains('in')) return Icons.login; 
    return Icons.access_time; 
  }

  String _formatCreateDate(String rawDate) {
    try {
      return DateFormat('MMM-dd-yy').format(DateTime.parse(rawDate)); 
    } catch (_) {
      return rawDate;
    }
  }

  void _showDetailsDialog(BuildContext context, String fullSubtitle, Color statusColor, Color typeColor, IconData typeIcon) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(typeIcon, color: typeColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                record.title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min, 
            children: [
              Text(
                'Created: ${_formatCreateDate(record.date)}',
                style: const TextStyle(fontSize: 13, color: AppColors.textSub),
              ),
              const SizedBox(height: 16),
              const Text(
                'Details:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textMain),
              ),
              const SizedBox(height: 8),
              Text(
                fullSubtitle, 
                style: const TextStyle(fontSize: 14, height: 1.5, color: AppColors.textMain),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  record.status.toUpperCase(),
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: statusColor),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displaySubtitle = _cleanSubtitle(record.subtitle.isNotEmpty ? record.subtitle : record.date);
    
    final statusColor = _getStatusColor(record.status);
    final typeColor = _getTypeColor(record.title); 
    final typeIcon = _getTypeIcon(record.title);   

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias, 
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1, 
      color: typeColor,
      child: Container(
        margin: const EdgeInsets.only(left: 4.5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(8), 
            bottomLeft: Radius.circular(8),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 0.1),
          child: ListTile(
            onTap: () => _showDetailsDialog(context, displaySubtitle, statusColor, typeColor, typeIcon),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            leading: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(typeIcon, color: typeColor, size: 28),
              ],
            ),
            title: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: record.title,
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textMain, fontSize: 14),
                  ),
                  TextSpan(
                    text: ' : ${_formatCreateDate(record.date)}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSub),
                  ),
                ],
              ),
              maxLines: 1, 
              overflow: TextOverflow.ellipsis, 
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6.0),
              child: Text(
                displaySubtitle, 
                style: const TextStyle(fontSize: 13, color: AppColors.textSub, height: 1.4),
                maxLines: 2, 
                overflow: TextOverflow.ellipsis, 
              ),
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15), 
                    borderRadius: BorderRadius.circular(20), 
                  ),
                  child: Text(
                    record.status.toUpperCase(), 
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// 2. ACTIVITY LIST WIDGET (Restored!)
// ==========================================
class ActivityList extends StatelessWidget {
  final List<AttendanceRecord> records;
  final bool isLoading;
  final String title;
  final VoidCallback? onViewAll;

  const ActivityList({
    super.key,
    required this.records,
    this.isLoading = false,
    this.title = 'Recent Activity',
    this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textMain,
              ),
            ),
            if (onViewAll != null)
              TextButton(
                onPressed: onViewAll,
                child: const Text(
                  'View All',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (isLoading)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (records.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'No recent activity',
                  style: TextStyle(color: AppColors.textSub),
                ),
              ),
            ),
          )
        else
          Column(
            children: records
                .map((record) => ActivityCard(record: record))
                .toList(),
          ),
      ],
    );
  }
}