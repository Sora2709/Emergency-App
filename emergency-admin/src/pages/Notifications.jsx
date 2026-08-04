// src/pages/Notifications.jsx
import React, { useState, useEffect } from 'react';
import { collection, query, orderBy, onSnapshot, getDocs } from 'firebase/firestore';
import { db } from '../firebase/config';
import NotificationForm from '../components/NotificationForm';
import NotificationList from '../components/NotificationList';
import { 
  FiPlus, 
  FiX, 
  FiBell, 
  FiCheckCircle, 
  FiAlertCircle, 
  FiInfo,
  FiClock,
  FiRefreshCw,
  FiDownload
} from 'react-icons/fi';
import { format } from 'date-fns';
import * as XLSX from 'xlsx';
import toast from 'react-hot-toast';

const Notifications = () => {
  const [showForm, setShowForm] = useState(false);
  const [notifications, setNotifications] = useState([]);
  const [filter, setFilter] = useState('all');
  const [loading, setLoading] = useState(true);
  const [stats, setStats] = useState({
    total: 0,
    unread: 0,
    emergency: 0,
    success: 0,
    warning: 0,
    info: 0
  });

  useEffect(() => {
    console.log('Setting up notifications listener...');
    
    const q = query(collection(db, 'notifications'), orderBy('createdAt', 'desc'));
    
    const unsubscribe = onSnapshot(q, 
      (snapshot) => {
        console.log('Notifications received:', snapshot.size);
        
        const notificationList = snapshot.docs.map(doc => {
          const data = doc.data();
          return {
            id: doc.id,
            ...data,
            createdAt: data.createdAt?.toDate ? data.createdAt.toDate() : new Date(data.createdAt || Date.now()),
          };
        });
        
        setNotifications(notificationList);
        calculateStats(notificationList);
        setLoading(false);
      },
      (error) => {
        console.error('Error fetching notifications:', error);
        toast.error('Failed to load notifications: ' + error.message);
        setLoading(false);
      }
    );

    return () => unsubscribe();
  }, []);

  const calculateStats = (notificationList) => {
    const total = notificationList.length;
    const unread = notificationList.filter(n => !n.isRead).length;
    const emergency = notificationList.filter(n => n.type === 'emergency').length;
    const success = notificationList.filter(n => n.type === 'success').length;
    const warning = notificationList.filter(n => n.type === 'warning').length;
    const info = notificationList.filter(n => n.type === 'info').length;

    setStats({ total, unread, emergency, success, warning, info });
  };

  const filteredNotifications = notifications.filter(notif => {
    if (filter === 'all') return true;
    if (filter === 'unread') return !notif.isRead;
    return notif.type === filter;
  });

  const handleRefresh = () => {
    setLoading(true);
    setTimeout(() => setLoading(false), 1000);
    toast.success('Refreshed!');
  };

  const exportToExcel = () => {
    try {
      if (filteredNotifications.length === 0) {
        toast.error('No notifications to export');
        return;
      }

      const exportData = filteredNotifications.map(notif => ({
        'ID': notif.id,
        'Title': notif.title,
        'Message': notif.message,
        'Type': notif.type,
        'Status': notif.isRead ? 'Read' : 'Unread',
        'Target': notif.userId === 'all' ? 'Everyone' : 'Specific User',
        'Created By': notif.createdBy || 'Admin',
        'Created At': notif.createdAt ? format(new Date(notif.createdAt), 'dd/MM/yyyy HH:mm') : 'N/A',
        'Icon': notif.icon || 'N/A',
        'Icon Color': notif.iconColor || 'N/A'
      }));

      const ws = XLSX.utils.json_to_sheet(exportData);
      const wb = XLSX.utils.book_new();
      XLSX.utils.book_append_sheet(wb, ws, 'Notifications');
      XLSX.writeFile(wb, `notifications_export_${format(new Date(), 'yyyyMMdd_HHmm')}.xlsx`);
      
      toast.success(`Exported ${exportData.length} notifications`);
    } catch (error) {
      console.error('Export error:', error);
      toast.error('Failed to export notifications');
    }
  };

  const getTypeIcon = (type) => {
    switch(type) {
      case 'emergency': return <FiAlertCircle className="text-red-500" />;
      case 'success': return <FiCheckCircle className="text-green-500" />;
      case 'warning': return <FiAlertCircle className="text-orange-500" />;
      default: return <FiInfo className="text-blue-500" />;
    }
  };

  return (
    <div className="space-y-6">
      {/* Header with Stats */}
      <div className="flex flex-col md:flex-row md:items-center md:justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold text-gray-800">Notifications</h1>
          <p className="text-gray-500 mt-1">
            Manage and send notifications to users
          </p>
          {notifications.length > 0 && (
            <p className="text-sm text-green-600 mt-1">
              ✓ Connected to Firebase - {notifications.length} total notifications
            </p>
          )}
        </div>
        
        <div className="flex items-center gap-3">
          <button
            onClick={handleRefresh}
            className="flex items-center gap-2 px-4 py-2 bg-white border border-gray-300 rounded-lg hover:bg-gray-50 transition"
          >
            <FiRefreshCw className={`w-4 h-4 ${loading ? 'animate-spin' : ''}`} />
            <span>Refresh</span>
          </button>
          
          <button
            onClick={exportToExcel}
            disabled={filteredNotifications.length === 0}
            className="flex items-center gap-2 px-4 py-2 bg-green-600 text-white rounded-lg hover:bg-green-700 transition disabled:opacity-50 disabled:cursor-not-allowed"
          >
            <FiDownload className="w-4 h-4" />
            <span>Export ({filteredNotifications.length})</span>
          </button>
          
          <button
            onClick={() => setShowForm(!showForm)}
            className="flex items-center gap-2 bg-red-600 hover:bg-red-700 text-white px-4 py-2 rounded-lg transition"
          >
            {showForm ? (
              <>
                <FiX className="w-5 h-5" />
                <span>Close</span>
              </>
            ) : (
              <>
                <FiPlus className="w-5 h-5" />
                <span>New</span>
              </>
            )}
          </button>
        </div>
      </div>

      {/* Stats Cards */}
      <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-6 gap-4">
        <div className="bg-white rounded-xl shadow-sm p-4">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-xs text-gray-500">Total</p>
              <p className="text-xl font-bold text-gray-800">{stats.total}</p>
            </div>
            <div className="w-10 h-10 bg-blue-100 rounded-lg flex items-center justify-center">
              <FiBell className="w-5 h-5 text-blue-600" />
            </div>
          </div>
        </div>

        <div className="bg-white rounded-xl shadow-sm p-4">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-xs text-gray-500">Unread</p>
              <p className="text-xl font-bold text-yellow-600">{stats.unread}</p>
            </div>
            <div className="w-10 h-10 bg-yellow-100 rounded-lg flex items-center justify-center">
              <FiClock className="w-5 h-5 text-yellow-600" />
            </div>
          </div>
        </div>

        <div className="bg-white rounded-xl shadow-sm p-4">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-xs text-gray-500">Emergency</p>
              <p className="text-xl font-bold text-red-600">{stats.emergency}</p>
            </div>
            <div className="w-10 h-10 bg-red-100 rounded-lg flex items-center justify-center">
              {getTypeIcon('emergency')}
            </div>
          </div>
        </div>

        <div className="bg-white rounded-xl shadow-sm p-4">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-xs text-gray-500">Success</p>
              <p className="text-xl font-bold text-green-600">{stats.success}</p>
            </div>
            <div className="w-10 h-10 bg-green-100 rounded-lg flex items-center justify-center">
              {getTypeIcon('success')}
            </div>
          </div>
        </div>

        <div className="bg-white rounded-xl shadow-sm p-4">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-xs text-gray-500">Warning</p>
              <p className="text-xl font-bold text-orange-600">{stats.warning}</p>
            </div>
            <div className="w-10 h-10 bg-orange-100 rounded-lg flex items-center justify-center">
              {getTypeIcon('warning')}
            </div>
          </div>
        </div>

        <div className="bg-white rounded-xl shadow-sm p-4">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-xs text-gray-500">Info</p>
              <p className="text-xl font-bold text-blue-600">{stats.info}</p>
            </div>
            <div className="w-10 h-10 bg-blue-100 rounded-lg flex items-center justify-center">
              {getTypeIcon('info')}
            </div>
          </div>
        </div>
      </div>

      {/* Notification Form */}
      {showForm && (
        <NotificationForm onClose={() => setShowForm(false)} />
      )}

      {/* Filters */}
      <div className="bg-white rounded-xl shadow-sm p-4">
        <div className="flex items-center gap-4 overflow-x-auto pb-2">
          <button
            onClick={() => setFilter('all')}
            className={`px-4 py-2 rounded-lg text-sm font-medium whitespace-nowrap transition ${
              filter === 'all' 
                ? 'bg-red-600 text-white' 
                : 'bg-gray-100 text-gray-600 hover:bg-gray-200'
            }`}
          >
            All ({stats.total})
          </button>
          <button
            onClick={() => setFilter('unread')}
            className={`px-4 py-2 rounded-lg text-sm font-medium whitespace-nowrap transition ${
              filter === 'unread' 
                ? 'bg-yellow-600 text-white' 
                : 'bg-gray-100 text-gray-600 hover:bg-gray-200'
            }`}
          >
            Unread ({stats.unread})
          </button>
          <button
            onClick={() => setFilter('emergency')}
            className={`px-4 py-2 rounded-lg text-sm font-medium whitespace-nowrap transition ${
              filter === 'emergency' 
                ? 'bg-red-600 text-white' 
                : 'bg-gray-100 text-gray-600 hover:bg-gray-200'
            }`}
          >
            Emergency ({stats.emergency})
          </button>
          <button
            onClick={() => setFilter('success')}
            className={`px-4 py-2 rounded-lg text-sm font-medium whitespace-nowrap transition ${
              filter === 'success' 
                ? 'bg-green-600 text-white' 
                : 'bg-gray-100 text-gray-600 hover:bg-gray-200'
            }`}
          >
            Success ({stats.success})
          </button>
          <button
            onClick={() => setFilter('warning')}
            className={`px-4 py-2 rounded-lg text-sm font-medium whitespace-nowrap transition ${
              filter === 'warning' 
                ? 'bg-orange-600 text-white' 
                : 'bg-gray-100 text-gray-600 hover:bg-gray-200'
            }`}
          >
            Warning ({stats.warning})
          </button>
          <button
            onClick={() => setFilter('info')}
            className={`px-4 py-2 rounded-lg text-sm font-medium whitespace-nowrap transition ${
              filter === 'info' 
                ? 'bg-blue-600 text-white' 
                : 'bg-gray-100 text-gray-600 hover:bg-gray-200'
            }`}
          >
            Info ({stats.info})
          </button>
        </div>

        {/* Results count */}
        <div className="mt-4 pt-4 border-t border-gray-100 flex justify-between items-center">
          <p className="text-sm text-gray-600">
            Showing <span className="font-medium">{filteredNotifications.length}</span> of <span className="font-medium">{stats.total}</span> notifications
          </p>
          {filter !== 'all' && (
            <button
              onClick={() => setFilter('all')}
              className="text-sm text-red-600 hover:text-red-700"
            >
              Clear filter
            </button>
          )}
        </div>
      </div>

      {/* Notifications List */}
      <NotificationList 
        notifications={filteredNotifications} 
        loading={loading}
        onRefresh={handleRefresh}
      />
    </div>
  );
};

export default Notifications;