// src/pages/Services.jsx
import React, { useState, useEffect } from 'react';
import { 
  collection, 
  query, 
  orderBy, 
  onSnapshot,
  addDoc,
  updateDoc,
  deleteDoc,
  doc,
  Timestamp 
} from 'firebase/firestore';
import { db, auth } from '../firebase/config';
import { 
  FiPlus, 
  FiSearch, 
  FiEdit2, 
  FiTrash2, 
  FiMapPin,
  FiPhone,
  FiStar,
  FiClock,
  FiX,
  FiSave,
  FiRefreshCw,
  FiFilter,
  FiHome,
  FiAlertCircle,
  FiShield,
  FiWind
} from 'react-icons/fi';
import { 
  MdLocalHospital, 
  MdLocalPolice, 
  MdLocalFireDepartment,
  MdHealthAndSafety
} from 'react-icons/md';
import { FaClinicMedical } from 'react-icons/fa';
import toast from 'react-hot-toast';

const Services = () => {
  const [services, setServices] = useState([]);
  const [filteredServices, setFilteredServices] = useState([]);
  const [loading, setLoading] = useState(true);
  const [searchTerm, setSearchTerm] = useState('');
  const [selectedType, setSelectedType] = useState('all');
  const [selectedProvince, setSelectedProvince] = useState('all');
  const [showForm, setShowForm] = useState(false);
  const [editingService, setEditingService] = useState(null);
  const [formData, setFormData] = useState({
    name: '',
    type: 'hospital',
    phone: '',
    available: true,
    rating: 0,
    openHours: '24/7',
    location: {
      province: '',
      district: '',
      commune: '',
      village: '',
      address: '',
      latitude: '',
      longitude: ''
    }
  });

  // Cambodia provinces data
  const provinces = [
    'Phnom Penh',
    'Banteay Meanchey',
    'Battambang',
    'Kampong Cham',
    'Kampong Chhnang',
    'Kampong Speu',
    'Kampong Thom',
    'Kampot',
    'Kandal',
    'Koh Kong',
    'Kratie',
    'Mondulkiri',
    'Preah Vihear',
    'Prey Veng',
    'Pursat',
    'Ratanakiri',
    'Siem Reap',
    'Preah Sihanouk',
    'Stung Treng',
    'Svay Rieng',
    'Takeo',
    'Oddar Meanchey',
    'Kep',
    'Pailin',
    'Tboung Khmum'
  ];

  // Service types with SVG icons
  const serviceTypes = [
    { 
      value: 'hospital', 
      label: 'Hospital', 
      icon: MdLocalHospital, 
      color: 'red',
      bgColor: 'bg-red-100',
      textColor: 'text-red-600'
    },
    { 
      value: 'clinic', 
      label: 'Clinic', 
      icon: FaClinicMedical, 
      color: 'blue',
      bgColor: 'bg-blue-100',
      textColor: 'text-blue-600'
    },
    { 
      value: 'police', 
      label: 'Police', 
      icon: MdLocalPolice, 
      color: 'green',
      bgColor: 'bg-green-100',
      textColor: 'text-green-600'
    },
    { 
      value: 'fire', 
      label: 'Fire Station', 
      icon: MdLocalFireDepartment, 
      color: 'orange',
      bgColor: 'bg-orange-100',
      textColor: 'text-orange-600'
    }
  ];

  useEffect(() => {
    const q = query(collection(db, 'services'), orderBy('createdAt', 'desc'));
    
    const unsubscribe = onSnapshot(q, (snapshot) => {
      const serviceList = snapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data()
      }));
      setServices(serviceList);
      setFilteredServices(serviceList);
      setLoading(false);
    });

    return () => unsubscribe();
  }, []);

  useEffect(() => {
    filterServices();
  }, [searchTerm, selectedType, selectedProvince, services]);

  const filterServices = () => {
    let filtered = [...services];
    
    // Search filter
    if (searchTerm) {
      filtered = filtered.filter(service =>
        service.name?.toLowerCase().includes(searchTerm.toLowerCase()) ||
        service.phone?.includes(searchTerm) ||
        service.location?.address?.toLowerCase().includes(searchTerm.toLowerCase())
      );
    }
    
    // Type filter
    if (selectedType !== 'all') {
      filtered = filtered.filter(service => service.type === selectedType);
    }
    
    // Province filter
    if (selectedProvince !== 'all') {
      filtered = filtered.filter(service => service.location?.province === selectedProvince);
    }
    
    setFilteredServices(filtered);
  };

  const handleInputChange = (e) => {
    const { name, value } = e.target;
    setFormData({
      ...formData,
      [name]: value
    });
  };

  const handleLocationChange = (field, value) => {
    setFormData({
      ...formData,
      location: {
        ...formData.location,
        [field]: value
      }
    });
  };

  const resetForm = () => {
    setFormData({
      name: '',
      type: 'hospital',
      phone: '',
      available: true,
      rating: 0,
      openHours: '24/7',
      location: {
        province: '',
        district: '',
        commune: '',
        village: '',
        address: '',
        latitude: '',
        longitude: ''
      }
    });
    setEditingService(null);
    setShowForm(false);
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    
    if (!formData.name || !formData.phone) {
      toast.error('Please fill in basic information');
      return;
    }

    setLoading(true);

    try {
      const serviceData = {
        name: formData.name,
        type: formData.type,
        phone: formData.phone,
        available: formData.available,
        rating: parseFloat(formData.rating) || 0,
        openHours: formData.openHours,
        location: {
          province: formData.location.province,
          district: formData.location.district,
          commune: formData.location.commune,
          village: formData.location.village,
          address: formData.location.address,
          latitude: parseFloat(formData.location.latitude) || 0,
          longitude: parseFloat(formData.location.longitude) || 0
        },
        updatedAt: Timestamp.now(),
        updatedBy: auth.currentUser?.email
      };

      if (editingService) {
        // Update existing service
        await updateDoc(doc(db, 'services', editingService.id), serviceData);
        toast.success('Service updated successfully');
      } else {
        // Add new service
        await addDoc(collection(db, 'services'), {
          ...serviceData,
          createdAt: Timestamp.now(),
          createdBy: auth.currentUser?.email
        });
        toast.success('Service added successfully');
      }

      resetForm();
    } catch (error) {
      console.error('Error saving service:', error);
      toast.error('Error saving service');
    } finally {
      setLoading(false);
    }
  };

  const handleEdit = (service) => {
    setEditingService(service);
    setFormData({
      name: service.name || '',
      type: service.type || 'hospital',
      phone: service.phone || '',
      available: service.available ?? true,
      rating: service.rating || 0,
      openHours: service.openHours || '24/7',
      location: {
        province: service.location?.province || '',
        district: service.location?.district || '',
        commune: service.location?.commune || '',
        village: service.location?.village || '',
        address: service.location?.address || '',
        latitude: service.location?.latitude || '',
        longitude: service.location?.longitude || ''
      }
    });
    setShowForm(true);
  };

  const handleDelete = async (id) => {
    if (window.confirm('Are you sure you want to delete this service?')) {
      try {
        await deleteDoc(doc(db, 'services', id));
        toast.success('Service deleted successfully');
      } catch (error) {
        console.error('Error deleting service:', error);
        toast.error('Error deleting service');
      }
    }
  };

  const getTypeIcon = (type) => {
    const serviceType = serviceTypes.find(t => t.value === type);
    const IconComponent = serviceType?.icon || FiHome;
    return <IconComponent className="w-5 h-5" />;
  };

  const getTypeColor = (type) => {
    switch(type) {
      case 'hospital': return 'bg-red-100 text-red-800 border-red-200';
      case 'clinic': return 'bg-blue-100 text-blue-800 border-blue-200';
      case 'police': return 'bg-green-100 text-green-800 border-green-200';
      case 'fire': return 'bg-orange-100 text-orange-800 border-orange-200';
      default: return 'bg-gray-100 text-gray-800 border-gray-200';
    }
  };

  const getStatusColor = (available) => {
    return available 
      ? 'bg-green-100 text-green-800 border-green-200'
      : 'bg-gray-100 text-gray-600 border-gray-200';
  };

  if (loading && services.length === 0) {
    return (
      <div className="flex items-center justify-center h-64">
        <div className="text-center">
          <div className="w-12 h-12 border-4 border-red-600 border-t-transparent rounded-full animate-spin mx-auto mb-4"></div>
          <p className="text-gray-600">Loading services...</p>
        </div>
      </div>
    );
  }

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col md:flex-row md:items-center md:justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold text-gray-800">Service Management</h1>
          <p className="text-gray-500 mt-1">Add and manage nearby emergency services</p>
        </div>
        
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
              <span>Add New Service</span>
            </>
          )}
        </button>
      </div>

      {/* Add/Edit Form */}
      {showForm && (
        <div className="bg-white rounded-xl shadow-lg p-6">
          <h2 className="text-lg font-semibold text-gray-800 mb-4">
            {editingService ? 'Edit Service' : 'Add New Service'}
          </h2>
          
          <form onSubmit={handleSubmit} className="space-y-6">
            {/* Basic Information */}
            <div>
              <h3 className="text-md font-semibold text-gray-700 mb-3">Basic Information</h3>
              <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">
                    Service Name <span className="text-red-500">*</span>
                  </label>
                  <input
                    type="text"
                    name="name"
                    value={formData.name}
                    onChange={handleInputChange}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
                    placeholder="e.g., Calmette Hospital"
                    required
                  />
                </div>

                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">
                    Service Type
                  </label>
                  <div className="grid grid-cols-2 gap-2">
                    {serviceTypes.map((type) => {
                      const IconComponent = type.icon;
                      const isSelected = formData.type === type.value;
                      return (
                        <button
                          key={type.value}
                          type="button"
                          onClick={() => setFormData({...formData, type: type.value})}
                          className={`
                            flex items-center gap-2 px-3 py-2 rounded-lg border transition
                            ${isSelected 
                              ? `bg-${type.color}-50 border-${type.color}-300 ${type.textColor}`
                              : 'bg-white border-gray-200 text-gray-600 hover:bg-gray-50'
                            }
                          `}
                        >
                          <IconComponent className={`w-5 h-5 ${isSelected ? type.textColor : 'text-gray-400'}`} />
                          <span className="text-sm">{type.label}</span>
                        </button>
                      );
                    })}
                  </div>
                </div>

                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">
                    Phone Number <span className="text-red-500">*</span>
                  </label>
                  <input
                    type="text"
                    name="phone"
                    value={formData.phone}
                    onChange={handleInputChange}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
                    placeholder="e.g., 023 426 948"
                    required
                  />
                </div>

                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">
                    Opening Hours
                  </label>
                  <input
                    type="text"
                    name="openHours"
                    value={formData.openHours}
                    onChange={handleInputChange}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
                    placeholder="24/7"
                  />
                </div>

                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">
                    Rating (0-5)
                  </label>
                  <input
                    type="number"
                    name="rating"
                    step="0.1"
                    min="0"
                    max="5"
                    value={formData.rating}
                    onChange={handleInputChange}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
                    placeholder="4.5"
                  />
                </div>

                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">
                    Status
                  </label>
                  <select
                    name="available"
                    value={formData.available}
                    onChange={handleInputChange}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
                  >
                    <option value={true}>Open</option>
                    <option value={false}>Closed</option>
                  </select>
                </div>
              </div>
            </div>

            {/* Location Information */}
            <div className="border-t pt-4">
              <h3 className="text-md font-semibold text-gray-700 mb-3 flex items-center gap-2">
                <FiMapPin className="text-red-500" />
                Location Details
              </h3>
              
              <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">
                    Province/City
                  </label>
                  <select
                    value={formData.location.province}
                    onChange={(e) => handleLocationChange('province', e.target.value)}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
                  >
                    <option value="">Select Province</option>
                    {provinces.map(province => (
                      <option key={province} value={province}>{province}</option>
                    ))}
                  </select>
                </div>

                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">
                    District/Khan
                  </label>
                  <input
                    type="text"
                    value={formData.location.district}
                    onChange={(e) => handleLocationChange('district', e.target.value)}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
                    placeholder="e.g., Chamkar Mon"
                  />
                </div>

                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">
                    Commune/Sangkat
                  </label>
                  <input
                    type="text"
                    value={formData.location.commune}
                    onChange={(e) => handleLocationChange('commune', e.target.value)}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
                    placeholder="e.g., Tonle Basak"
                  />
                </div>

                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">
                    Village/Phum
                  </label>
                  <input
                    type="text"
                    value={formData.location.village}
                    onChange={(e) => handleLocationChange('village', e.target.value)}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
                    placeholder="e.g., Village 1"
                  />
                </div>

                <div className="md:col-span-2">
                  <label className="block text-sm font-medium text-gray-700 mb-1">
                    Street Address
                  </label>
                  <input
                    type="text"
                    value={formData.location.address}
                    onChange={(e) => handleLocationChange('address', e.target.value)}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
                    placeholder="e.g., Monivong Blvd"
                  />
                </div>
              </div>
            </div>

            {/* GPS Coordinates */}
            <div className="border-t pt-4">
              <h3 className="text-md font-semibold text-gray-700 mb-3">GPS Coordinates</h3>
              <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">
                    Latitude
                  </label>
                  <input
                    type="number"
                    step="any"
                    value={formData.location.latitude}
                    onChange={(e) => handleLocationChange('latitude', e.target.value)}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
                    placeholder="e.g., 11.5564"
                  />
                  <p className="text-xs text-gray-400 mt-1">Optional</p>
                </div>
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">
                    Longitude
                  </label>
                  <input
                    type="number"
                    step="any"
                    value={formData.location.longitude}
                    onChange={(e) => handleLocationChange('longitude', e.target.value)}
                    className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
                    placeholder="e.g., 104.9282"
                  />
                  <p className="text-xs text-gray-400 mt-1">Optional</p>
                </div>
              </div>
            </div>

            {/* Form Actions */}
            <div className="flex gap-3 pt-4 border-t">
              <button
                type="submit"
                disabled={loading}
                className="flex-1 bg-red-600 hover:bg-red-700 text-white font-medium py-2 px-4 rounded-lg transition flex items-center justify-center gap-2 disabled:opacity-50"
              >
                {loading ? (
                  <>
                    <div className="w-5 h-5 border-2 border-white border-t-transparent rounded-full animate-spin"></div>
                    <span>Saving...</span>
                  </>
                ) : (
                  <>
                    <FiSave className="w-4 h-4" />
                    <span>{editingService ? 'Update Service' : 'Save Service'}</span>
                  </>
                )}
              </button>
              <button
                type="button"
                onClick={resetForm}
                className="px-4 py-2 border border-gray-300 rounded-lg text-gray-600 hover:bg-gray-50 transition"
              >
                Cancel
              </button>
            </div>
          </form>
        </div>
      )}

      {/* Filters and Search */}
      <div className="bg-white rounded-xl shadow-sm p-4">
        <div className="flex flex-col md:flex-row gap-4">
          {/* Search */}
          <div className="flex-1 relative">
            <FiSearch className="absolute left-3 top-1/2 transform -translate-y-1/2 text-gray-400" />
            <input
              type="text"
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              placeholder="Search by name, phone, or address..."
              className="w-full pl-10 pr-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
            />
          </div>

          {/* Type Filter */}
          <div className="flex items-center gap-2">
            <FiFilter className="text-gray-400" />
            <select
              value={selectedType}
              onChange={(e) => setSelectedType(e.target.value)}
              className="px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
            >
              <option value="all">All Types</option>
              {serviceTypes.map(type => {
                const IconComponent = type.icon;
                return (
                  <option key={type.value} value={type.value}>
                    {type.label}
                  </option>
                );
              })}
            </select>
          </div>

          {/* Province Filter */}
          <div className="flex items-center gap-2">
            <select
              value={selectedProvince}
              onChange={(e) => setSelectedProvince(e.target.value)}
              className="px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-red-500 focus:border-transparent"
            >
              <option value="all">All Provinces</option>
              {provinces.map(province => (
                <option key={province} value={province}>{province}</option>
              ))}
            </select>
          </div>
        </div>
      </div>

      {/* Services Grid */}
      {filteredServices.length === 0 ? (
        <div className="bg-white rounded-xl shadow-sm p-12 text-center">
          <div className="w-20 h-20 bg-gray-100 rounded-full flex items-center justify-center mx-auto mb-4">
            <FiMapPin className="w-10 h-10 text-gray-400" />
          </div>
          <h3 className="text-lg font-medium text-gray-800 mb-2">No services found</h3>
          <p className="text-gray-500">Add a new service to get started</p>
        </div>
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
          {filteredServices.map((service) => {
            const typeInfo = serviceTypes.find(t => t.value === service.type);
            const TypeIcon = typeInfo?.icon || FiHome;
            
            return (
              <div
                key={service.id}
                className="bg-white rounded-xl shadow-sm overflow-hidden hover:shadow-md transition"
              >
                {/* Header with type color */}
                <div className={`p-4 ${getTypeColor(service.type)} border-b`}>
                  <div className="flex items-center justify-between">
                    <div className="flex items-center gap-3">
                      <div className={`p-2 rounded-lg ${typeInfo?.bgColor}`}>
                        <TypeIcon className={`w-6 h-6 ${typeInfo?.textColor}`} />
                      </div>
                      <div>
                        <h3 className="font-semibold text-gray-800">{service.name}</h3>
                        <p className="text-sm opacity-75">
                          {typeInfo?.label || service.type}
                        </p>
                      </div>
                    </div>
                    <span className={`px-2 py-1 rounded-full text-xs font-medium ${getStatusColor(service.available)}`}>
                      {service.available ? 'Open' : 'Closed'}
                    </span>
                  </div>
                </div>

                {/* Details */}
                <div className="p-4 space-y-3">
                  {/* Phone */}
                  <div className="flex items-center gap-2 text-sm">
                    <FiPhone className="text-gray-400 w-4 h-4" />
                    <span className="text-gray-600">{service.phone}</span>
                  </div>

                  {/* Location */}
                  <div className="flex items-start gap-2 text-sm">
                    <FiMapPin className="text-gray-400 w-4 h-4 mt-0.5" />
                    <div className="text-gray-600">
                      {service.location?.address && <div>{service.location.address}</div>}
                      <div className="text-xs text-gray-400">
                        {[
                          service.location?.village,
                          service.location?.commune,
                          service.location?.district,
                          service.location?.province
                        ].filter(Boolean).join(', ')}
                      </div>
                    </div>
                  </div>

                  {/* Hours & Rating */}
                  <div className="flex items-center justify-between pt-2">
                    <div className="flex items-center gap-2 text-sm">
                      <FiClock className="text-gray-400 w-4 h-4" />
                      <span className="text-gray-600">{service.openHours}</span>
                    </div>
                    {service.rating > 0 && (
                      <div className="flex items-center gap-1">
                        <FiStar className="text-yellow-400 w-4 h-4" />
                        <span className="text-sm font-medium">{service.rating}</span>
                      </div>
                    )}
                  </div>

                  {/* Actions */}
                  <div className="flex gap-2 pt-3 border-t">
                    <button
                      onClick={() => handleEdit(service)}
                      className="flex-1 flex items-center justify-center gap-1 px-3 py-2 bg-blue-50 text-blue-600 rounded-lg hover:bg-blue-100 transition"
                    >
                      <FiEdit2 className="w-4 h-4" />
                      <span className="text-sm">Edit</span>
                    </button>
                    <button
                      onClick={() => handleDelete(service.id)}
                      className="flex-1 flex items-center justify-center gap-1 px-3 py-2 bg-red-50 text-red-600 rounded-lg hover:bg-red-100 transition"
                    >
                      <FiTrash2 className="w-4 h-4" />
                      <span className="text-sm">Delete</span>
                    </button>
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
};

export default Services;