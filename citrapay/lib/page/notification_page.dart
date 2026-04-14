import 'package:flutter/material.dart';
import 'package:citrapay/services/notification_service.dart';
import 'package:citrapay/services/user_session.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  final NotificationService _notificationService = NotificationService();
  final UserSession _userSession = UserSession();
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;
  int? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
    });

    try {
      _currentUserId = await _userSession.getUserIdInt();
      
      if (_currentUserId == null) {
        Navigator.pushReplacementNamed(context, '/');
        return;
      }

      final notifications = await _notificationService.fetchNotifications(_currentUserId!);
      
      setState(() {
        _notifications = notifications;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat notifikasi: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _markAsRead(int notificationId, int index) async {
    final success = await _notificationService.markAsRead(notificationId);
    
    if (success) {
      setState(() {
        _notifications[index]['is_read'] = true;
      });
    }
  }

  Color _getNotificationColor(String type) {
    switch (type) {
      case 'payment_approved':
        return Colors.green;
      case 'payment_rejected':
        return Colors.red;
      case 'payment_pending':
        return Colors.orange;
      default:
        return Colors.blue;
    }
  }

  IconData _getNotificationIcon(String type) {
    switch (type) {
      case 'payment_approved':
        return Icons.check_circle;
      case 'payment_rejected':
        return Icons.cancel;
      case 'payment_pending':
        return Icons.access_time;
      default:
        return Icons.info;
    }
  }

  String _formatDateTime(String dateTime) {
    try {
      final DateTime dt = DateTime.parse(dateTime);
      final now = DateTime.now();
      final difference = now.difference(dt);

      if (difference.inDays > 0) {
        return '${difference.inDays} hari yang lalu';
      } else if (difference.inHours > 0) {
        return '${difference.inHours} jam yang lalu';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes} menit yang lalu';
      } else {
        return 'Baru saja';
      }
    } catch (e) {
      return dateTime;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Notifikasi',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'InriaSerif',
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color(0xFF1976D2),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadNotifications,
              child: _notifications.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _notifications.length,
                      itemBuilder: (context, index) {
                        final notification = _notifications[index];
                        final isRead = notification['is_read'] == true || notification['is_read'] == 1;
                        
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: isRead ? Colors.grey[100] : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isRead ? Colors.grey[300]! : _getNotificationColor(notification['type'] ?? ''),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _getNotificationColor(notification['type'] ?? '').withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _getNotificationIcon(notification['type'] ?? ''),
                                color: _getNotificationColor(notification['type'] ?? ''),
                                size: 24,
                              ),
                            ),
                            title: Text(
                              notification['title'] ?? 'Notifikasi',
                              style: TextStyle(
                                fontFamily: 'InriaSerif',
                                fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  notification['message'] ?? '',
                                  style: TextStyle(
                                    fontFamily: 'InriaSerif',
                                    color: Colors.grey[600],
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _formatDateTime(notification['created_at'] ?? ''),
                                  style: TextStyle(
                                    fontFamily: 'InriaSerif',
                                    color: Colors.grey[500],
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            trailing: !isRead
                                ? Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                  )
                                : null,
                            onTap: () {
                              if (!isRead) {
                                _markAsRead(
                                  notification['id'],
                                  index,
                                );
                              }
                            },
                          ),
                        );
                      },
                    ),
            ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_none,
            size: 64,
            color: Colors.grey,
          ),
          SizedBox(height: 16),
          Text(
            'Tidak ada notifikasi',
            style: TextStyle(
              fontSize: 18,
              fontFamily: 'InriaSerif',
              color: Colors.grey,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Notifikasi akan muncul di sini ketika\nada update tentang pembayaran Anda',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontFamily: 'InriaSerif',
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}