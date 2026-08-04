// src/components/UsersList.jsx
import React, { useState } from 'react';
import { doc, updateDoc } from 'firebase/firestore';
import { db } from '../firebase/config';
import toast from 'react-hot-toast';
import { 
  FiUser, 
  FiMail, 
  FiPhone, 
  FiCalendar,
  FiEye,
  FiEyeOff,
  FiHeart,
  FiActivity,
  FiDroplet,
  FiAlertCircle,
  FiInfo,
  FiPhoneCall,
  FiX
} from 'react-icons/fi';
import { format, formatDistanceToNow } from 'date-fns';

const UsersList = ({ users, loading }) => {
  const [selectedUser, setSelectedUser] = useState(null);
  const [expandedUserId, setExpandedUserId] = useState(null);

  const handleToggleStatus = async (userId, currentStatus) => {
    try {
      await updateDoc(doc(db, 'users', userId), {
        isActive: !currentStatus,
        updatedAt: new Date()
      });
      toast.success(`User ${!currentStatus ? 'activated' : 'deactivated'}`);
    } catch (error) {
      console.error('Error updating user status:', error);
      toast.error('Error updating user status');
    }
  };

  const getInitials = (name) => {
    if (!name) return 'U';
    return name
      .split(' ')
      .map(word => word[0])
      .join('')
      .toUpperCase()
      .slice(0, 2);
  };

  const getStatusColor = (isActive) => {
    return isActive !== false 
      ? 'bg-green-100 text-green-800 border-green-200' 
      : 'bg-gray-100 text-gray-600 border-gray-200';
  };

  const getHealthInfoSummary = (healthInfo) => {
    if (!healthInfo || Object.keys(healthInfo).length === 0) {
      return { icon: FiInfo, text: 'No health info', color: 'text-gray-400' };
    }
    
    const info = [];
    if (healthInfo.bloodType) info.push(`${healthInfo.bloodType}`);
    if (healthInfo.allergies && healthInfo.allergies !== 'None') info.push('Has allergies');
    if (healthInfo.conditions && healthInfo.conditions !== 'None') info.push('Has conditions');
    
    return {
      icon: FiActivity,
      text: info.length > 0 ? info.join(' • ') : 'Basic info',
      color: 'text-blue-600'
    };
  };

  const formatDate = (date) => {
    if (!date) return 'Unknown';
    try {
      return formatDistanceToNow(new Date(date), { addSuffix: true });
    } catch {
      return 'Unknown';
    }
  };

  if (loading) {
    return (
      <div className="bg-white rounded-xl shadow-sm p-12">
        <div className="flex flex-col items-center justify-center">
          <div className="w-12 h-12 border-4 border-red-600 border-t-transparent rounded-full animate-spin mb-4"></div>
          <p className="text-gray-600">Loading users...</p>
        </div>
      </div>
    );
  }

  if (users.length === 0) {
    return (
      <div className="bg-white rounded-xl shadow-sm p-12 text-center">
        <div className="w-20 h-20 bg-gray-100 rounded-full flex items-center justify-center mx-auto mb-4">
          <FiUser className="w-10 h-10 text-gray-400" />
        </div>
        <h3 className="text-lg font-medium text-gray-800 mb-2">No users found</h3>
        <p className="text-gray-500">There are no users to display with the current filters</p>
      </div>
    );
  }

  return (
    <div className="space-y-4">
      {users.map((user) => {
        const healthSummary = getHealthInfoSummary(user.healthInfo);
        const isExpanded = expandedUserId === user.id;
        
        return (
          <div key={user.id} className="bg-white rounded-xl shadow-sm overflow-hidden">
            {/* Main Row */}
            <div className="p-6 hover:bg-gray-50 transition cursor-pointer"
                 onClick={() => setExpandedUserId(isExpanded ? null : user.id)}>
              <div className="flex flex-col lg:flex-row lg:items-center gap-4">
                {/* Avatar and Basic Info */}
                <div className="flex items-center gap-4 flex-1">
                  <div className="w-14 h-14 bg-gradient-to-br from-red-500 to-red-600 rounded-full flex items-center justify-center shadow-md">
                    <span className="text-white font-bold text-lg">
                      {getInitials(user.name)}
                    </span>
                  </div>
                  
                  <div className="flex-1">
                    <div className="flex items-center gap-2">
                      <h3 className="font-semibold text-gray-800">{user.name || 'Unknown'}</h3>
                      <span className={`px-2 py-1 rounded-full text-xs font-medium border ${getStatusColor(user.isActive)}`}>
                        {user.isActive !== false ? 'Active' : 'Inactive'}
                      </span>
                    </div>
                    
                    <div className="flex items-center gap-4 mt-1 text-sm">
                      <div className="flex items-center gap-1 text-gray-600">
                        <FiMail className="w-4 h-4 text-gray-400" />
                        <span>{user.email}</span>
                      </div>
                      {user.phone && (
                        <div className="flex items-center gap-1 text-gray-600">
                          <FiPhone className="w-4 h-4 text-gray-400" />
                          <span>{user.phone}</span>
                        </div>
                      )}
                    </div>
                    
                    <div className="flex items-center gap-4 mt-2 text-xs">
                      <div className="flex items-center gap-1 text-gray-500">
                        <FiCalendar className="w-3 h-3" />
                        <span>Joined {formatDate(user.createdAt)}</span>
                      </div>
                      
                      {user.lastActive && (
                        <div className="flex items-center gap-1 text-gray-500">
                          <FiActivity className="w-3 h-3" />
                          <span>Active {formatDate(user.lastActive)}</span>
                        </div>
                      )}
                    </div>
                  </div>
                </div>

                {/* Stats and Actions */}
                <div className="flex items-center gap-4 ml-16 lg:ml-0">
                  {/* Emergency Contacts Count */}
                  <div className="flex items-center gap-2 px-3 py-2 bg-red-50 rounded-lg">
                    <FiHeart className="w-4 h-4 text-red-500" />
                    <span className="text-sm font-medium text-red-700">
                      {user.emergencyContacts?.length || 0} contacts
                    </span>
                  </div>

                  {/* Health Info Summary */}
                  <div className={`flex items-center gap-2 px-3 py-2 bg-gray-50 rounded-lg ${healthSummary.color}`}>
                    <healthSummary.icon className="w-4 h-4" />
                    <span className="text-sm">{healthSummary.text}</span>
                  </div>

                  {/* Action Buttons */}
                  <div className="flex items-center gap-2">
                    <button
                      onClick={(e) => {
                        e.stopPropagation();
                        setSelectedUser(user);
                      }}
                      className="p-2 text-blue-600 hover:bg-blue-50 rounded-lg transition"
                      title="View Details"
                    >
                      <FiEye className="w-5 h-5" />
                    </button>
                    
                    <button
                      onClick={(e) => {
                        e.stopPropagation();
                        handleToggleStatus(user.id, user.isActive);
                      }}
                      className={`p-2 rounded-lg transition ${
                        user.isActive !== false 
                          ? 'text-yellow-600 hover:bg-yellow-50' 
                          : 'text-green-600 hover:bg-green-50'
                      }`}
                      title={user.isActive !== false ? 'Deactivate' : 'Activate'}
                    >
                      {user.isActive !== false ? <FiEyeOff className="w-5 h-5" /> : <FiEye className="w-5 h-5" />}
                    </button>
                  </div>
                </div>
              </div>

              {/* Expanded Details */}
              {isExpanded && (
                <div className="mt-4 pt-4 border-t border-gray-100">
                  <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
                    {/* Emergency Contacts */}
                    <div className="bg-gray-50 rounded-lg p-4">
                      <h4 className="text-sm font-medium text-gray-700 mb-3 flex items-center gap-2">
                        <FiHeart className="text-red-500" />
                        Emergency Contacts
                      </h4>
                      
                      {user.emergencyContacts && user.emergencyContacts.length > 0 ? (
                        <div className="space-y-2">
                          {user.emergencyContacts.map((contact, idx) => (
                            <div key={idx} className="text-sm">
                              <p className="font-medium text-gray-800">{contact.name}</p>
                              <p className="text-gray-500 text-xs">{contact.relation}</p>
                              <div className="flex items-center gap-2 mt-1">
                                <FiPhoneCall className="w-3 h-3 text-gray-400" />
                                <span className="text-xs text-gray-600">{contact.phone}</span>
                              </div>
                            </div>
                          ))}
                        </div>
                      ) : (
                        <p className="text-sm text-gray-500">No emergency contacts</p>
                      )}
                    </div>

                    {/* Health Information */}
                    <div className="bg-gray-50 rounded-lg p-4">
                      <h4 className="text-sm font-medium text-gray-700 mb-3 flex items-center gap-2">
                        <FiActivity className="text-blue-500" />
                        Health Information
                      </h4>
                      
                      {user.healthInfo && Object.keys(user.healthInfo).length > 0 ? (
                        <div className="space-y-2 text-sm">
                          {user.healthInfo.bloodType && (
                            <div className="flex items-center gap-2">
                              <FiDroplet className="w-3 h-3 text-red-500" />
                              <span className="text-gray-600">Blood Type: </span>
                              <span className="font-medium">{user.healthInfo.bloodType}</span>
                            </div>
                          )}
                          
                          {user.healthInfo.allergies && user.healthInfo.allergies !== 'None' && (
                            <div className="flex items-start gap-2">
                              <FiAlertCircle className="w-3 h-3 text-orange-500 mt-1" />
                              <div>
                                <span className="text-gray-600">Allergies: </span>
                                <span className="font-medium">{user.healthInfo.allergies}</span>
                              </div>
                            </div>
                          )}
                          
                          {user.healthInfo.conditions && user.healthInfo.conditions !== 'None' && (
                            <div className="flex items-start gap-2">
                              <FiInfo className="w-3 h-3 text-blue-500 mt-1" />
                              <div>
                                <span className="text-gray-600">Conditions: </span>
                                <span className="font-medium">{user.healthInfo.conditions}</span>
                              </div>
                            </div>
                          )}
                          
                          {user.healthInfo.medications && user.healthInfo.medications !== 'None' && (
                            <div className="flex items-start gap-2">
                              <FiActivity className="w-3 h-3 text-purple-500 mt-1" />
                              <div>
                                <span className="text-gray-600">Medications: </span>
                                <span className="font-medium">{user.healthInfo.medications}</span>
                              </div>
                            </div>
                          )}
                        </div>
                      ) : (
                        <p className="text-sm text-gray-500">No health information</p>
                      )}
                    </div>

                    {/* Additional Info */}
                    <div className="bg-gray-50 rounded-lg p-4">
                      <h4 className="text-sm font-medium text-gray-700 mb-3">Additional Information</h4>
                      
                      <div className="space-y-2 text-sm">
                        <div>
                          <p className="text-gray-500">User ID</p>
                          <p className="font-mono text-xs text-gray-800 break-all">{user.id}</p>
                        </div>
                        
                        {user.memberSince && (
                          <div>
                            <p className="text-gray-500">Member Since</p>
                            <p className="font-medium">{user.memberSince}</p>
                          </div>
                        )}
                        
                        {user.updatedAt && (
                          <div>
                            <p className="text-gray-500">Last Updated</p>
                            <p className="text-xs text-gray-600">
                              {format(new Date(user.updatedAt), 'dd MMM yyyy HH:mm')}
                            </p>
                          </div>
                        )}
                      </div>
                    </div>
                  </div>
                </div>
              )}
            </div>
          </div>
        );
      })}

      {/* User Details Modal - Fixed with proper overlay */}
      {selectedUser && (
        <div className="fixed inset-0 z-50 overflow-y-auto">
          {/* Backdrop with blur effect */}
          <div 
            className="fixed inset-0 bg-gray-900/60 backdrop-blur-sm transition-opacity"
            onClick={() => setSelectedUser(null)}
          />
          
          {/* Modal container - centers content */}
          <div className="flex min-h-full items-center justify-center p-4 relative">
            {/* Modal content */}
            <div className="relative bg-white rounded-xl shadow-2xl max-w-4xl w-full max-h-[90vh] overflow-hidden transform transition-all">
              {/* Modal Header - Sticky */}
              <div className="px-6 py-4 border-b border-gray-200 bg-white sticky top-0 z-10">
                <div className="flex items-center justify-between">
                  <div className="flex items-center gap-4">
                    <div className="w-14 h-14 bg-gradient-to-br from-red-500 to-red-600 rounded-full flex items-center justify-center shadow-lg">
                      <span className="text-white font-bold text-xl">
                        {getInitials(selectedUser.name)}
                      </span>
                    </div>
                    <div>
                      <h2 className="text-xl font-bold text-gray-900">{selectedUser.name || 'Unknown User'}</h2>
                      <p className="text-sm text-gray-500">{selectedUser.email}</p>
                    </div>
                  </div>
                  <button
                    onClick={() => setSelectedUser(null)}
                    className="p-2 hover:bg-gray-100 rounded-full transition-colors"
                  >
                    <FiX className="w-5 h-5 text-gray-500" />
                  </button>
                </div>
              </div>

              {/* Modal Body - Scrollable */}
              <div className="px-6 py-4 overflow-y-auto" style={{ maxHeight: 'calc(90vh - 80px)' }}>
                <div className="space-y-6">
                  {/* Contact Information */}
                  <div>
                    <h3 className="text-lg font-semibold text-gray-800 mb-3">Contact Information</h3>
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                      <div className="bg-gray-50 rounded-lg p-4">
                        <p className="text-xs text-gray-500 mb-1">Email Address</p>
                        <div className="flex items-center gap-2">
                          <FiMail className="w-4 h-4 text-gray-400" />
                          <p className="text-sm font-medium text-gray-800">{selectedUser.email}</p>
                        </div>
                      </div>
                      
                      <div className="bg-gray-50 rounded-lg p-4">
                        <p className="text-xs text-gray-500 mb-1">Phone Number</p>
                        <div className="flex items-center gap-2">
                          <FiPhone className="w-4 h-4 text-gray-400" />
                          <p className="text-sm font-medium text-gray-800">{selectedUser.phone || 'Not provided'}</p>
                        </div>
                      </div>
                    </div>
                  </div>

                  {/* Emergency Contacts */}
                  <div>
                    <h3 className="text-lg font-semibold text-gray-800 mb-3">Emergency Contacts</h3>
                    {selectedUser.emergencyContacts && selectedUser.emergencyContacts.length > 0 ? (
                      <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                        {selectedUser.emergencyContacts.map((contact, index) => (
                          <div key={index} className="bg-red-50 rounded-lg p-4 border-l-4 border-red-500">
                            <div className="flex items-start gap-3">
                              <div className="w-8 h-8 bg-red-100 rounded-full flex items-center justify-center">
                                <FiHeart className="w-4 h-4 text-red-500" />
                              </div>
                              <div className="flex-1">
                                <p className="font-medium text-gray-800">{contact.name}</p>
                                <p className="text-xs text-gray-500">{contact.relation || 'Contact'}</p>
                                <div className="flex items-center gap-2 mt-2 text-sm">
                                  <FiPhoneCall className="w-3 h-3 text-gray-400" />
                                  <span className="text-sm text-gray-600">{contact.phone}</span>
                                </div>
                              </div>
                            </div>
                          </div>
                        ))}
                      </div>
                    ) : (
                      <div className="bg-gray-50 rounded-lg p-8 text-center">
                        <FiHeart className="w-8 h-8 text-gray-300 mx-auto mb-2" />
                        <p className="text-gray-500">No emergency contacts added</p>
                      </div>
                    )}
                  </div>

                  {/* Health Information */}
                  <div>
                    <h3 className="text-lg font-semibold text-gray-800 mb-3">Health Information</h3>
                    {selectedUser.healthInfo && Object.keys(selectedUser.healthInfo).length > 0 ? (
                      <div className="bg-gray-50 rounded-lg p-6">
                        <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
                          {selectedUser.healthInfo.bloodType && (
                            <div>
                              <p className="text-sm text-gray-500 mb-1">Blood Type</p>
                              <p className="text-lg font-semibold text-red-600">{selectedUser.healthInfo.bloodType}</p>
                            </div>
                          )}
                          
                          {selectedUser.healthInfo.allergies && (
                            <div>
                              <p className="text-sm text-gray-500 mb-1">Allergies</p>
                              <p className="font-medium">{selectedUser.healthInfo.allergies}</p>
                            </div>
                          )}
                          
                          {selectedUser.healthInfo.conditions && (
                            <div>
                              <p className="text-sm text-gray-500 mb-1">Medical Conditions</p>
                              <p className="font-medium">{selectedUser.healthInfo.conditions}</p>
                            </div>
                          )}
                          
                          {selectedUser.healthInfo.medications && (
                            <div>
                              <p className="text-sm text-gray-500 mb-1">Medications</p>
                              <p className="font-medium">{selectedUser.healthInfo.medications}</p>
                            </div>
                          )}
                          
                          {selectedUser.healthInfo.emergencyNotes && (
                            <div className="md:col-span-2">
                              <p className="text-sm text-gray-500 mb-1">Emergency Notes</p>
                              <p className="font-medium bg-yellow-50 p-3 rounded-lg">{selectedUser.healthInfo.emergencyNotes}</p>
                            </div>
                          )}
                        </div>
                      </div>
                    ) : (
                      <div className="bg-gray-50 rounded-lg p-8 text-center">
                        <FiActivity className="w-8 h-8 text-gray-300 mx-auto mb-2" />
                        <p className="text-gray-500">No health information provided</p>
                      </div>
                    )}
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};

export default UsersList;