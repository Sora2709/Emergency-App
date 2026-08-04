// src/pages/Dashboard.jsx
import React, { useState, useEffect } from 'react';
import { collection, query, orderBy, limit, getDocs, where } from 'firebase/firestore';
import { db } from '../firebase/config';
import { 
  FiUsers, 
  FiBell, 
  FiCheckCircle, 
  FiAlertCircle,
  FiClock,
  FiArrowUp,
  FiArrowDown
} from 'react-icons/fi';
import { formatDistanceToNow } from 'date-fns';
import StatsCard from '../components/StatsCard';

const Dashboard = () => {
  const [stats, setStats] = useState({
    totalUsers: 0,
    totalNotifications: 0,
    unreadNotifications: 0,
    activeEmergencies: 0
  });
  const [recentNotifications, setRecentNotifications] = useState([]);
  const [recentUsers, setRecentUsers] = useState([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    fetchDashboardData();
  }, []);

  const fetchDashboardData = async () => {
    try {
      // Fetch users count
      const usersSnapshot = await getDocs(collection(db, 'users'));
      const totalUsers = usersSnapshot.size;

      // Fetch notifications
      const notificationsSnapshot = await getDocs(collection(db, 'notifications'));
      const totalNotifications = notificationsSnapshot.size;
      const unreadNotifications = notificationsSnapshot.docs.filter(doc => !doc.data().isRead).length;

      // Fetch active emergencies (check if emergencies collection exists)
      let activeEmergencies = 0;
      try {
        const emergenciesSnapshot = await getDocs(
          query(collection(db, 'emergencies'), where('status', '==', 'active'))
        );
        activeEmergencies = emergenciesSnapshot.size;
      } catch (e) {
        console.log('Emergencies collection may not exist yet');
      }

      setStats({
        totalUsers,
        totalNotifications,
        unreadNotifications,
        activeEmergencies
      });

      // Fetch recent notifications
      const recentNotifQuery = query(
        collection(db, 'notifications'),
        orderBy('createdAt', 'desc'),
        limit(5)
      );
      const recentNotifSnapshot = await getDocs(recentNotifQuery);
      setRecentNotifications(recentNotifSnapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data()
      })));

      // Fetch recent users
      const recentUsersQuery = query(
        collection(db, 'users'),
        orderBy('createdAt', 'desc'),
        limit(5)
      );
      const recentUsersSnapshot = await getDocs(recentUsersQuery);
      setRecentUsers(recentUsersSnapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data()
      })));

    } catch (error) {
      console.error('Error fetching dashboard data:', error);
    } finally {
      setLoading(false);
    }
  };

  const getNotificationTypeColor = (type) => {
    switch(type) {
      case 'emergency': return 'bg-red-100 text-red-800';
      case 'success': return 'bg-green-100 text-green-800';
      case 'warning': return 'bg-orange-100 text-orange-800';
      default: return 'bg-blue-100 text-blue-800';
    }
  };

  if (loading) {
    return (
      <div className="flex items-center justify-center h-64">
        <div className="text-center">
          <div className="w-12 h-12 border-4 border-red-600 border-t-transparent rounded-full animate-spin mx-auto mb-4"></div>
          <p className="text-gray-600">Loading dashboard...</p>
        </div>
      </div>
    );
  }

  return (
    <div className="space-y-6">
      {/* Header */}
      <div>
        <h1 className="text-2xl font-bold text-gray-800">Dashboard</h1>
        <p className="text-gray-500 mt-1">Overview of your emergency app</p>
      </div>

      {/* Stats Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
        <StatsCard
          title="Total Users"
          value={stats.totalUsers}
          icon={FiUsers}
          color="bg-blue-500"
        />
        <StatsCard
          title="Notifications"
          value={stats.totalNotifications}
          icon={FiBell}
          color="bg-purple-500"
        />
        <StatsCard
          title="Unread"
          value={stats.unreadNotifications}
          icon={FiClock}
          color="bg-yellow-500"
        />
        <StatsCard
          title="Active Emergencies"
          value={stats.activeEmergencies}
          icon={FiAlertCircle}
          color="bg-red-500"
        />
      </div>

      {/* Recent Activity */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        {/* Recent Notifications */}
        <div className="bg-white rounded-xl shadow-sm p-6">
          <h2 className="text-lg font-semibold text-gray-800 mb-4">Recent Notifications</h2>
          
          {recentNotifications.length > 0 ? (
            <div className="space-y-4">
              {recentNotifications.map((notification) => (
                <div key={notification.id} className="flex items-start gap-4 p-3 hover:bg-gray-50 rounded-lg transition">
                  <div className={`w-10 h-10 rounded-full flex items-center justify-center flex-shrink-0 ${getNotificationTypeColor(notification.type)}`}>
                    <FiBell className="w-5 h-5" />
                  </div>
                  <div className="flex-1 min-w-0">
                    <p className="font-medium text-gray-800 truncate">{notification.title}</p>
                    <p className="text-sm text-gray-500 truncate">{notification.message}</p>
                    <p className="text-xs text-gray-400 mt-1">
                      {notification.createdAt?.toDate ? 
                        formatDistanceToNow(notification.createdAt.toDate(), { addSuffix: true }) : 
                        'Recently'
                      }
                    </p>
                  </div>
                  {!notification.isRead && (
                    <span className="w-2 h-2 bg-red-600 rounded-full"></span>
                  )}
                </div>
              ))}
            </div>
          ) : (
            <p className="text-gray-500 text-center py-8">No recent notifications</p>
          )}
        </div>

        {/* Recent Users */}
        <div className="bg-white rounded-xl shadow-sm p-6">
          <h2 className="text-lg font-semibold text-gray-800 mb-4">Recent Users</h2>
          
          {recentUsers.length > 0 ? (
            <div className="space-y-4">
              {recentUsers.map((user) => (
                <div key={user.id} className="flex items-center gap-4 p-3 hover:bg-gray-50 rounded-lg transition">
                  <div className="w-10 h-10 bg-red-100 rounded-full flex items-center justify-center flex-shrink-0">
                    <span className="text-red-600 font-semibold">
                      {user.name?.charAt(0) || user.email?.charAt(0) || 'U'}
                    </span>
                  </div>
                  <div className="flex-1 min-w-0">
                    <p className="font-medium text-gray-800 truncate">{user.name || 'Unknown'}</p>
                    <p className="text-sm text-gray-500 truncate">{user.email}</p>
                    <p className="text-xs text-gray-400 mt-1">
                      Joined {user.createdAt?.toDate ? 
                        formatDistanceToNow(user.createdAt.toDate(), { addSuffix: true }) : 
                        'Recently'
                      }
                    </p>
                  </div>
                </div>
              ))}
            </div>
          ) : (
            <p className="text-gray-500 text-center py-8">No recent users</p>
          )}
        </div>
      </div>
    </div>
  );
};

export default Dashboard;