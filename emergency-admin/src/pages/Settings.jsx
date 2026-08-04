// src/pages/Settings.jsx
import React, { useState, useEffect } from 'react';
import { doc, getDoc, setDoc } from 'firebase/firestore';
import { db, auth } from '../firebase/config';
import { updatePassword, EmailAuthProvider, reauthenticateWithCredential } from 'firebase/auth';
import toast from 'react-hot-toast';
import {
  FiSettings,
  FiUser,
  FiMail,
  FiLock,
  FiBell,
  FiShield,
  FiSave,
  FiRefreshCw
} from 'react-icons/fi';

const Settings = () => {
  const [loading, setLoading] = useState(false);
  const [activeTab, setActiveTab] = useState('general');
  const [settings, setSettings] = useState({
    appName: 'Emergency App',
    supportEmail: 'support@emergencyapp.com',
    emergencyNumbers: {
      police: '117',
      ambulance: '119',
      fire: '118'
    },
    notificationSettings: {
      pushEnabled: true,
      emailEnabled: true,
      emergencyAlerts: true,
      dailyDigest: false
    },
    securitySettings: {
      twoFactorAuth: false,
      sessionTimeout: 30,
      maxLoginAttempts: 5
    }
  });

  const [passwordData, setPasswordData] = useState({
    currentPassword: '',
    newPassword: '',
    confirmPassword: ''
  });

  useEffect(() => {
    fetchSettings();
  }, []);

  const fetchSettings = async () => {
    try {
      const settingsDoc = await getDoc(doc(db, 'settings', 'app'));
      if (settingsDoc.exists()) {
        setSettings(settingsDoc.data());
      }
    } catch (error) {
      console.error('Error fetching settings:', error);
    }
  };

  const handleSaveSettings = async () => {
    setLoading(true);
    try {
      await setDoc(doc(db, 'settings', 'app'), settings, { merge: true });
      toast.success('Settings saved successfully');
    } catch (error) {
      toast.error('Error saving settings');
    } finally {
      setLoading(false);
    }
  };

  const handleChangePassword = async (e) => {
    e.preventDefault();
    
    if (passwordData.newPassword !== passwordData.confirmPassword) {
      toast.error('Passwords do not match');
      return;
    }

    if (passwordData.newPassword.length < 6) {
      toast.error('Password must be at least 6 characters');
      return;
    }

    setLoading(true);
    
    try {
      const user = auth.currentUser;
      const credential = EmailAuthProvider.credential(
        user.email,
        passwordData.currentPassword
      );
      
      await reauthenticateWithCredential(user, credential);
      await updatePassword(user, passwordData.newPassword);
      
      toast.success('Password updated successfully');
      setPasswordData({
        currentPassword: '',
        newPassword: '',
        confirmPassword: ''
      });
    } catch (error) {
      if (error.code === 'auth/wrong-password') {
        toast.error('Current password is incorrect');
      } else {
        toast.error('Error updating password');
      }
    } finally {
      setLoading(false);
    }
  };

  const tabs = [
    { id: 'general', label: 'General', icon: FiSettings },
    { id: 'notifications', label: 'Notifications', icon: FiBell },
    { id: 'security', label: 'Security', icon: FiShield },
    { id: 'emergency', label: 'Emergency', icon: FiLock }
  ];

  return (
    <div className="space-y-6">
      {/* Header */}
      <div>
        <h1 className="text-2xl font-bold text-gray-800">Settings</h1>
        <p className="text-gray-500 mt-1">Manage application settings and preferences</p>
      </div>

      {/* Tabs */}
      <div className="bg-white rounded-xl shadow-sm">
        <div className="border-b">
          <nav className="flex gap-2 p-4">
            {tabs.map((tab) => (
              <button
                key={tab.id}
                onClick={() => setActiveTab(tab.id)}
                className={`flex items-center gap-2 px-4 py-2 rounded-lg transition ${
                  activeTab === tab.id
                    ? 'bg-primary-600 text-white'
                    : 'text-gray-600 hover:bg-gray-100'
                }`}
              >
                <tab.icon className="w-4 h-4" />
                <span>{tab.label}</span>
              </button>
            ))}
          </nav>
        </div>

        <div className="p-6">
          {/* General Settings */}
          {activeTab === 'general' && (
            <div className="space-y-6">
              <h2 className="text-lg font-semibold text-gray-800">General Settings</h2>
              
              <div className="space-y-4">
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-2">
                    App Name
                  </label>
                  <input
                    type="text"
                    value={settings.appName}
                    onChange={(e) => setSettings({...settings, appName: e.target.value})}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-primary-500 focus:border-transparent"
                  />
                </div>

                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-2">
                    Support Email
                  </label>
                  <input
                    type="email"
                    value={settings.supportEmail}
                    onChange={(e) => setSettings({...settings, supportEmail: e.target.value})}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-primary-500 focus:border-transparent"
                  />
                </div>
              </div>
            </div>
          )}

          {/* Notification Settings */}
          {activeTab === 'notifications' && (
            <div className="space-y-6">
              <h2 className="text-lg font-semibold text-gray-800">Notification Settings</h2>
              
              <div className="space-y-4">
                <label className="flex items-center justify-between p-4 bg-gray-50 rounded-lg">
                  <div>
                    <p className="font-medium text-gray-800">Push Notifications</p>
                    <p className="text-sm text-gray-500">Receive push notifications on mobile</p>
                  </div>
                  <div className="relative">
                    <input
                      type="checkbox"
                      checked={settings.notificationSettings.pushEnabled}
                      onChange={(e) => setSettings({
                        ...settings,
                        notificationSettings: {
                          ...settings.notificationSettings,
                          pushEnabled: e.target.checked
                        }
                      })}
                      className="sr-only"
                    />
                    <div className={`w-12 h-6 rounded-full transition ${
                      settings.notificationSettings.pushEnabled ? 'bg-primary-600' : 'bg-gray-300'
                    }`}>
                      <div className={`w-6 h-6 bg-white rounded-full shadow transform transition ${
                        settings.notificationSettings.pushEnabled ? 'translate-x-6' : ''
                      }`} />
                    </div>
                  </div>
                </label>

                <label className="flex items-center justify-between p-4 bg-gray-50 rounded-lg">
                  <div>
                    <p className="font-medium text-gray-800">Email Notifications</p>
                    <p className="text-sm text-gray-500">Receive notifications via email</p>
                  </div>
                  <div className="relative">
                    <input
                      type="checkbox"
                      checked={settings.notificationSettings.emailEnabled}
                      onChange={(e) => setSettings({
                        ...settings,
                        notificationSettings: {
                          ...settings.notificationSettings,
                          emailEnabled: e.target.checked
                        }
                      })}
                      className="sr-only"
                    />
                    <div className={`w-12 h-6 rounded-full transition ${
                      settings.notificationSettings.emailEnabled ? 'bg-primary-600' : 'bg-gray-300'
                    }`}>
                      <div className={`w-6 h-6 bg-white rounded-full shadow transform transition ${
                        settings.notificationSettings.emailEnabled ? 'translate-x-6' : ''
                      }`} />
                    </div>
                  </div>
                </label>

                <label className="flex items-center justify-between p-4 bg-gray-50 rounded-lg">
                  <div>
                    <p className="font-medium text-gray-800">Emergency Alerts</p>
                    <p className="text-sm text-gray-500">Receive immediate emergency alerts</p>
                  </div>
                  <div className="relative">
                    <input
                      type="checkbox"
                      checked={settings.notificationSettings.emergencyAlerts}
                      onChange={(e) => setSettings({
                        ...settings,
                        notificationSettings: {
                          ...settings.notificationSettings,
                          emergencyAlerts: e.target.checked
                        }
                      })}
                      className="sr-only"
                    />
                    <div className={`w-12 h-6 rounded-full transition ${
                      settings.notificationSettings.emergencyAlerts ? 'bg-primary-600' : 'bg-gray-300'
                    }`}>
                      <div className={`w-6 h-6 bg-white rounded-full shadow transform transition ${
                        settings.notificationSettings.emergencyAlerts ? 'translate-x-6' : ''
                      }`} />
                    </div>
                  </div>
                </label>
              </div>
            </div>
          )}

          {/* Security Settings */}
          {activeTab === 'security' && (
            <div className="space-y-6">
              <h2 className="text-lg font-semibold text-gray-800">Security Settings</h2>
              
              {/* Change Password Form */}
              <form onSubmit={handleChangePassword} className="space-y-4">
                <h3 className="font-medium text-gray-700">Change Password</h3>
                
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-2">
                    Current Password
                  </label>
                  <input
                    type="password"
                    value={passwordData.currentPassword}
                    onChange={(e) => setPasswordData({...passwordData, currentPassword: e.target.value})}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-primary-500 focus:border-transparent"
                    required
                  />
                </div>

                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-2">
                    New Password
                  </label>
                  <input
                    type="password"
                    value={passwordData.newPassword}
                    onChange={(e) => setPasswordData({...passwordData, newPassword: e.target.value})}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-primary-500 focus:border-transparent"
                    required
                  />
                </div>

                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-2">
                    Confirm New Password
                  </label>
                  <input
                    type="password"
                    value={passwordData.confirmPassword}
                    onChange={(e) => setPasswordData({...passwordData, confirmPassword: e.target.value})}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-primary-500 focus:border-transparent"
                    required
                  />
                </div>

                <button
                  type="submit"
                  disabled={loading}
                  className="px-4 py-2 bg-primary-600 text-white rounded-lg hover:bg-primary-700 transition flex items-center gap-2 disabled:opacity-50"
                >
                  {loading ? (
                    <>
                      <FiRefreshCw className="w-4 h-4 animate-spin" />
                      <span>Updating...</span>
                    </>
                  ) : (
                    <>
                      <FiLock className="w-4 h-4" />
                      <span>Update Password</span>
                    </>
                  )}
                </button>
              </form>

              <div className="border-t pt-6">
                <label className="flex items-center justify-between p-4 bg-gray-50 rounded-lg">
                  <div>
                    <p className="font-medium text-gray-800">Two-Factor Authentication</p>
                    <p className="text-sm text-gray-500">Add an extra layer of security</p>
                  </div>
                  <div className="relative">
                    <input
                      type="checkbox"
                      checked={settings.securitySettings.twoFactorAuth}
                      onChange={(e) => setSettings({
                        ...settings,
                        securitySettings: {
                          ...settings.securitySettings,
                          twoFactorAuth: e.target.checked
                        }
                      })}
                      className="sr-only"
                    />
                    <div className={`w-12 h-6 rounded-full transition ${
                      settings.securitySettings.twoFactorAuth ? 'bg-primary-600' : 'bg-gray-300'
                    }`}>
                      <div className={`w-6 h-6 bg-white rounded-full shadow transform transition ${
                        settings.securitySettings.twoFactorAuth ? 'translate-x-6' : ''
                      }`} />
                    </div>
                  </div>
                </label>
              </div>
            </div>
          )}

          {/* Emergency Settings */}
          {activeTab === 'emergency' && (
            <div className="space-y-6">
              <h2 className="text-lg font-semibold text-gray-800">Emergency Numbers</h2>
              
              <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-2">
                    Police
                  </label>
                  <input
                    type="text"
                    value={settings.emergencyNumbers.police}
                    onChange={(e) => setSettings({
                      ...settings,
                      emergencyNumbers: {
                        ...settings.emergencyNumbers,
                        police: e.target.value
                      }
                    })}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-primary-500 focus:border-transparent"
                  />
                </div>

                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-2">
                    Ambulance
                  </label>
                  <input
                    type="text"
                    value={settings.emergencyNumbers.ambulance}
                    onChange={(e) => setSettings({
                      ...settings,
                      emergencyNumbers: {
                        ...settings.emergencyNumbers,
                        ambulance: e.target.value
                      }
                    })}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-primary-500 focus:border-transparent"
                  />
                </div>

                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-2">
                    Fire
                  </label>
                  <input
                    type="text"
                    value={settings.emergencyNumbers.fire}
                    onChange={(e) => setSettings({
                      ...settings,
                      emergencyNumbers: {
                        ...settings.emergencyNumbers,
                        fire: e.target.value
                      }
                    })}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-primary-500 focus:border-transparent"
                  />
                </div>
              </div>
            </div>
          )}

          {/* Save Button */}
          <div className="flex justify-end mt-6 pt-6 border-t">
            <button
              onClick={handleSaveSettings}
              disabled={loading}
              className="flex items-center gap-2 px-6 py-2 bg-primary-600 text-white rounded-lg hover:bg-primary-700 transition disabled:opacity-50"
            >
              {loading ? (
                <>
                  <FiRefreshCw className="w-4 h-4 animate-spin" />
                  <span>Saving...</span>
                </>
              ) : (
                <>
                  <FiSave className="w-4 h-4" />
                  <span>Save Changes</span>
                </>
              )}
            </button>
          </div>
        </div>
      </div>
    </div>
  );
};

export default Settings;