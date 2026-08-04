// src/pages/SOSAlerts.jsx
import React, { useState, useEffect } from 'react';
import { 
  collection, 
  query, 
  orderBy, 
  onSnapshot,
  doc,
  updateDoc,
  deleteDoc,
  Timestamp 
} from 'firebase/firestore';
import { db, auth } from '../firebase/config';
import { 
  FiAlertCircle, 
  FiMapPin, 
  FiPhone, 
  FiUser,
  FiClock,
  FiCheckCircle,
  FiXCircle,
  FiSend,
  FiNavigation,
  FiTrash2,
  FiAlertTriangle
} from 'react-icons/fi';
import toast from 'react-hot-toast';
import { formatDistanceToNow } from 'date-fns';

const SOSAlerts = () => {
  const [alerts, setAlerts] = useState([]);
  const [loading, setLoading] = useState(true);
  const [selectedAlert, setSelectedAlert] = useState(null);
  const [filter, setFilter] = useState('active'); // active, responded, resolved, all
  const [deleteModalOpen, setDeleteModalOpen] = useState(false);
  const [alertToDelete, setAlertToDelete] = useState(null);
  const [deleting, setDeleting] = useState(false);

  useEffect(() => {
    const q = query(collection(db, 'sos_alerts'), orderBy('timestamp', 'desc'));
    
    const unsubscribe = onSnapshot(q, (snapshot) => {
      const alertList = snapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data()
      }));
      setAlerts(alertList);
      setLoading(false);
    });

    return () => unsubscribe();
  }, []);

  const filteredAlerts = alerts.filter(alert => {
    if (filter === 'all') return true;
    return alert.status === filter;
  });

  const handleUpdateStatus = async (alertId, newStatus) => {
    try {
      await updateDoc(doc(db, 'sos_alerts', alertId), {
        status: newStatus,
        updatedAt: Timestamp.now()
      });
      toast.success(`Alert status updated to ${newStatus}`);
    } catch (error) {
      console.error('Error updating status:', error);
      toast.error('Failed to update status');
    }
  };

  const handleDeleteAlert = async () => {
    if (!alertToDelete) return;
    
    setDeleting(true);
    try {
      await deleteDoc(doc(db, 'sos_alerts', alertToDelete.id));
      toast.success('Alert deleted successfully');
      setDeleteModalOpen(false);
      setAlertToDelete(null);
      if (selectedAlert?.id === alertToDelete.id) {
        setSelectedAlert(null);
      }
    } catch (error) {
      console.error('Error deleting alert:', error);
      toast.error('Failed to delete alert');
    } finally {
      setDeleting(false);
    }
  };

  const openDeleteModal = (alert, e) => {
    e.stopPropagation();
    setAlertToDelete(alert);
    setDeleteModalOpen(true);
  };

  const getStatusColor = (status) => {
    switch(status) {
      case 'active': return 'bg-red-100 text-red-800 border-red-200';
      case 'responded': return 'bg-yellow-100 text-yellow-800 border-yellow-200';
      case 'resolved': return 'bg-green-100 text-green-800 border-green-200';
      default: return 'bg-gray-100 text-gray-800 border-gray-200';
    }
  };

  const getStatusIcon = (status) => {
    switch(status) {
      case 'active': return <FiAlertCircle className="text-red-500" />;
      case 'responded': return <FiSend className="text-yellow-500" />;
      case 'resolved': return <FiCheckCircle className="text-green-500" />;
      default: return <FiXCircle className="text-gray-500" />;
    }
  };

  const openInMaps = (latitude, longitude) => {
    window.open(`https://www.google.com/maps?q=${latitude},${longitude}`, '_blank');
  };

  if (loading) {
    return (
      <div className="flex items-center justify-center h-64">
        <div className="text-center">
          <div className="w-12 h-12 border-4 border-red-600 border-t-transparent rounded-full animate-spin mx-auto mb-4"></div>
          <p className="text-gray-600">Loading SOS alerts...</p>
        </div>
      </div>
    );
  }

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col md:flex-row md:items-center md:justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold text-gray-800">SOS Emergency Alerts</h1>
          <p className="text-gray-500 mt-1">Monitor and respond to emergency alerts</p>
        </div>
        <div className="flex items-center gap-2">
          <span className="text-sm text-gray-500">
            Total: {alerts.length} alerts
          </span>
        </div>
      </div>

      {/* Filters */}
      <div className="bg-white rounded-xl shadow-sm p-4">
        <div className="flex gap-2 flex-wrap">
          {['active', 'responded', 'resolved', 'all'].map((status) => (
            <button
              key={status}
              onClick={() => setFilter(status)}
              className={`px-4 py-2 rounded-lg text-sm font-medium capitalize transition ${
                filter === status
                  ? 'bg-red-600 text-white'
                  : 'bg-gray-100 text-gray-600 hover:bg-gray-200'
              }`}
            >
              {status} {status !== 'all' && `(${alerts.filter(a => a.status === status).length})`}
            </button>
          ))}
        </div>
      </div>

      {/* Alerts Grid */}
      {filteredAlerts.length === 0 ? (
        <div className="bg-white rounded-xl shadow-sm p-12 text-center">
          <div className="w-20 h-20 bg-gray-100 rounded-full flex items-center justify-center mx-auto mb-4">
            <FiAlertCircle className="w-10 h-10 text-gray-400" />
          </div>
          <h3 className="text-lg font-medium text-gray-800 mb-2">No alerts found</h3>
          <p className="text-gray-500">No SOS alerts match the current filter</p>
        </div>
      ) : (
        <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
          {filteredAlerts.map((alert) => (
            <div
              key={alert.id}
              className="bg-white rounded-xl shadow-sm overflow-hidden hover:shadow-md transition cursor-pointer relative group"
              onClick={() => setSelectedAlert(alert)}
            >
              {/* Delete Button */}
              <button
                onClick={(e) => openDeleteModal(alert, e)}
                className="absolute top-4 right-4 p-2 bg-white rounded-lg shadow-md opacity-0 group-hover:opacity-100 transition-opacity hover:bg-red-50 z-10"
                title="Delete alert"
              >
                <FiTrash2 className="w-4 h-4 text-red-600" />
              </button>

              {/* Header */}
              <div className={`p-4 ${getStatusColor(alert.status)} border-b`}>
                <div className="flex items-center justify-between">
                  <div className="flex items-center gap-3">
                    {getStatusIcon(alert.status)}
                    <div>
                      <h3 className="font-semibold text-gray-800">
                        {alert.userName || 'Unknown User'}
                      </h3>
                      <p className="text-sm opacity-75">
                        {alert.userEmail}
                      </p>
                    </div>
                  </div>
                  <span className={`px-2 py-1 rounded-full text-xs font-medium ${getStatusColor(alert.status)}`}>
                    {alert.status.toUpperCase()}
                  </span>
                </div>
              </div>

              {/* Content */}
              <div className="p-4 space-y-3">
                {/* Time */}
                <div className="flex items-center gap-2 text-sm">
                  <FiClock className="text-gray-400" />
                  <span className="text-gray-600">
                    {alert.timestamp?.toDate 
                      ? formatDistanceToNow(alert.timestamp.toDate(), { addSuffix: true })
                      : 'Unknown'}
                  </span>
                </div>

                {/* Location */}
                {alert.location && (
                  <div className="flex items-start gap-2 text-sm">
                    <FiMapPin className="text-gray-400 mt-0.5" />
                    <div className="flex-1">
                      <p className="text-gray-600">{alert.location.address}</p>
                      <p className="text-xs text-gray-400">
                        {alert.location.latitude?.toFixed(6)}, {alert.location.longitude?.toFixed(6)}
                      </p>
                    </div>
                  </div>
                )}

                {/* Phone */}
                {alert.userPhone && (
                  <div className="flex items-center gap-2 text-sm">
                    <FiPhone className="text-gray-400" />
                    <span className="text-gray-600">{alert.userPhone}</span>
                  </div>
                )}

                {/* Actions */}
                <div className="flex gap-2 pt-3 border-t">
                  {alert.location && (
                    <button
                      onClick={(e) => {
                        e.stopPropagation();
                        openInMaps(alert.location.latitude, alert.location.longitude);
                      }}
                      className="flex-1 flex items-center justify-center gap-1 px-3 py-2 bg-blue-50 text-blue-600 rounded-lg hover:bg-blue-100 transition"
                    >
                      <FiNavigation className="w-4 h-4" />
                      <span className="text-sm">View on Map</span>
                    </button>
                  )}
                  
                  {alert.status === 'active' && (
                    <button
                      onClick={(e) => {
                        e.stopPropagation();
                        handleUpdateStatus(alert.id, 'responded');
                      }}
                      className="flex-1 flex items-center justify-center gap-1 px-3 py-2 bg-yellow-50 text-yellow-600 rounded-lg hover:bg-yellow-100 transition"
                    >
                      <FiSend className="w-4 h-4" />
                      <span className="text-sm">Respond</span>
                    </button>
                  )}
                  
                  {alert.status === 'responded' && (
                    <button
                      onClick={(e) => {
                        e.stopPropagation();
                        handleUpdateStatus(alert.id, 'resolved');
                      }}
                      className="flex-1 flex items-center justify-center gap-1 px-3 py-2 bg-green-50 text-green-600 rounded-lg hover:bg-green-100 transition"
                    >
                      <FiCheckCircle className="w-4 h-4" />
                      <span className="text-sm">Resolve</span>
                    </button>
                  )}
                </div>
              </div>
            </div>
          ))}
        </div>
      )}

      {/* Alert Detail Modal */}
      {selectedAlert && (
        <div className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50 p-4">
          <div className="bg-white rounded-xl max-w-2xl w-full max-h-[90vh] overflow-y-auto">
            <div className="p-6 border-b sticky top-0 bg-white flex items-center justify-between">
              <div className="flex items-center gap-3">
                {getStatusIcon(selectedAlert.status)}
                <h2 className="text-xl font-bold text-gray-800">SOS Alert Details</h2>
              </div>
              <div className="flex items-center gap-2">
                <button
                  onClick={(e) => {
                    e.stopPropagation();
                    openDeleteModal(selectedAlert, e);
                  }}
                  className="p-2 hover:bg-red-50 rounded-lg text-red-600"
                  title="Delete alert"
                >
                  <FiTrash2 className="w-5 h-5" />
                </button>
                <button
                  onClick={() => setSelectedAlert(null)}
                  className="p-2 hover:bg-gray-100 rounded-lg"
                >
                  <FiXCircle className="w-5 h-5" />
                </button>
              </div>
            </div>

            <div className="p-6 space-y-6">
              {/* User Info */}
              <div>
                <h3 className="text-sm font-medium text-gray-500 mb-3">User Information</h3>
                <div className="bg-gray-50 rounded-lg p-4 space-y-3">
                  <div className="flex items-center gap-3">
                    <FiUser className="text-gray-400" />
                    <div>
                      <p className="font-medium">{selectedAlert.userName || 'Unknown'}</p>
                      <p className="text-sm text-gray-500">{selectedAlert.userEmail}</p>
                    </div>
                  </div>
                  {selectedAlert.userPhone && (
                    <div className="flex items-center gap-3">
                      <FiPhone className="text-gray-400" />
                      <span>{selectedAlert.userPhone}</span>
                    </div>
                  )}
                </div>
              </div>

              {/* Location */}
              {selectedAlert.location && (
                <div>
                  <h3 className="text-sm font-medium text-gray-500 mb-3">Location</h3>
                  <div className="bg-gray-50 rounded-lg p-4 space-y-3">
                    <div className="flex items-start gap-3">
                      <FiMapPin className="text-gray-400 mt-1" />
                      <div>
                        <p className="font-medium">{selectedAlert.location.address}</p>
                        <p className="text-sm text-gray-500">
                          {selectedAlert.location.latitude?.toFixed(6)}, {selectedAlert.location.longitude?.toFixed(6)}
                        </p>
                      </div>
                    </div>
                    <button
                      onClick={() => openInMaps(selectedAlert.location.latitude, selectedAlert.location.longitude)}
                      className="w-full flex items-center justify-center gap-2 px-4 py-2 bg-blue-600 text-white rounded-lg hover:bg-blue-700 transition"
                    >
                      <FiNavigation className="w-4 h-4" />
                      <span>Open in Google Maps</span>
                    </button>
                  </div>
                </div>
              )}

              {/* Timeline */}
              <div>
                <h3 className="text-sm font-medium text-gray-500 mb-3">Timeline</h3>
                <div className="bg-gray-50 rounded-lg p-4 space-y-3">
                  <div className="flex items-center gap-3">
                    <FiClock className="text-gray-400" />
                    <div>
                      <p className="text-sm text-gray-500">Alert Triggered</p>
                      <p className="font-medium">
                        {selectedAlert.timestamp?.toDate
                          ? selectedAlert.timestamp.toDate().toLocaleString()
                          : 'Unknown'}
                      </p>
                    </div>
                  </div>
                  {selectedAlert.updatedAt && (
                    <div className="flex items-center gap-3">
                      <FiClock className="text-gray-400" />
                      <div>
                        <p className="text-sm text-gray-500">Last Updated</p>
                        <p className="font-medium">
                          {selectedAlert.updatedAt.toDate().toLocaleString()}
                        </p>
                      </div>
                    </div>
                  )}
                </div>
              </div>

              {/* Responders */}
              {selectedAlert.responders && selectedAlert.responders.length > 0 && (
                <div>
                  <h3 className="text-sm font-medium text-gray-500 mb-3">Responders</h3>
                  <div className="space-y-2">
                    {selectedAlert.responders.map((responder, index) => (
                      <div key={index} className="bg-gray-50 rounded-lg p-3">
                        <p className="font-medium">{responder.name}</p>
                        <p className="text-xs text-gray-500">
                          Assigned: {responder.assignedAt?.toDate().toLocaleString()}
                        </p>
                      </div>
                    ))}
                  </div>
                </div>
              )}

              {/* Notes */}
              {selectedAlert.notes && (
                <div>
                  <h3 className="text-sm font-medium text-gray-500 mb-3">Notes</h3>
                  <div className="bg-gray-50 rounded-lg p-4">
                    <p>{selectedAlert.notes}</p>
                  </div>
                </div>
              )}

              {/* Action Buttons */}
              <div className="flex gap-3 pt-4 border-t">
                {selectedAlert.status === 'active' && (
                  <button
                    onClick={() => {
                      handleUpdateStatus(selectedAlert.id, 'responded');
                      setSelectedAlert(null);
                    }}
                    className="flex-1 bg-yellow-600 hover:bg-yellow-700 text-white py-2 px-4 rounded-lg transition"
                  >
                    Mark as Responded
                  </button>
                )}
                {selectedAlert.status === 'responded' && (
                  <button
                    onClick={() => {
                      handleUpdateStatus(selectedAlert.id, 'resolved');
                      setSelectedAlert(null);
                    }}
                    className="flex-1 bg-green-600 hover:bg-green-700 text-white py-2 px-4 rounded-lg transition"
                  >
                    Mark as Resolved
                  </button>
                )}
                <button
                  onClick={() => setSelectedAlert(null)}
                  className="flex-1 bg-gray-200 hover:bg-gray-300 text-gray-700 py-2 px-4 rounded-lg transition"
                >
                  Close
                </button>
              </div>
            </div>
          </div>
        </div>
      )}

      {/* Delete Confirmation Modal */}
      {deleteModalOpen && (
        <div className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50 p-4">
          <div className="bg-white rounded-xl max-w-md w-full">
            <div className="p-6">
              <div className="w-12 h-12 bg-red-100 rounded-full flex items-center justify-center mx-auto mb-4">
                <FiAlertTriangle className="w-6 h-6 text-red-600" />
              </div>
              <h3 className="text-lg font-semibold text-gray-800 text-center mb-2">
                Delete SOS Alert
              </h3>
              <p className="text-gray-600 text-center mb-6">
                Are you sure you want to delete this alert from{' '}
                <span className="font-semibold">{alertToDelete?.userName || 'Unknown User'}</span>?
                This action cannot be undone.
              </p>
              <div className="flex gap-3">
                <button
                  onClick={() => {
                    setDeleteModalOpen(false);
                    setAlertToDelete(null);
                  }}
                  className="flex-1 px-4 py-2 border border-gray-300 rounded-lg text-gray-700 hover:bg-gray-50 transition"
                  disabled={deleting}
                >
                  Cancel
                </button>
                <button
                  onClick={handleDeleteAlert}
                  disabled={deleting}
                  className="flex-1 px-4 py-2 bg-red-600 text-white rounded-lg hover:bg-red-700 transition disabled:opacity-50 disabled:cursor-not-allowed flex items-center justify-center gap-2"
                >
                  {deleting ? (
                    <>
                      <div className="w-4 h-4 border-2 border-white border-t-transparent rounded-full animate-spin"></div>
                      <span>Deleting...</span>
                    </>
                  ) : (
                    <>
                      <FiTrash2 className="w-4 h-4" />
                      <span>Delete</span>
                    </>
                  )}
                </button>
              </div>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};

export default SOSAlerts;