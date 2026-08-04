// src/components/NotificationList.jsx
import React, { useState } from 'react';
import { deleteDoc, doc, updateDoc } from 'firebase/firestore';
import { db } from '../firebase/config';
import toast from 'react-hot-toast';
import { 
  FiTrash2, 
  FiCheckCircle, 
  FiAlertCircle, 
  FiInfo,
  FiClock,
  FiEye,
  FiEyeOff,
  FiUsers,
  FiUser,
  FiSend,
  FiMail
} from 'react-icons/fi';
import { formatDistanceToNow, format } from 'date-fns';

const NotificationList = ({ notifications, loading }) => {
  const [expandedId, setExpandedId] = useState(null);

  const handleDelete = async (id) => {
    if (window.confirm('Are you sure you want to delete this notification?')) {
      try {
        await deleteDoc(doc(db, 'notifications', id));
        toast.success('Notification deleted');
      } catch (error) {
        console.error('Error deleting notification:', error);
        toast.error('Error deleting notification');
      }
    }
  };

  const handleToggleRead = async (id, isRead) => {
    try {
      await updateDoc(doc(db, 'notifications', id), {
        isRead: !isRead
      });
    } catch (error) {
      console.error('Error updating notification:', error);
      toast.error('Error updating notification');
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

  const getTypeColor = (type) => {
    switch(type) {
      case 'emergency': return 'bg-red-100 text-red-800 border-red-200';
      case 'success': return 'bg-green-100 text-green-800 border-green-200';
      case 'warning': return 'bg-orange-100 text-orange-800 border-orange-200';
      default: return 'bg-blue-100 text-blue-800 border-blue-200';
    }
  };

  const getTypeBgColor = (type) => {
    switch(type) {
      case 'emergency': return 'bg-red-50';
      case 'success': return 'bg-green-50';
      case 'warning': return 'bg-orange-50';
      default: return 'bg-blue-50';
    }
  };

  if (loading) {
    return (
      <div className="bg-white rounded-xl shadow-sm p-12">
        <div className="flex flex-col items-center justify-center">
          <div className="w-12 h-12 border-4 border-red-600 border-t-transparent rounded-full animate-spin mb-4"></div>
          <p className="text-gray-600">Loading notifications...</p>
        </div>
      </div>
    );
  }

  if (notifications.length === 0) {
    return (
      <div className="bg-white rounded-xl shadow-sm p-12 text-center">
        <div className="w-20 h-20 bg-gray-100 rounded-full flex items-center justify-center mx-auto mb-4">
          <FiMail className="w-10 h-10 text-gray-400" />
        </div>
        <h3 className="text-lg font-medium text-gray-800 mb-2">No notifications</h3>
        <p className="text-gray-500">There are no notifications to display</p>
        <button
          onClick={() => window.location.reload()}
          className="mt-4 px-4 py-2 bg-red-600 text-white rounded-lg hover:bg-red-700 transition text-sm"
        >
          Refresh
        </button>
      </div>
    );
  }

  return (
    <div className="space-y-4">
      {notifications.map((notification) => (
        <div
          key={notification.id}
          className={`bg-white rounded-xl shadow-sm overflow-hidden transition hover:shadow-md ${
            !notification.isRead ? 'border-l-4 border-yellow-400' : ''
          }`}
        >
          {/* Main Row */}
          <div className="p-6">
            <div className="flex items-start gap-4">
              {/* Icon */}
              <div className={`p-3 rounded-full ${getTypeBgColor(notification.type)}`}>
                {getTypeIcon(notification.type)}
              </div>

              {/* Content */}
              <div className="flex-1">
                <div className="flex items-start justify-between">
                  <div>
                    <h3 className="font-semibold text-gray-800 flex items-center gap-2">
                      {notification.title}
                      {!notification.isRead && (
                        <span className="px-2 py-0.5 bg-yellow-100 text-yellow-800 text-xs rounded-full">
                          New
                        </span>
                      )}
                    </h3>
                    <p className="text-sm text-gray-600 mt-1 line-clamp-2">
                      {notification.message}
                    </p>
                  </div>
                  
                  <div className="flex items-center gap-2 ml-4">
                    <span className={`px-2 py-1 rounded-full text-xs font-medium ${getTypeColor(notification.type)}`}>
                      {notification.type}
                    </span>
                  </div>
                </div>

                {/* Metadata */}
                <div className="flex flex-wrap items-center gap-4 mt-3 text-xs text-gray-500">
                  <div className="flex items-center gap-1">
                    <FiClock className="w-3 h-3" />
                    <span>
                      {notification.createdAt?.toDate 
                        ? formatDistanceToNow(notification.createdAt.toDate(), { addSuffix: true })
                        : 'Unknown'
                      }
                    </span>
                  </div>
                  
                  <div className="flex items-center gap-1">
                    {notification.userId === 'all' ? (
                      <>
                        <FiUsers className="w-3 h-3" />
                        <span>Broadcast to all users</span>
                      </>
                    ) : (
                      <>
                        <FiUser className="w-3 h-3" />
                        <span>Personal notification</span>
                      </>
                    )}
                  </div>
                  
                  <div className="flex items-center gap-1">
                    <FiSend className="w-3 h-3" />
                    <span>By: {notification.createdByName || notification.createdBy || 'Admin'}</span>
                  </div>
                </div>

                {/* Read Status */}
                <div className="flex items-center gap-4 mt-3">
                  <button
                    onClick={() => handleToggleRead(notification.id, notification.isRead)}
                    className={`flex items-center gap-1 px-2 py-1 rounded-full text-xs font-medium transition ${
                      notification.isRead 
                        ? 'bg-gray-100 text-gray-600 hover:bg-gray-200' 
                        : 'bg-yellow-100 text-yellow-800 hover:bg-yellow-200'
                    }`}
                  >
                    {notification.isRead ? (
                      <>
                        <FiEyeOff className="w-3 h-3" />
                        <span>Mark as unread</span>
                      </>
                    ) : (
                      <>
                        <FiEye className="w-3 h-3" />
                        <span>Mark as read</span>
                      </>
                    )}
                  </button>

                  <button
                    onClick={() => setExpandedId(expandedId === notification.id ? null : notification.id)}
                    className="text-xs text-red-600 hover:text-red-700"
                  >
                    {expandedId === notification.id ? 'Show less' : 'Show details'}
                  </button>
                </div>

                {/* Expanded Details */}
                {expandedId === notification.id && (
                  <div className="mt-4 pt-4 border-t border-gray-100">
                    <div className="grid grid-cols-2 gap-4 text-sm">
                      <div>
                        <p className="text-gray-500 text-xs">Notification ID</p>
                        <p className="font-mono text-xs text-gray-800 break-all">{notification.id}</p>
                      </div>
                      <div>
                        <p className="text-gray-500 text-xs">Created At</p>
                        <p className="text-xs text-gray-800">
                          {notification.createdAt?.toDate 
                            ? format(notification.createdAt.toDate(), 'dd MMM yyyy HH:mm:ss')
                            : 'Unknown'
                          }
                        </p>
                      </div>
                      <div>
                        <p className="text-gray-500 text-xs">Target</p>
                        <p className="text-xs text-gray-800">
                          {notification.userId === 'all' ? 'All Users' : `User: ${notification.userId}`}
                        </p>
                      </div>
                      <div>
                        <p className="text-gray-500 text-xs">Icon Color</p>
                        <div className="flex items-center gap-2">
                          <div 
                            className="w-4 h-4 rounded-full" 
                            style={{ backgroundColor: notification.iconColor || '#1976D2' }}
                          />
                          <span className="text-xs text-gray-800">{notification.iconColor || '#1976D2'}</span>
                        </div>
                      </div>
                    </div>
                  </div>
                )}
              </div>

              {/* Actions */}
              <div className="flex flex-col gap-2">
                <button
                  onClick={() => handleDelete(notification.id)}
                  className="p-2 text-red-600 hover:bg-red-50 rounded-lg transition"
                  title="Delete"
                >
                  <FiTrash2 className="w-4 h-4" />
                </button>
              </div>
            </div>
          </div>
        </div>
      ))}
    </div>
  );
};

export default NotificationList;