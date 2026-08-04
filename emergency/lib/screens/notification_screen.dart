// screens/notification_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:emergency_app/utils/haptics.dart';
import 'package:emergency_app/widgets/nav.dart';
import 'package:provider/provider.dart';
import 'package:emergency_app/providers/notification_provider.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  String _selectedFilter = 'all';
  int _unreadCount = 0;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Selected notification for detail view
  Map<String, dynamic>? _selectedNotification;

  Stream<QuerySnapshot> get _notificationsStream {
    String? userId = _auth.currentUser?.uid;
    
    return _firestore
        .collection('notifications')
        .where('userId', whereIn: [userId ?? '', 'all'])
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  void _updateUnreadCount(QuerySnapshot snapshot) {
    int count = snapshot.docs.where((doc) => doc['isRead'] == false).length;
    if (_unreadCount != count) {
      setState(() {
        _unreadCount = count;
      });
      
      // Update global notification provider
      final notificationProvider = Provider.of<NotificationProvider>(context, listen: false);
      notificationProvider.refreshForUser(_auth.currentUser?.uid);
    }
  }

  Future<void> _markAsRead(String docId) async {
    try {
      await _firestore.collection('notifications').doc(docId).update({
        'isRead': true,
      });
      
      // Update local unread count
      setState(() {
        _unreadCount = _unreadCount - 1;
        if (_unreadCount < 0) _unreadCount = 0;
      });
      
      // Refresh global provider
      final notificationProvider = Provider.of<NotificationProvider>(context, listen: false);
      await notificationProvider.loadNotifications();
      
      Haptics.light();
      
      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notification marked as read'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 1),
        ),
      );
    } catch (e) {
      print('Error marking as read: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to mark as read: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      String? userId = _auth.currentUser?.uid;
      
      QuerySnapshot unreadNotifications = await _firestore
          .collection('notifications')
          .where('userId', whereIn: [userId ?? '', 'all'])
          .where('isRead', isEqualTo: false)
          .get();

      if (unreadNotifications.docs.isEmpty) {
        Haptics.light();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No unread notifications'),
            backgroundColor: Colors.blue,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      WriteBatch batch = _firestore.batch();
      for (var doc in unreadNotifications.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
      
      // Update local unread count
      setState(() {
        _unreadCount = 0;
      });
      
      // Refresh global provider
      final notificationProvider = Provider.of<NotificationProvider>(context, listen: false);
      await notificationProvider.loadNotifications();
      
      Haptics.success();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${unreadNotifications.docs.length} notifications marked as read'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      print('Error marking all as read: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to mark all as read: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ផ្លាស់ប្តូរពីការលុប ទៅជា Mark as read ទាំងអស់
  Future<void> _clearAll() async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark All as Read'),
        content: const Text('Are you sure you want to mark all notifications as read?'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Mark All Read',
              style: TextStyle(color: Color(0xFFE53935)),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      String? userId = _auth.currentUser?.uid;
      
      QuerySnapshot unreadNotifications = await _firestore
          .collection('notifications')
          .where('userId', whereIn: [userId ?? '', 'all'])
          .where('isRead', isEqualTo: false)
          .get();

      if (unreadNotifications.docs.isEmpty) {
        if (mounted) Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No unread notifications'),
            backgroundColor: Colors.blue,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      WriteBatch batch = _firestore.batch();
      for (var doc in unreadNotifications.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
      
      // Reset unread count
      setState(() {
        _unreadCount = 0;
      });
      
      // Refresh global provider
      final notificationProvider = Provider.of<NotificationProvider>(context, listen: false);
      await notificationProvider.loadNotifications();
      
      if (mounted) Navigator.pop(context);
      Haptics.light();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${unreadNotifications.docs.length} notifications marked as read'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      print('Error marking all as read: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to mark as read: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // បង្ហាញ Detail View សម្រាប់ Notification
  void _showNotificationDetail(Map<String, dynamic> notification, DocumentSnapshot doc) {
    setState(() {
      _selectedNotification = notification;
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildNotificationDetailSheet(notification, doc),
    );
  }

  // Build Detail Sheet (បង្ហាញតែ Title និង Message)
  Widget _buildNotificationDetailSheet(Map<String, dynamic> notification, DocumentSnapshot doc) {
    final style = _getNotificationStyle(notification['type'] ?? 'info');
    final isRead = notification['isRead'] ?? false;
    final createdAt = notification['createdAt'] != null 
        ? _formatDateTime(notification['createdAt'])
        : 'Unknown date';

    return Container(
      height: MediaQuery.of(context).size.height * 0.60,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        children: [
          // Handle bar (សម្រាប់អូស)
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          // Header with icon and close button
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                // Icon
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: style['color'],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    _getIconFromString(notification['icon'] ?? 'notifications'),
                    color: style['iconColor'],
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                
                // Title and time
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Notification Details',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        createdAt,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Close button
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                  color: Colors.grey.shade600,
                ),
              ],
            ),
          ),
          
          Divider(height: 1, color: Colors.grey.shade200),
          
          // Content - បង្ហាញតែ Title និង Message
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Read/Unread status
                    Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: !isRead ? style['color'] : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            !isRead ? Icons.circle : Icons.check_circle,
                            size: 14,
                            color: !isRead ? style['iconColor'] : Colors.grey.shade500,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            !isRead ? 'Unread' : 'Read',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: !isRead ? style['textColor'] : Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    // Title Section
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.blue.shade200, width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.title, size: 20, color: Colors.blue.shade700),
                              const SizedBox(width: 8),
                              Text(
                                'Title',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue.shade700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            notification['title'] ?? 'No title',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E2A38),
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    // Message Section
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.green.shade200, width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.message, size: 20, color: Colors.green.shade700),
                              const SizedBox(width: 8),
                              Text(
                                'Message',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green.shade700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            notification['message'] ?? 'No message',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade800,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    // Mark as read button (ប្រសិនបើមិនទាន់អាន)
                    if (!isRead)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton(
                            onPressed: () async {
                              await _markAsRead(doc.id);
                              if (mounted) Navigator.pop(context);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFE53935),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 2,
                            ),
                            child: const Text(
                              'Mark as Read',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Format date time for display
  String _formatDateTime(Timestamp timestamp) {
    try {
      DateTime dateTime = timestamp.toDate();
      return DateFormat('dd MMMM yyyy • HH:mm').format(dateTime);
    } catch (e) {
      return 'Unknown date';
    }
  }

  Map<String, dynamic> _getNotificationStyle(String type) {
    switch (type) {
      case 'emergency':
        return {
          'color': const Color(0xFFFFEBEE),
          'textColor': const Color(0xFFE53935),
          'icon': Icons.emergency,
          'iconColor': const Color(0xFFE53935),
        };
      case 'success':
        return {
          'color': const Color(0xFFE8F5E9),
          'textColor': const Color(0xFF43A047),
          'icon': Icons.check_circle,
          'iconColor': const Color(0xFF43A047),
        };
      case 'warning':
        return {
          'color': const Color(0xFFFFF3E0),
          'textColor': const Color(0xFFFF9800),
          'icon': Icons.warning,
          'iconColor': const Color(0xFFFF9800),
        };
      case 'info':
        return {
          'color': const Color(0xFFE3F2FD),
          'textColor': const Color(0xFF1976D2),
          'icon': Icons.info,
          'iconColor': const Color(0xFF1976D2),
        };
      default:
        return {
          'color': Colors.grey.shade100,
          'textColor': Colors.grey.shade600,
          'icon': Icons.notifications,
          'iconColor': Colors.grey.shade500,
        };
    }
  }

  IconData _getIconFromString(String iconName) {
    switch (iconName) {
      case 'emergency':
        return Icons.emergency;
      case 'check_circle':
        return Icons.check_circle;
      case 'warning':
        return Icons.warning;
      case 'info':
        return Icons.info;
      case 'contact_phone':
        return Icons.contact_phone;
      case 'build':
        return Icons.build;
      case 'new_releases':
        return Icons.new_releases;
      default:
        return Icons.notifications;
    }
  }

  String _formatTimestamp(Timestamp timestamp) {
    try {
      DateTime dateTime = timestamp.toDate();
      DateTime now = DateTime.now();
      Duration difference = now.difference(dateTime);

      if (difference.inMinutes < 1) {
        return 'Just now';
      } else if (difference.inHours < 1) {
        return '${difference.inMinutes} min ago';
      } else if (difference.inDays < 1) {
        return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
      } else if (difference.inDays < 7) {
        return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
      } else {
        return DateFormat('dd MMM yyyy').format(dateTime);
      }
    } catch (e) {
      return 'Unknown time';
    }
  }

  String _getTypeLabel(String type) {
    switch (type) {
      case 'emergency':
        return 'EMERGENCY';
      case 'success':
        return 'SUCCESS';
      case 'warning':
        return 'WARNING';
      case 'info':
        return 'INFO';
      default:
        return type.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            decoration: const BoxDecoration(
                              color: Color(0xFFF5F5F5),
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.arrow_back),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Notifications',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E2A38),
                                ),
                              ),
                              StreamBuilder<QuerySnapshot>(
                                stream: _notificationsStream,
                                builder: (context, snapshot) {
                                  if (!snapshot.hasData) {
                                    return Text(
                                      'Loading...',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade600,
                                      ),
                                    );
                                  }
                                  
                                  WidgetsBinding.instance.addPostFrameCallback((_) {
                                    _updateUnreadCount(snapshot.data!);
                                  });
                                  
                                  return Text(
                                    '$_unreadCount unread • ${snapshot.data!.docs.length} total',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: _unreadCount > 0 ? const Color(0xFFE53935) : Colors.grey.shade600,
                                      fontWeight: _unreadCount > 0 ? FontWeight.w600 : FontWeight.normal,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                      StreamBuilder<QuerySnapshot>(
                        stream: _notificationsStream,
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) return const SizedBox();
                          
                          bool hasNotifications = snapshot.data!.docs.isNotEmpty;
                          
                          return Row(
                            children: [
                              if (_unreadCount > 0)
                                IconButton(
                                  onPressed: _markAllAsRead,
                                  icon: const Icon(Icons.done_all),
                                  color: const Color(0xFF1976D2),
                                  tooltip: 'Mark all as read',
                                ),
                              if (hasNotifications && _unreadCount > 0)
                                IconButton(
                                  onPressed: _clearAll,
                                  icon: const Icon(Icons.delete_sweep),
                                  color: Colors.grey.shade600,
                                  tooltip: 'Mark all read',
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Filter chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip('all', 'All'),
                        _buildFilterChip('unread', 'Unread ($_unreadCount)'),
                        _buildFilterChip('emergency', 'Emergency'),
                        _buildFilterChip('success', 'Success'),
                        _buildFilterChip('warning', 'Warning'),
                        _buildFilterChip('info', 'Info'),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Notifications list
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _notificationsStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 64,
                            color: Colors.grey.shade300,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Error loading notifications',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: () {
                              setState(() {});
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFE53935),
                            ),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFE53935),
                      ),
                    );
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.notifications_off_rounded,
                              size: 64,
                              color: Colors.grey.shade400,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'No notifications',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'You\'re all caught up!',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  var notifications = snapshot.data!.docs;
                  int totalCount = notifications.length;
                  
                  if (_selectedFilter != 'all') {
                    if (_selectedFilter == 'unread') {
                      notifications = notifications.where((doc) => doc['isRead'] == false).toList();
                    } else {
                      notifications = notifications.where((doc) => doc['type'] == _selectedFilter).toList();
                    }
                  }

                  if (notifications.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.filter_alt_off,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No notifications match filter',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _selectedFilter = 'all';
                              });
                            },
                            child: const Text(
                              'Clear filter',
                              style: TextStyle(
                                color: Color(0xFFE53935),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return Column(
                    children: [
                      if (_selectedFilter != 'all')
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                          child: Row(
                            children: [
                              Text(
                                'Showing ${notifications.length} of $totalCount',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: () {
                                  setState(() {
                                    _selectedFilter = 'all';
                                  });
                                },
                                child: const Text(
                                  'Show all',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFFE53935),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(24, 8, 24, 100),
                          itemCount: notifications.length,
                          itemBuilder: (context, index) {
                            var doc = notifications[index];
                            var data = doc.data() as Map<String, dynamic>;
                            var style = _getNotificationStyle(data['type'] ?? 'info');
                            bool isRead = data['isRead'] ?? false;

                            return GestureDetector(
                              onTap: () => _showNotificationDetail(data, doc),
                              onLongPress: isRead ? null : () => _markAsRead(doc.id),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.03),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                  border: !isRead
                                      ? Border.all(
                                          color: const Color(0xFFE53935).withOpacity(0.3),
                                          width: 1.5,
                                        )
                                      : null,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Icon with background
                                    Container(
                                      width: 52,
                                      height: 52,
                                      decoration: BoxDecoration(
                                        color: style['color'],
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Icon(
                                        _getIconFromString(data['icon'] ?? 'notifications'),
                                        color: style['iconColor'],
                                        size: 28,
                                      ),
                                    ),
                                    const SizedBox(width: 16),

                                    // Details
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  data['title'] ?? 'Notification',
                                                  style: TextStyle(
                                                    fontWeight: !isRead ? FontWeight.bold : FontWeight.w600,
                                                    color: const Color(0xFF1E2A38),
                                                    fontSize: 15,
                                                  ),
                                                ),
                                              ),
                                              if (!isRead)
                                                Container(
                                                  width: 10,
                                                  height: 10,
                                                  decoration: const BoxDecoration(
                                                    color: Color(0xFFE53935),
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            data['message'] ?? '',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: Colors.grey.shade600,
                                              height: 1.4,
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.access_time,
                                                size: 14,
                                                color: Colors.grey.shade400,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                data['createdAt'] != null 
                                                    ? _formatTimestamp(data['createdAt'])
                                                    : 'Unknown',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey.shade500,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: style['color'],
                                                  borderRadius: BorderRadius.circular(20),
                                                ),
                                                child: Text(
                                                  _getTypeLabel(data['type'] ?? 'info'),
                                                  style: TextStyle(
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.w700,
                                                    color: style['textColor'],
                                                    letterSpacing: 0.5,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      // Bottom Navigation Bar
      bottomNavigationBar: const AppNavigationBar(
        currentIndex: 2,
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _selectedFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedFilter = value;
          });
          Haptics.light();
        },
        backgroundColor: Colors.grey.shade100,
        selectedColor: value == 'emergency'
            ? const Color(0xFFE53935)
            : value == 'success'
                ? const Color(0xFF43A047)
                : value == 'warning'
                    ? const Color(0xFFFF9800)
                    : value == 'info'
                        ? const Color(0xFF1976D2)
                        : const Color(0xFF1E2A38),
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : Colors.grey.shade700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
    );
  }
}