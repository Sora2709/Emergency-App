// src/pages/Users.jsx
import React, { useState, useEffect } from 'react';
import { collection, query, orderBy, onSnapshot, getDocs, where } from 'firebase/firestore';
import { db } from '../firebase/config';
import UsersList from '../components/UsersList';
import { 
  FiSearch, 
  FiFilter, 
  FiDownload, 
  FiRefreshCw,
  FiUsers,
  FiActivity,
  FiUserCheck,
  FiUserX,
  FiUserPlus,
  FiAlertCircle
} from 'react-icons/fi';
import { format, subDays, startOfMonth } from 'date-fns';
import * as XLSX from 'xlsx';
import toast from 'react-hot-toast';

const Users = () => {
  const [users, setUsers] = useState([]);
  const [filteredUsers, setFilteredUsers] = useState([]);
  const [loading, setLoading] = useState(true);
  const [searchTerm, setSearchTerm] = useState('');
  const [filterStatus, setFilterStatus] = useState('all');
  const [filterDate, setFilterDate] = useState('all');
  const [error, setError] = useState(null);
  const [stats, setStats] = useState({
    total: 0,
    active: 0,
    inactive: 0,
    newThisMonth: 0,
    withEmergencyContacts: 0,
    withHealthInfo: 0
  });

  useEffect(() => {
    console.log('Setting up real-time listener for users...');
    
    // Use a simpler query first - no orderBy to avoid index issues
    const usersCollection = collection(db, 'users');
    
    const unsubscribe = onSnapshot(usersCollection, 
      // Success callback
      (snapshot) => {
        console.log('Snapshot received! Size:', snapshot.size);
        console.log('Snapshot empty?', snapshot.empty);
        
        if (snapshot.empty) {
          console.log('No users found in database');
          setUsers([]);
          setFilteredUsers([]);
          setError('No users found in database');
          calculateStats([]);
          setLoading(false);
          return;
        }
        
        const userList = snapshot.docs.map(doc => {
          const data = doc.data();
          
          // Handle createdAt safely - it might be missing
          let createdAt = new Date();
          if (data.createdAt) {
            try {
              createdAt = data.createdAt?.toDate ? data.createdAt.toDate() : new Date(data.createdAt);
            } catch (e) {
              console.warn('Error parsing createdAt for user', doc.id, e);
            }
          }
          
          // Handle lastActive safely
          let lastActive = null;
          if (data.lastActive) {
            try {
              lastActive = data.lastActive?.toDate ? data.lastActive.toDate() : new Date(data.lastActive);
            } catch (e) {
              console.warn('Error parsing lastActive for user', doc.id, e);
            }
          }
          
          // Handle updatedAt safely
          let updatedAt = null;
          if (data.updatedAt) {
            try {
              updatedAt = data.updatedAt?.toDate ? data.updatedAt.toDate() : new Date(data.updatedAt);
            } catch (e) {
              console.warn('Error parsing updatedAt for user', doc.id, e);
            }
          }
          
          return {
            id: doc.id,
            ...data,
            createdAt,
            lastActive,
            updatedAt
          };
        });
        
        console.log('Processed users:', userList.length);
        setUsers(userList);
        calculateStats(userList);
        applyFilters(userList, searchTerm, filterStatus, filterDate);
        setError(null);
        setLoading(false);
      },
      // Error callback
      (error) => {
        console.error('Error in snapshot listener:', error);
        console.error('Error code:', error.code);
        console.error('Error message:', error.message);
        setError(`Failed to load users: ${error.message}`);
        toast.error(`Failed to load users: ${error.message}`);
        setLoading(false);
      }
    );

    return () => {
      console.log('Cleaning up listener');
      unsubscribe();
    };
  }, []);

  useEffect(() => {
    applyFilters(users, searchTerm, filterStatus, filterDate);
  }, [searchTerm, filterStatus, filterDate, users]);

  const calculateStats = (userList) => {
    console.log('Calculating stats for', userList.length, 'users');
    
    const now = new Date();
    const firstDayOfMonth = startOfMonth(now);
    
    const active = userList.filter(u => u.isActive !== false).length;
    const inactive = userList.filter(u => u.isActive === false).length;
    const newThisMonth = userList.filter(u => {
      return u.createdAt >= firstDayOfMonth;
    }).length;
    
    const withEmergencyContacts = userList.filter(u => 
      u.emergencyContacts && Array.isArray(u.emergencyContacts) && u.emergencyContacts.length > 0
    ).length;
    
    const withHealthInfo = userList.filter(u => 
      u.healthInfo && Object.keys(u.healthInfo).length > 0
    ).length;

    const newStats = {
      total: userList.length,
      active,
      inactive,
      newThisMonth,
      withEmergencyContacts,
      withHealthInfo
    };
    
    console.log('Stats calculated:', newStats);
    setStats(newStats);
  };

  const applyFilters = (userList, search, status, date) => {
    console.log('Applying filters:', { search, status, date });
    let filtered = [...userList];

    // Apply search filter
    if (search && search.trim() !== '') {
      const searchLower = search.toLowerCase().trim();
      filtered = filtered.filter(user => 
        (user.name && user.name.toLowerCase().includes(searchLower)) ||
        (user.email && user.email.toLowerCase().includes(searchLower)) ||
        (user.phone && user.phone.includes(search)) ||
        (user.id && user.id.toLowerCase().includes(searchLower))
      );
    }

    // Apply status filter
    if (status === 'active') {
      filtered = filtered.filter(user => user.isActive !== false);
    } else if (status === 'inactive') {
      filtered = filtered.filter(user => user.isActive === false);
    }

    // Apply date filter
    if (date !== 'all') {
      const now = new Date();
      let startDate = new Date();
      
      switch(date) {
        case 'today':
          startDate.setHours(0, 0, 0, 0);
          break;
        case 'week':
          startDate = subDays(now, 7);
          break;
        case 'month':
          startDate = subDays(now, 30);
          break;
        case 'quarter':
          startDate = subDays(now, 90);
          break;
      }
      
      filtered = filtered.filter(user => {
        return user.createdAt >= startDate;
      });
    }

    console.log('Filtered users count:', filtered.length);
    setFilteredUsers(filtered);
  };

  const exportToExcel = () => {
    try {
      if (filteredUsers.length === 0) {
        toast.error('No users to export');
        return;
      }

      const exportData = filteredUsers.map(user => ({
        'User ID': user.id,
        'Name': user.name || 'N/A',
        'Email': user.email || 'N/A',
        'Phone': user.phone || 'N/A',
        'Status': user.isActive !== false ? 'Active' : 'Inactive',
        'Member Since': user.createdAt ? format(new Date(user.createdAt), 'dd/MM/yyyy') : 'N/A',
        'Last Active': user.lastActive ? format(new Date(user.lastActive), 'dd/MM/yyyy HH:mm') : 'N/A',
        'Emergency Contacts': user.emergencyContacts?.length || 0,
        'Has Health Info': user.healthInfo && Object.keys(user.healthInfo).length > 0 ? 'Yes' : 'No',
        'Blood Type': user.healthInfo?.bloodType || 'N/A',
        'Allergies': user.healthInfo?.allergies || 'None',
        'Medical Conditions': user.healthInfo?.conditions || 'None',
        'Medications': user.healthInfo?.medications || 'None'
      }));

      const ws = XLSX.utils.json_to_sheet(exportData);
      const wb = XLSX.utils.book_new();
      XLSX.utils.book_append_sheet(wb, ws, 'Users');
      XLSX.writeFile(wb, `users_export_${format(new Date(), 'yyyyMMdd_HHmm')}.xlsx`);
      
      toast.success(`Exported ${exportData.length} users successfully!`);
    } catch (error) {
      console.error('Export error:', error);
      toast.error('Failed to export users: ' + error.message);
    }
  };

  const refreshData = () => {
    setLoading(true);
    setError(null);
    
    // Force a manual query
    const fetchUsers = async () => {
      try {
        const snapshot = await getDocs(collection(db, 'users'));
        console.log('Manual refresh - users found:', snapshot.size);
        
        if (snapshot.empty) {
          setUsers([]);
          setFilteredUsers([]);
          calculateStats([]);
          setError('No users found in database');
          toast.error('No users found in database');
        } else {
          const userList = snapshot.docs.map(doc => {
            const data = doc.data();
            return {
              id: doc.id,
              ...data,
              createdAt: data.createdAt?.toDate ? data.createdAt.toDate() : new Date(data.createdAt || Date.now()),
            };
          });
          
          setUsers(userList);
          calculateStats(userList);
          applyFilters(userList, searchTerm, filterStatus, filterDate);
          toast.success(`Found ${snapshot.size} users`);
        }
      } catch (error) {
        console.error('Refresh error:', error);
        setError('Error refreshing data: ' + error.message);
        toast.error('Error refreshing data: ' + error.message);
      } finally {
        setTimeout(() => setLoading(false), 1000);
      }
    };
    
    fetchUsers();
  };

  // Show error state
  if (error && !loading && users.length === 0) {
    return (
      <div className="space-y-6">
        <div className="flex flex-col md:flex-row md:items-center md:justify-between gap-4">
          <div>
            <h1 className="text-2xl font-bold text-gray-800">Users</h1>
            <p className="text-gray-500 mt-1">Manage and monitor registered users</p>
          </div>
          
          <button
            onClick={refreshData}
            className="flex items-center gap-2 px-4 py-2 bg-white border border-gray-300 rounded-lg hover:bg-gray-50 transition"
          >
            <FiRefreshCw className="w-4 h-4" />
            <span>Retry</span>
          </button>
        </div>

        <div className="bg-white rounded-xl shadow-sm p-12 text-center">
          <div className="w-20 h-20 bg-red-100 rounded-full flex items-center justify-center mx-auto mb-4">
            <FiAlertCircle className="w-10 h-10 text-red-500" />
          </div>
          <h3 className="text-lg font-medium text-gray-800 mb-2">Error Loading Users</h3>
          <p className="text-gray-500 mb-4">{error}</p>
          <button
            onClick={refreshData}
            className="px-6 py-2 bg-red-600 text-white rounded-lg hover:bg-red-700 transition"
          >
            Try Again
          </button>
        </div>
      </div>
    );
  }

  return (
    <div className="space-y-6">
      {/* Header with Stats */}
      <div className="flex flex-col md:flex-row md:items-center md:justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold text-gray-800">Users</h1>
          <p className="text-gray-500 mt-1">Manage and monitor registered users</p>
          {users.length > 0 && (
            <p className="text-sm text-green-600 mt-1">
              ✓ Connected to Firebase - {users.length} total users
            </p>
          )}
        </div>
        
        <div className="flex items-center gap-3">
          <button
            onClick={refreshData}
            disabled={loading}
            className="flex items-center gap-2 px-4 py-2 bg-white border border-gray-300 rounded-lg hover:bg-gray-50 transition disabled:opacity-50"
          >
            <FiRefreshCw className={`w-4 h-4 ${loading ? 'animate-spin' : ''}`} />
            <span>{loading ? 'Loading...' : 'Refresh'}</span>
          </button>
          <button
            onClick={exportToExcel}
            disabled={filteredUsers.length === 0 || loading}
            className="flex items-center gap-2 px-4 py-2 bg-green-600 text-white rounded-lg hover:bg-green-700 transition disabled:opacity-50 disabled:cursor-not-allowed"
          >
            <FiDownload className="w-4 h-4" />
            <span>Export ({filteredUsers.length})</span>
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
              <FiUsers className="w-5 h-5 text-blue-600" />
            </div>
          </div>
        </div>

        <div className="bg-white rounded-xl shadow-sm p-4">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-xs text-gray-500">Active</p>
              <p className="text-xl font-bold text-green-600">{stats.active}</p>
            </div>
            <div className="w-10 h-10 bg-green-100 rounded-lg flex items-center justify-center">
              <FiUserCheck className="w-5 h-5 text-green-600" />
            </div>
          </div>
        </div>

        <div className="bg-white rounded-xl shadow-sm p-4">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-xs text-gray-500">Inactive</p>
              <p className="text-xl font-bold text-gray-600">{stats.inactive}</p>
            </div>
            <div className="w-10 h-10 bg-gray-100 rounded-lg flex items-center justify-center">
              <FiUserX className="w-5 h-5 text-gray-600" />
            </div>
          </div>
        </div>

        <div className="bg-white rounded-xl shadow-sm p-4">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-xs text-gray-500">New This Month</p>
              <p className="text-xl font-bold text-purple-600">{stats.newThisMonth}</p>
            </div>
            <div className="w-10 h-10 bg-purple-100 rounded-lg flex items-center justify-center">
              <FiUserPlus className="w-5 h-5 text-purple-600" />
            </div>
          </div>
        </div>

        <div className="bg-white rounded-xl shadow-sm p-4">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-xs text-gray-500">Has Emergency</p>
              <p className="text-xl font-bold text-orange-600">{stats.withEmergencyContacts}</p>
            </div>
            <div className="w-10 h-10 bg-orange-100 rounded-lg flex items-center justify-center">
              <FiActivity className="w-5 h-5 text-orange-600" />
            </div>
          </div>
        </div>

        <div className="bg-white rounded-xl shadow-sm p-4">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-xs text-gray-500">Has Health Info</p>
              <p className="text-xl font-bold text-red-600">{stats.withHealthInfo}</p>
            </div>
            <div className="w-10 h-10 bg-red-100 rounded-lg flex items-center justify-center">
              <FiActivity className="w-5 h-5 text-red-600" />
            </div>
          </div>
        </div>
      </div>

      {/* Filters */}
      <div className="bg-white rounded-xl shadow-sm p-4">
        <div className="flex flex-col md:flex-row gap-4">
          {/* Search */}
          <div className="flex-1 relative">
            <FiSearch className="absolute left-3 top-1/2 transform -translate-y-1/2 text-gray-400" />
            <input
              type="text"
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              placeholder="Search by name, email, phone, or ID..."
              className="w-full pl-10 pr-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
            />
          </div>

          {/* Status Filter */}
          <div className="flex items-center gap-2">
            <FiFilter className="text-gray-400" />
            <select
              value={filterStatus}
              onChange={(e) => setFilterStatus(e.target.value)}
              className="px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
            >
              <option value="all">All Status</option>
              <option value="active">Active Only</option>
              <option value="inactive">Inactive Only</option>
            </select>
          </div>

          {/* Date Filter */}
          <div className="flex items-center gap-2">
            <select
              value={filterDate}
              onChange={(e) => setFilterDate(e.target.value)}
              className="px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
            >
              <option value="all">All Time</option>
              <option value="today">Today</option>
              <option value="week">Last 7 Days</option>
              <option value="month">Last 30 Days</option>
              <option value="quarter">Last 90 Days</option>
            </select>
          </div>

          {/* Results count */}
          <div className="flex items-center px-4 py-2 bg-gray-100 rounded-lg">
            <span className="text-sm font-medium text-gray-600">
              {filteredUsers.length} {filteredUsers.length === 1 ? 'user' : 'users'}
            </span>
          </div>
        </div>
      </div>

      {/* Users List */}
      <UsersList 
        users={filteredUsers} 
        loading={loading} 
        onRefresh={refreshData}
      />
    </div>
  );
};

export default Users;