// src/components/NotificationForm.jsx
import React, { useState, useEffect } from 'react';
import { collection, addDoc, Timestamp, getDocs } from 'firebase/firestore';
import { db, auth } from '../firebase/config';
import toast from 'react-hot-toast';
import { 
  FiSend, 
  FiUsers, 
  FiUser,
  FiAlertCircle,
  FiCheckCircle,
  FiInfo,
  FiAlertTriangle
} from 'react-icons/fi';

const NotificationForm = ({ onClose }) => {
  const [loading, setLoading] = useState(false);
  const [users, setUsers] = useState([]);
  const [formData, setFormData] = useState({
    title: '',
    message: '',
    type: 'info',
    userId: 'all', // 'all' for broadcast, specific user ID for personal
  });

  useEffect(() => {
    fetchUsers();
  }, []);

  const fetchUsers = async () => {
    try {
      const usersSnapshot = await getDocs(collection(db, 'users'));
      const userList = usersSnapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data()
      }));
      setUsers(userList);
    } catch (error) {
      console.error('Error fetching users:', error);
      toast.error('Failed to load users');
    }
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    
    if (!formData.title.trim() || !formData.message.trim()) {
      toast.error('Please fill in all fields');
      return;
    }

    setLoading(true);
    
    try {
      const notificationData = {
        title: formData.title.trim(),
        message: formData.message.trim(),
        type: formData.type,
        icon: getIconForType(formData.type),
        iconColor: getIconColorForType(formData.type),
        userId: formData.userId,
        createdAt: Timestamp.now(),
        isRead: false,
        createdBy: auth.currentUser?.email || 'Admin',
        createdByName: auth.currentUser?.displayName || 'Administrator',
        targetAudience: formData.userId === 'all' ? 'Everyone' : 'Specific User',
        // Add metadata for tracking
        sentAt: new Date().toISOString(),
        readBy: [] // Array to track who has read it (for broadcast)
      };

      // If sending to all users, we'll create one notification with userId='all'
      // The Flutter app will query for userId='all' OR their specific userId
      await addDoc(collection(db, 'notifications'), notificationData);
      
      toast.success(
        formData.userId === 'all' 
          ? 'Broadcast notification sent to all users!' 
          : 'Personal notification sent successfully!'
      );
      
      onClose();
    } catch (error) {
      console.error('Error sending notification:', error);
      toast.error('Error sending notification: ' + error.message);
    } finally {
      setLoading(false);
    }
  };

  const getIconForType = (type) => {
    switch(type) {
      case 'emergency': return 'emergency';
      case 'success': return 'check_circle';
      case 'warning': return 'warning';
      default: return 'info';
    }
  };

  const getIconColorForType = (type) => {
    switch(type) {
      case 'emergency': return '#E53935'; // Red
      case 'success': return '#43A047'; // Green
      case 'warning': return '#FF9800'; // Orange
      default: return '#1976D2'; // Blue
    }
  };

  const getTypeIcon = (type) => {
    switch(type) {
      case 'emergency': return <FiAlertCircle className="text-red-500" />;
      case 'success': return <FiCheckCircle className="text-green-500" />;
      case 'warning': return <FiAlertTriangle className="text-orange-500" />;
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

  return (
    <div className="bg-white rounded-xl shadow-lg p-6 border border-gray-200">
      <h2 className="text-lg font-semibold text-gray-800 mb-4 flex items-center gap-2">
        <FiSend className="text-red-500" />
        Send New Notification
      </h2>
      
      <form onSubmit={handleSubmit} className="space-y-4">
        {/* Title */}
        <div>
          <label className="block text-sm font-medium text-gray-700 mb-2">
            Title <span className="text-red-500">*</span>
          </label>
          <input
            type="text"
            value={formData.title}
            onChange={(e) => setFormData({...formData, title: e.target.value})}
            className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
            placeholder="e.g., Emergency Alert, System Update, etc."
            required
          />
        </div>

        {/* Message */}
        <div>
          <label className="block text-sm font-medium text-gray-700 mb-2">
            Message <span className="text-red-500">*</span>
          </label>
          <textarea
            value={formData.message}
            onChange={(e) => setFormData({...formData, message: e.target.value})}
            rows="3"
            className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
            placeholder="Enter your notification message..."
            required
          />
        </div>

        {/* Type Selection */}
        <div>
          <label className="block text-sm font-medium text-gray-700 mb-2">
            Notification Type
          </label>
          <div className="grid grid-cols-2 md:grid-cols-4 gap-2">
            {[
              { value: 'info', label: 'Info', icon: <FiInfo />, color: 'blue' },
              { value: 'success', label: 'Success', icon: <FiCheckCircle />, color: 'green' },
              { value: 'warning', label: 'Warning', icon: <FiAlertTriangle />, color: 'orange' },
              { value: 'emergency', label: 'Emergency', icon: <FiAlertCircle />, color: 'red' }
            ].map((type) => (
              <button
                key={type.value}
                type="button"
                onClick={() => setFormData({...formData, type: type.value})}
                className={`
                  flex items-center justify-center gap-2 px-3 py-2 rounded-lg text-sm font-medium transition
                  ${formData.type === type.value 
                    ? `bg-${type.color}-600 text-white` 
                    : `bg-${type.color}-50 text-${type.color}-700 hover:bg-${type.color}-100`
                  }
                `}
              >
                {type.icon}
                <span>{type.label}</span>
              </button>
            ))}
          </div>
        </div>

        {/* Target Audience */}
        <div>
          <label className="block text-sm font-medium text-gray-700 mb-2">
            Send To
          </label>
          <div className="flex flex-col gap-3">
            <div className="flex items-center gap-4">
              <button
                type="button"
                onClick={() => setFormData({...formData, userId: 'all'})}
                className={`flex items-center gap-2 px-4 py-2 rounded-lg text-sm font-medium transition flex-1 ${
                  formData.userId === 'all'
                    ? 'bg-red-600 text-white'
                    : 'bg-gray-100 text-gray-600 hover:bg-gray-200'
                }`}
              >
                <FiUsers className="w-4 h-4" />
                <span>All Users (Broadcast)</span>
              </button>
              
              <button
                type="button"
                onClick={() => setFormData({...formData, userId: ''})}
                className={`flex items-center gap-2 px-4 py-2 rounded-lg text-sm font-medium transition flex-1 ${
                  formData.userId !== 'all'
                    ? 'bg-red-600 text-white'
                    : 'bg-gray-100 text-gray-600 hover:bg-gray-200'
                }`}
              >
                <FiUser className="w-4 h-4" />
                <span>Specific User</span>
              </button>
            </div>

            {/* User Selection Dropdown */}
            {formData.userId !== 'all' && (
              <div className="mt-2">
                <select
                  value={formData.userId}
                  onChange={(e) => setFormData({...formData, userId: e.target.value})}
                  className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
                  required
                >
                  <option value="">Select a user...</option>
                  {users.map((user) => (
                    <option key={user.id} value={user.id}>
                      {user.name || user.email} {user.phone ? `- ${user.phone}` : ''}
                    </option>
                  ))}
                </select>
                <p className="text-xs text-gray-500 mt-1">
                  Selected: {users.find(u => u.id === formData.userId)?.name || 'None'}
                </p>
              </div>
            )}
          </div>
        </div>

        {/* Preview */}
        <div className="mt-6">
          <h3 className="text-sm font-medium text-gray-700 mb-3">Preview</h3>
          <div className={`p-4 rounded-lg ${getTypeBgColor(formData.type)} border border-${formData.type === 'emergency' ? 'red' : formData.type === 'success' ? 'green' : formData.type === 'warning' ? 'orange' : 'blue'}-200`}>
            <div className="flex items-start gap-3">
              <div className={`p-2 rounded-full bg-white shadow-sm`}>
                {getTypeIcon(formData.type)}
              </div>
              <div className="flex-1">
                <div className="flex items-center justify-between">
                  <h4 className="font-semibold text-gray-800">
                    {formData.title || 'Notification Title'}
                  </h4>
                  <span className={`text-xs px-2 py-1 rounded-full ${getTypeColor(formData.type)}`}>
                    {formData.type.toUpperCase()}
                  </span>
                </div>
                <p className="text-sm text-gray-600 mt-1">
                  {formData.message || 'Your message will appear here'}
                </p>
                <p className="text-xs text-gray-400 mt-2">
                  To: {formData.userId === 'all' ? 'All Users' : 'Specific User'} • Just now
                </p>
              </div>
            </div>
          </div>
        </div>

        {/* Form Actions */}
        <div className="flex gap-3 pt-4 border-t border-gray-200">
          <button
            type="submit"
            disabled={loading || (formData.userId !== 'all' && !formData.userId)}
            className="flex-1 bg-red-600 hover:bg-red-700 text-white font-medium py-2 px-4 rounded-lg transition flex items-center justify-center gap-2 disabled:opacity-50 disabled:cursor-not-allowed"
          >
            {loading ? (
              <>
                <div className="w-5 h-5 border-2 border-white border-t-transparent rounded-full animate-spin"></div>
                <span>Sending...</span>
              </>
            ) : (
              <>
                <FiSend className="w-4 h-4" />
                <span>Send Notification</span>
              </>
            )}
          </button>
          <button
            type="button"
            onClick={onClose}
            className="px-4 py-2 border border-gray-300 rounded-lg text-gray-600 hover:bg-gray-50 transition"
          >
            Cancel
          </button>
        </div>

        {/* Info Message */}
        <p className="text-xs text-gray-400 text-center">
          {formData.userId === 'all' 
            ? '📢 This notification will be sent to ALL registered users'
            : '👤 This notification will be sent to a specific user only'
          }
        </p>
      </form>
    </div>
  );
};

export default NotificationForm;