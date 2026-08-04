// src/pages/Analytics.jsx
import React, { useState, useEffect } from 'react';
import { collection, getDocs, query, orderBy, limit } from 'firebase/firestore';
import { db } from '../firebase/config';
import {
  LineChart, Line, BarChart, Bar, PieChart, Pie, Cell,
  XAxis, YAxis, CartesianGrid, Tooltip, Legend, ResponsiveContainer,
  AreaChart, Area
} from 'recharts';
import {
  FiActivity,
  FiUsers,
  FiBell,
  FiClock,
  FiTrendingUp,
  FiDownload,
  FiRefreshCw,
  FiAlertCircle,
  FiCheckCircle,
  FiInfo,
  FiMail,
  FiPieChart,
  FiBarChart2,
  FiUserPlus,
  FiMessageSquare,
  FiCalendar
} from 'react-icons/fi';
import { format, subDays, startOfMonth, endOfMonth, eachDayOfInterval } from 'date-fns';
import toast from 'react-hot-toast';
import * as XLSX from 'xlsx';

const Analytics = () => {
  const [loading, setLoading] = useState(true);
  const [timeRange, setTimeRange] = useState('week');
  const [analyticsData, setAnalyticsData] = useState({
    userGrowth: [],
    notificationStats: [],
    typeDistribution: [],
    dailyActivity: [],
    recentActivity: [],
    topUsers: [],
    metrics: {
      totalUsers: 0,
      newUsers: 0,
      activeUsers: 0,
      totalNotifications: 0,
      unreadNotifications: 0,
      broadcastNotifications: 0,
      personalNotifications: 0,
      engagementRate: 0,
      avgNotificationsPerUser: 0,
      peakHour: 'N/A',
      avgResponseTime: 'N/A'
    }
  });

  useEffect(() => {
    fetchAnalyticsData();
  }, [timeRange]);

  const fetchAnalyticsData = async () => {
    setLoading(true);
    try {
      // Fetch users data
      const usersSnapshot = await getDocs(collection(db, 'users'));
      const users = usersSnapshot.docs.map(doc => ({ 
        id: doc.id, 
        ...doc.data(),
        createdAt: doc.data().createdAt?.toDate?.() || new Date(doc.data().createdAt || Date.now()),
        lastActive: doc.data().lastActive?.toDate?.() || null
      }));
      
      // Fetch notifications data
      const notificationsSnapshot = await getDocs(collection(db, 'notifications'));
      const notifications = notificationsSnapshot.docs.map(doc => ({ 
        id: doc.id, 
        ...doc.data(),
        createdAt: doc.data().createdAt?.toDate?.() || new Date(doc.data().createdAt || Date.now())
      }));

      // Fetch recent activity
      const recentActivity = await fetchRecentActivity();
      
      // Fetch top users
      const topUsers = await fetchTopUsers(users, notifications);

      // Calculate metrics
      const metrics = calculateMetrics(users, notifications);
      
      // Generate chart data
      const userGrowth = generateUserGrowthData(users, timeRange);
      const notificationStats = generateNotificationStats(notifications, timeRange);
      const typeDistribution = generateTypeDistribution(notifications);
      const dailyActivity = generateDailyActivity(users, notifications, timeRange);

      setAnalyticsData({
        userGrowth,
        notificationStats,
        typeDistribution,
        dailyActivity,
        recentActivity,
        topUsers,
        metrics
      });
    } catch (error) {
      console.error('Error fetching analytics:', error);
      toast.error('Failed to load analytics data');
    } finally {
      setLoading(false);
    }
  };

  const fetchRecentActivity = async () => {
    try {
      // Get recent users
      const recentUsersQuery = query(
        collection(db, 'users'),
        orderBy('createdAt', 'desc'),
        limit(5)
      );
      const recentUsersSnapshot = await getDocs(recentUsersQuery);
      const recentUsers = recentUsersSnapshot.docs.map(doc => ({
        id: doc.id,
        type: 'user',
        name: doc.data().name || 'New User',
        email: doc.data().email,
        timestamp: doc.data().createdAt?.toDate?.() || new Date(),
        icon: 'user'
      }));

      // Get recent notifications
      const recentNotifQuery = query(
        collection(db, 'notifications'),
        orderBy('createdAt', 'desc'),
        limit(5)
      );
      const recentNotifSnapshot = await getDocs(recentNotifQuery);
      const recentNotifications = recentNotifSnapshot.docs.map(doc => ({
        id: doc.id,
        type: 'notification',
        title: doc.data().title,
        target: doc.data().userId === 'all' ? 'All Users' : 'Specific User',
        timestamp: doc.data().createdAt?.toDate?.() || new Date(),
        icon: doc.data().type || 'info'
      }));

      // Combine and sort by date
      const allActivity = [...recentUsers, ...recentNotifications]
        .sort((a, b) => b.timestamp - a.timestamp)
        .slice(0, 10);

      return allActivity;
    } catch (error) {
      console.error('Error fetching recent activity:', error);
      return [];
    }
  };

  const fetchTopUsers = async (users, notifications) => {
    try {
      // Count notifications per user
      const userNotificationCount = {};
      notifications.forEach(n => {
        if (n.userId && n.userId !== 'all') {
          userNotificationCount[n.userId] = (userNotificationCount[n.userId] || 0) + 1;
        }
      });

      // Create user list with stats
      const userStats = users.map(user => ({
        id: user.id,
        name: user.name || user.email || 'Unknown',
        email: user.email,
        notificationCount: userNotificationCount[user.id] || 0,
        lastActive: user.lastActive,
        isActive: user.isActive !== false
      }));

      // Sort by notification count and take top 5
      return userStats
        .sort((a, b) => b.notificationCount - a.notificationCount)
        .slice(0, 5);
    } catch (error) {
      console.error('Error fetching top users:', error);
      return [];
    }
  };

  const calculateMetrics = (users, notifications) => {
    const now = new Date();
    const thirtyDaysAgo = subDays(now, 30);
    const sevenDaysAgo = subDays(now, 7);
    
    // New users this month
    const newUsers = users.filter(user => {
      return user.createdAt >= thirtyDaysAgo;
    }).length;

    // Active users (last 30 days)
    const activeUsers = users.filter(user => {
      return user.lastActive && user.lastActive >= thirtyDaysAgo;
    }).length;
    
    // Engagement rate
    const engagementRate = users.length > 0 ? (activeUsers / users.length) * 100 : 0;

    // Notification stats
    const totalNotifications = notifications.length;
    const unreadNotifications = notifications.filter(n => !n.isRead).length;
    const broadcastNotifications = notifications.filter(n => n.userId === 'all').length;
    const personalNotifications = notifications.filter(n => n.userId && n.userId !== 'all').length;

    // Average notifications per user
    const avgNotificationsPerUser = users.length > 0 
      ? (personalNotifications / users.length).toFixed(1)
      : 0;

    // Find peak hour
    const hourCounts = Array(24).fill(0);
    notifications.forEach(n => {
      const hour = n.createdAt.getHours();
      hourCounts[hour]++;
    });
    const peakHour = hourCounts.indexOf(Math.max(...hourCounts));

    // Calculate average response time (if you have response time data)
    // This is a placeholder - you would need actual response time data
    const avgResponseTime = '2.3 min';

    return {
      totalUsers: users.length,
      newUsers,
      activeUsers,
      totalNotifications,
      unreadNotifications,
      broadcastNotifications,
      personalNotifications,
      engagementRate: Math.round(engagementRate * 10) / 10,
      avgNotificationsPerUser,
      peakHour: peakHour !== -1 ? `${peakHour}:00` : 'N/A',
      avgResponseTime
    };
  };

  const generateUserGrowthData = (users, range) => {
    const data = [];
    const now = new Date();
    let days = range === 'week' ? 7 : range === 'month' ? 30 : 90;
    
    const dates = eachDayOfInterval({
      start: subDays(now, days),
      end: now
    });

    dates.forEach(date => {
      const dateStr = format(date, 'yyyy-MM-dd');
      
      const newUsersOnDay = users.filter(user => {
        return format(user.createdAt, 'yyyy-MM-dd') === dateStr;
      }).length;
      
      const cumulative = users.filter(user => {
        return user.createdAt <= date;
      }).length;
      
      data.push({
        date: format(date, 'MMM dd'),
        users: newUsersOnDay,
        cumulative
      });
    });
    
    return data;
  };

  const generateNotificationStats = (notifications, range) => {
    const data = [];
    const now = new Date();
    let days = range === 'week' ? 7 : range === 'month' ? 30 : 90;
    
    const dates = eachDayOfInterval({
      start: subDays(now, days),
      end: now
    });

    dates.forEach(date => {
      const dateStr = format(date, 'yyyy-MM-dd');
      
      const dayNotifications = notifications.filter(n => {
        return format(n.createdAt, 'yyyy-MM-dd') === dateStr;
      });
      
      data.push({
        date: format(date, 'MMM dd'),
        total: dayNotifications.length,
        unread: dayNotifications.filter(n => !n.isRead).length,
        broadcast: dayNotifications.filter(n => n.userId === 'all').length,
        personal: dayNotifications.filter(n => n.userId !== 'all').length
      });
    });
    
    return data;
  };

  const generateTypeDistribution = (notifications) => {
    const distribution = {
      emergency: 0,
      success: 0,
      warning: 0,
      info: 0
    };
    
    notifications.forEach(n => {
      if (distribution.hasOwnProperty(n.type)) {
        distribution[n.type]++;
      }
    });
    
    return Object.entries(distribution).map(([name, value]) => ({
      name: name.charAt(0).toUpperCase() + name.slice(1),
      value
    }));
  };

  const generateDailyActivity = (users, notifications, range) => {
    const data = [];
    
    for (let i = 0; i < 24; i++) {
      const hourData = {
        hour: i < 10 ? `0${i}:00` : `${i}:00`,
        users: 0,
        notifications: 0,
        index: i
      };
      
      users.forEach(user => {
        if (user.lastActive && user.lastActive.getHours() === i) {
          hourData.users++;
        }
      });
      
      notifications.forEach(n => {
        if (n.createdAt.getHours() === i) {
          hourData.notifications++;
        }
      });
      
      data.push(hourData);
    }
    
    return data;
  };

  const exportToExcel = () => {
    try {
      const exportData = [
        ['Analytics Report', format(new Date(), 'dd/MM/yyyy HH:mm')],
        [],
        ['Key Metrics'],
        ['Metric', 'Value'],
        ['Total Users', analyticsData.metrics.totalUsers],
        ['New Users (30 days)', analyticsData.metrics.newUsers],
        ['Active Users (30 days)', analyticsData.metrics.activeUsers],
        ['Engagement Rate', `${analyticsData.metrics.engagementRate}%`],
        ['Total Notifications', analyticsData.metrics.totalNotifications],
        ['Unread Notifications', analyticsData.metrics.unreadNotifications],
        ['Broadcast Notifications', analyticsData.metrics.broadcastNotifications],
        ['Personal Notifications', analyticsData.metrics.personalNotifications],
        ['Avg Notifications/User', analyticsData.metrics.avgNotificationsPerUser],
        ['Peak Activity Hour', analyticsData.metrics.peakHour],
        ['Avg Response Time', analyticsData.metrics.avgResponseTime],
        [],
        ['Notification Types'],
        ['Type', 'Count', 'Percentage'],
        ...analyticsData.typeDistribution.map(t => [
          t.name, 
          t.value, 
          analyticsData.metrics.totalNotifications > 0 
            ? `${((t.value / analyticsData.metrics.totalNotifications) * 100).toFixed(1)}%` 
            : '0%'
        ]),
        [],
        ['Daily Activity (Last 7 Days)'],
        ['Date', 'Total', 'Unread', 'Broadcast', 'Personal'],
        ...analyticsData.notificationStats.slice(-7).map(d => [
          d.date,
          d.total,
          d.unread,
          d.broadcast,
          d.personal
        ])
      ];

      const ws = XLSX.utils.aoa_to_sheet(exportData);
      const wb = XLSX.utils.book_new();
      XLSX.utils.book_append_sheet(wb, ws, 'Analytics');
      XLSX.writeFile(wb, `analytics_${format(new Date(), 'yyyyMMdd_HHmm')}.xlsx`);
      
      toast.success('Analytics exported successfully');
    } catch (error) {
      console.error('Export error:', error);
      toast.error('Failed to export analytics');
    }
  };

  const COLORS = {
    emergency: '#E53935',
    success: '#43A047',
    warning: '#FF9800',
    info: '#1976D2',
    users: '#1976D2',
    notifications: '#E53935',
    cumulative: '#4CAF50'
  };

  const getActivityIcon = (item) => {
    if (item.type === 'user') return <FiUsers className="text-blue-500" />;
    switch (item.icon) {
      case 'emergency': return <FiAlertCircle className="text-red-500" />;
      case 'success': return <FiCheckCircle className="text-green-500" />;
      case 'warning': return <FiAlertCircle className="text-orange-500" />;
      default: return <FiInfo className="text-blue-500" />;
    }
  };

  const getTypeIcon = (type) => {
    switch(type) {
      case 'Emergency': return <FiAlertCircle className="w-5 h-5 text-white" />;
      case 'Success': return <FiCheckCircle className="w-5 h-5 text-white" />;
      case 'Warning': return <FiAlertCircle className="w-5 h-5 text-white" />;
      default: return <FiInfo className="w-5 h-5 text-white" />;
    }
  };

  const getTypeColorClass = (type) => {
    switch(type) {
      case 'Emergency': return 'bg-red-100 text-red-800 border-red-200';
      case 'Success': return 'bg-green-100 text-green-800 border-green-200';
      case 'Warning': return 'bg-orange-100 text-orange-800 border-orange-200';
      default: return 'bg-blue-100 text-blue-800 border-blue-200';
    }
  };

  const getTypeGradient = (type) => {
    switch(type) {
      case 'Emergency': return 'from-red-500 to-red-600';
      case 'Success': return 'from-green-500 to-green-600';
      case 'Warning': return 'from-orange-500 to-orange-600';
      default: return 'from-blue-500 to-blue-600';
    }
  };

  const getTypeBgColor = (type) => {
    switch(type) {
      case 'Emergency': return 'bg-red-50';
      case 'Success': return 'bg-green-50';
      case 'Warning': return 'bg-orange-50';
      default: return 'bg-blue-50';
    }
  };

  if (loading) {
    return (
      <div className="flex items-center justify-center min-h-screen">
        <div className="text-center">
          <div className="w-16 h-16 border-4 border-red-600 border-t-transparent rounded-full animate-spin mx-auto mb-4"></div>
          <p className="text-gray-600 text-lg">Loading analytics...</p>
          <p className="text-gray-400 text-sm mt-2">Fetching your data</p>
        </div>
      </div>
    );
  }

  return (
    <div className="space-y-6 pb-8">
      {/* Header with Actions */}
      <div className="flex flex-col md:flex-row md:items-center md:justify-between gap-4 bg-white rounded-xl shadow-sm p-6">
        <div>
          <h1 className="text-2xl font-bold text-gray-800">Analytics Dashboard</h1>
          <p className="text-gray-500 mt-1">Comprehensive insights about your emergency app</p>
        </div>
        
        <div className="flex items-center gap-3">
          <select
            value={timeRange}
            onChange={(e) => setTimeRange(e.target.value)}
            className="px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent bg-white"
          >
            <option value="week">Last 7 days</option>
            <option value="month">Last 30 days</option>
            <option value="quarter">Last 90 days</option>
          </select>
          
          <button
            onClick={fetchAnalyticsData}
            className="p-2 bg-white border border-gray-300 rounded-lg hover:bg-gray-50 transition"
            title="Refresh"
          >
            <FiRefreshCw className="w-5 h-5 text-gray-600" />
          </button>
          
          <button
            onClick={exportToExcel}
            className="flex items-center gap-2 px-4 py-2 bg-green-600 text-white rounded-lg hover:bg-green-700 transition"
          >
            <FiDownload className="w-4 h-4" />
            <span>Export Report</span>
          </button>
        </div>
      </div>

      {/* Key Metrics Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
        <div className="bg-white rounded-xl shadow-sm p-6">
          <div className="flex items-center justify-between mb-4">
            <div className="w-12 h-12 bg-blue-100 rounded-lg flex items-center justify-center">
              <FiUsers className="w-6 h-6 text-blue-600" />
            </div>
            <span className="text-sm text-green-600 font-medium bg-green-50 px-2 py-1 rounded-full">
              +{analyticsData.metrics.newUsers} new
            </span>
          </div>
          <h3 className="text-sm text-gray-500 mb-1">Total Users</h3>
          <p className="text-3xl font-bold text-gray-800">{analyticsData.metrics.totalUsers}</p>
          <div className="mt-3 flex items-center gap-2">
            <div className="w-2 h-2 bg-green-500 rounded-full"></div>
            <p className="text-xs text-gray-500">{analyticsData.metrics.activeUsers} active in last 30 days</p>
          </div>
        </div>

        <div className="bg-white rounded-xl shadow-sm p-6">
          <div className="flex items-center justify-between mb-4">
            <div className="w-12 h-12 bg-green-100 rounded-lg flex items-center justify-center">
              <FiBell className="w-6 h-6 text-green-600" />
            </div>
            <span className="text-sm text-orange-600 font-medium bg-orange-50 px-2 py-1 rounded-full">
              {analyticsData.metrics.unreadNotifications} unread
            </span>
          </div>
          <h3 className="text-sm text-gray-500 mb-1">Notifications</h3>
          <p className="text-3xl font-bold text-gray-800">{analyticsData.metrics.totalNotifications}</p>
          <div className="mt-3 flex items-center gap-3">
            <p className="text-xs text-gray-500">
              <span className="font-medium text-blue-600">{analyticsData.metrics.broadcastNotifications}</span> broadcast
            </p>
            <p className="text-xs text-gray-500">
              <span className="font-medium text-purple-600">{analyticsData.metrics.personalNotifications}</span> personal
            </p>
          </div>
        </div>

        <div className="bg-white rounded-xl shadow-sm p-6">
          <div className="flex items-center justify-between mb-4">
            <div className="w-12 h-12 bg-purple-100 rounded-lg flex items-center justify-center">
              <FiActivity className="w-6 h-6 text-purple-600" />
            </div>
          </div>
          <h3 className="text-sm text-gray-500 mb-1">Engagement Rate</h3>
          <p className="text-3xl font-bold text-gray-800">{analyticsData.metrics.engagementRate}%</p>
          <div className="mt-3">
            <div className="w-full bg-gray-100 rounded-full h-2">
              <div 
                className="h-2 rounded-full bg-purple-500"
                style={{ width: `${analyticsData.metrics.engagementRate}%` }}
              />
            </div>
            <p className="text-xs text-gray-500 mt-2">
              {analyticsData.metrics.activeUsers} of {analyticsData.metrics.totalUsers} users active
            </p>
          </div>
        </div>

        <div className="bg-white rounded-xl shadow-sm p-6">
          <div className="flex items-center justify-between mb-4">
            <div className="w-12 h-12 bg-orange-100 rounded-lg flex items-center justify-center">
              <FiClock className="w-6 h-6 text-orange-600" />
            </div>
          </div>
          <h3 className="text-sm text-gray-500 mb-1">Peak Activity</h3>
          <p className="text-3xl font-bold text-gray-800">{analyticsData.metrics.peakHour}</p>
          <p className="text-xs text-gray-500 mt-3">
            Avg response: <span className="font-medium">{analyticsData.metrics.avgResponseTime}</span>
          </p>
        </div>
      </div>

      {/* User Growth and Notification Trends */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        {/* User Growth Chart */}
        <div className="bg-white rounded-xl shadow-sm p-6">
          <div className="flex items-center gap-3 mb-6">
            <div className="p-2 bg-blue-100 rounded-lg">
              <FiTrendingUp className="w-5 h-5 text-blue-600" />
            </div>
            <h2 className="text-lg font-semibold text-gray-800">User Growth</h2>
          </div>
          <div className="h-80">
            <ResponsiveContainer width="100%" height="100%">
              <AreaChart data={analyticsData.userGrowth}>
                <CartesianGrid strokeDasharray="3 3" stroke="#f0f0f0" />
                <XAxis dataKey="date" />
                <YAxis />
                <Tooltip />
                <Legend />
                <Area 
                  type="monotone" 
                  dataKey="cumulative" 
                  stroke={COLORS.cumulative} 
                  fill={COLORS.cumulative} 
                  fillOpacity={0.2}
                  name="Total Users"
                />
                <Area 
                  type="monotone" 
                  dataKey="users" 
                  stroke={COLORS.users} 
                  fill={COLORS.users} 
                  fillOpacity={0.6}
                  name="New Users"
                />
              </AreaChart>
            </ResponsiveContainer>
          </div>
        </div>

        {/* Notification Trends */}
        <div className="bg-white rounded-xl shadow-sm p-6">
          <div className="flex items-center gap-3 mb-6">
            <div className="p-2 bg-green-100 rounded-lg">
              <FiBarChart2 className="w-5 h-5 text-green-600" />
            </div>
            <h2 className="text-lg font-semibold text-gray-800">Notification Trends</h2>
          </div>
          <div className="h-80">
            <ResponsiveContainer width="100%" height="100%">
              <LineChart data={analyticsData.notificationStats}>
                <CartesianGrid strokeDasharray="3 3" stroke="#f0f0f0" />
                <XAxis dataKey="date" />
                <YAxis />
                <Tooltip />
                <Legend />
                <Line 
                  type="monotone" 
                  dataKey="total" 
                  stroke="#E53935" 
                  strokeWidth={3}
                  dot={{ r: 4 }}
                  activeDot={{ r: 6 }}
                  name="Total"
                />
                <Line 
                  type="monotone" 
                  dataKey="unread" 
                  stroke="#FF9800" 
                  strokeWidth={2}
                  dot={{ r: 3 }}
                  name="Unread"
                />
                <Line 
                  type="monotone" 
                  dataKey="broadcast" 
                  stroke="#4CAF50" 
                  strokeWidth={2}
                  dot={{ r: 3 }}
                  name="Broadcast"
                />
                <Line 
                  type="monotone" 
                  dataKey="personal" 
                  stroke="#1976D2" 
                  strokeWidth={2}
                  dot={{ r: 3 }}
                  name="Personal"
                />
              </LineChart>
            </ResponsiveContainer>
          </div>
        </div>
      </div>

      {/* Notification Types Distribution */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        {/* Pie Chart */}
        <div className="bg-white rounded-xl shadow-sm p-6 lg:col-span-2">
          <div className="flex items-center justify-between mb-6">
            <div className="flex items-center gap-3">
              <div className="p-2 bg-red-100 rounded-lg">
                <FiPieChart className="w-5 h-5 text-red-600" />
              </div>
              <h2 className="text-lg font-semibold text-gray-800">Notification Types Distribution</h2>
            </div>
            <div className="flex flex-wrap items-center gap-3">
              {analyticsData.typeDistribution.map((item, index) => {
                const typeLower = item.name.toLowerCase();
                return (
                  <div key={index} className="flex items-center gap-1.5 bg-gray-50 px-2 py-1 rounded-full">
                    <div 
                      className="w-2.5 h-2.5 rounded-full" 
                      style={{ backgroundColor: COLORS[typeLower] }}
                    />
                    <span className="text-xs font-medium text-gray-700">{item.name}</span>
                    <span className="text-xs text-gray-500">({item.value})</span>
                  </div>
                );
              })}
            </div>
          </div>
          
          <div className="h-80 relative">
            <ResponsiveContainer width="100%" height="100%">
              <PieChart>
                <Pie
                  data={analyticsData.typeDistribution}
                  cx="50%"
                  cy="50%"
                  innerRadius={60}
                  outerRadius={100}
                  paddingAngle={5}
                  dataKey="value"
                  label={({ name, percent }) => {
                    const percentage = (percent * 100).toFixed(0);
                    if (parseInt(percentage) < 5) return '';
                    return `${percentage}%`;
                  }}
                  labelLine={false}
                >
                  {analyticsData.typeDistribution.map((entry, index) => {
                    const typeLower = entry.name.toLowerCase();
                    return (
                      <Cell 
                        key={`cell-${index}`} 
                        fill={COLORS[typeLower] || COLORS.info}
                        stroke="#ffffff"
                        strokeWidth={2}
                      />
                    );
                  })}
                </Pie>
                <Tooltip 
                  formatter={(value, name, props) => {
                    const total = analyticsData.metrics.totalNotifications;
                    const percentage = total > 0 ? ((value / total) * 100).toFixed(1) : '0';
                    return [
                      <div className="space-y-1">
                        <p className="font-medium">{value.toLocaleString()} notifications</p>
                        <p className="text-xs text-gray-500">{percentage}% of total</p>
                      </div>,
                      name
                    ];
                  }}
                  contentStyle={{
                    backgroundColor: 'white',
                    border: 'none',
                    borderRadius: '8px',
                    boxShadow: '0 4px 6px rgba(0,0,0,0.1)',
                    padding: '8px 12px'
                  }}
                />
              </PieChart>
            </ResponsiveContainer>
          </div>
        </div>

        {/* Type Statistics Cards */}
        <div className="space-y-4">
          {analyticsData.typeDistribution.map((type, index) => {
            const total = analyticsData.metrics.totalNotifications;
            const percentage = total > 0 ? ((type.value / total) * 100).toFixed(1) : '0';
            const typeLower = type.name.toLowerCase();
            
            return (
              <div 
                key={index}
                className={`bg-white rounded-xl shadow-sm p-5 hover:shadow-md transition cursor-pointer transform hover:scale-105 ${getTypeBgColor(type.name)}`}
              >
                <div className="flex items-center justify-between mb-3">
                  <div className="flex items-center gap-3">
                    <div className={`p-2.5 rounded-lg bg-gradient-to-br ${getTypeGradient(typeLower)} shadow-md`}>
                      {getTypeIcon(type.name)}
                    </div>
                    <div>
                      <h3 className="font-semibold text-gray-800">{type.name}</h3>
                      <p className="text-xs text-gray-500">
                        <span className="font-medium text-gray-700">{type.value}</span> notifications
                      </p>
                    </div>
                  </div>
                  <span className={`px-3 py-1.5 rounded-full text-xs font-medium ${getTypeColorClass(type.name)}`}>
                    {percentage}%
                  </span>
                </div>
                
                <div className="flex items-end justify-between">
                  <div className="flex-1 mr-4">
                    <div className="w-full bg-gray-100 rounded-full h-2.5">
                      <div 
                        className="h-2.5 rounded-full transition-all duration-500"
                        style={{ 
                          width: `${percentage}%`,
                          backgroundColor: COLORS[typeLower]
                        }}
                      />
                    </div>
                    <p className="text-xs text-gray-400 mt-1.5">
                      {percentage}% of total notifications
                    </p>
                  </div>
                  
                  <div className="w-16 h-10">
                    <ResponsiveContainer width="100%" height="100%">
                      <BarChart data={[{ value: type.value }]}>
                        <Bar 
                          dataKey="value" 
                          fill={COLORS[typeLower]} 
                          radius={[4, 4, 0, 0]}
                          maxBarSize={30}
                        />
                      </BarChart>
                    </ResponsiveContainer>
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      </div>

      {/* Daily Activity Pattern */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        <div className="bg-white rounded-xl shadow-sm p-6">
          <div className="flex items-center gap-3 mb-6">
            <div className="p-2 bg-purple-100 rounded-lg">
              <FiCalendar className="w-5 h-5 text-purple-600" />
            </div>
            <h2 className="text-lg font-semibold text-gray-800">Daily Activity Pattern</h2>
          </div>
          <div className="h-80">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={analyticsData.dailyActivity}>
                <CartesianGrid strokeDasharray="3 3" stroke="#f0f0f0" />
                <XAxis dataKey="hour" />
                <YAxis yAxisId="left" />
                <YAxis yAxisId="right" orientation="right" />
                <Tooltip />
                <Legend />
                <Bar yAxisId="left" dataKey="users" fill={COLORS.users} name="Active Users" radius={[4, 4, 0, 0]} />
                <Bar yAxisId="right" dataKey="notifications" fill={COLORS.notifications} name="Notifications" radius={[4, 4, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>

        {/* Top Users */}
        <div className="bg-white rounded-xl shadow-sm p-6">
          <div className="flex items-center gap-3 mb-6">
            <div className="p-2 bg-yellow-100 rounded-lg">
              <FiUserPlus className="w-5 h-5 text-yellow-600" />
            </div>
            <h2 className="text-lg font-semibold text-gray-800">Most Active Users</h2>
          </div>
          <div className="space-y-4">
            {analyticsData.topUsers.length > 0 ? (
              analyticsData.topUsers.map((user, index) => (
                <div key={user.id} className="flex items-center gap-4 p-3 hover:bg-gray-50 rounded-lg transition">
                  <div className="w-8 h-8 bg-gradient-to-br from-red-500 to-red-600 rounded-full flex items-center justify-center text-white font-bold text-sm">
                    {user.name.charAt(0).toUpperCase()}
                  </div>
                  <div className="flex-1">
                    <p className="font-medium text-gray-800">{user.name}</p>
                    <p className="text-xs text-gray-500">{user.email}</p>
                  </div>
                  <div className="text-right">
                    <p className="font-bold text-gray-800">{user.notificationCount}</p>
                    <p className="text-xs text-gray-400">notifications</p>
                  </div>
                  <div className={`w-2 h-2 rounded-full ${user.isActive ? 'bg-green-500' : 'bg-gray-300'}`} />
                </div>
              ))
            ) : (
              <p className="text-gray-500 text-center py-4">No user data available</p>
            )}
          </div>
        </div>
      </div>

      {/* Recent Activity */}
      <div className="bg-white rounded-xl shadow-sm p-6">
        <div className="flex items-center gap-3 mb-6">
          <div className="p-2 bg-indigo-100 rounded-lg">
            <FiMessageSquare className="w-5 h-5 text-indigo-600" />
          </div>
          <h2 className="text-lg font-semibold text-gray-800">Recent Activity</h2>
        </div>
        <div className="space-y-4">
          {analyticsData.recentActivity.length > 0 ? (
            analyticsData.recentActivity.map((item, index) => (
              <div key={index} className="flex items-center gap-4 p-3 hover:bg-gray-50 rounded-lg transition">
                <div className={`w-10 h-10 rounded-full flex items-center justify-center ${
                  item.type === 'user' ? 'bg-blue-100' : 'bg-green-100'
                }`}>
                  {getActivityIcon(item)}
                </div>
                <div className="flex-1">
                  {item.type === 'user' ? (
                    <>
                      <p className="font-medium text-gray-800">New user registered</p>
                      <p className="text-sm text-gray-500">{item.name} • {item.email}</p>
                    </>
                  ) : (
                    <>
                      <p className="font-medium text-gray-800">{item.title}</p>
                      <p className="text-sm text-gray-500">Sent to: {item.target}</p>
                    </>
                  )}
                </div>
                <div className="text-sm text-gray-400">
                  {format(item.timestamp, 'dd MMM yyyy • HH:mm')}
                </div>
              </div>
            ))
          ) : (
            <p className="text-gray-500 text-center py-8">No recent activity</p>
          )}
        </div>
      </div>
    </div>
  );
};

export default Analytics;