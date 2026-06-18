import 'package:flutter/material.dart';
import '../utils/organization_helper.dart';

class AddOrganizationWizardScreen extends StatefulWidget {
  const AddOrganizationWizardScreen({super.key});

  @override
  State<AddOrganizationWizardScreen> createState() => _AddOrganizationWizardScreenState();
}

class _AddOrganizationWizardScreenState extends State<AddOrganizationWizardScreen> {
  int _currentStep = 0;
  
  // Step 1: Basic Info
  final _orgNameController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _passwordController = TextEditingController();
  double _latitude = 0.0;
  double _longitude = 0.0;

  // Step 2: Parking Areas
  final List<ParkingAreaInput> _parkingAreas = [];
  final _areaNameController = TextEditingController();
  final _capacityController = TextEditingController();
  final _patternController = TextEditingController(text: 'A-{01}');
  bool _autoGenerate = true;
  String _vehicleType = 'car';

  bool _isLoading = false;

  @override
  void dispose() {
    _orgNameController.dispose();
    _ownerNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _passwordController.dispose();
    _areaNameController.dispose();
    _capacityController.dispose();
    _patternController.dispose();
    super.dispose();
  }

  Future<void> _addParkingArea() async {
    if (_areaNameController.text.isEmpty || _capacityController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    final capacity = int.tryParse(_capacityController.text);
    if (capacity == null || capacity <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid capacity')),
      );
      return;
    }

    setState(() {
      _parkingAreas.add(ParkingAreaInput(
        areaName: _areaNameController.text,
        capacity: capacity,
        pattern: _patternController.text,
        autoGenerate: _autoGenerate,
        vehicleType: _vehicleType,
      ));
      _areaNameController.clear();
      _capacityController.clear();
      _patternController.text = 'A-{01}';
    });
  }

  Future<void> _submit() async {
    if (_orgNameController.text.isEmpty ||
        _ownerNameController.text.isEmpty ||
        _emailController.text.isEmpty ||
        _phoneController.text.isEmpty ||
        _addressController.text.isEmpty ||
        _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all basic information')),
      );
      return;
    }

    if (_parkingAreas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one parking area')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await OrganizationHelper.addOrganizationWithParking(
        orgName: _orgNameController.text,
        ownerName: _ownerNameController.text,
        email: _emailController.text,
        phone: _phoneController.text,
        address: _addressController.text,
        password: _passwordController.text,
        latitude: _latitude,
        longitude: _longitude,
        parkingAreas: _parkingAreas,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Organization created successfully!')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Organization'),
        backgroundColor: const Color(0xFFFFA500),
        foregroundColor: Colors.white,
      ),
      body: Stepper(
        currentStep: _currentStep,
        onStepContinue: () {
          if (_currentStep < 2) {
            setState(() => _currentStep++);
          } else {
            _submit();
          }
        },
        onStepCancel: () {
          if (_currentStep > 0) {
            setState(() => _currentStep--);
          } else {
            Navigator.pop(context);
          }
        },
        steps: [
          Step(
            title: const Text('Basic Information'),
            content: Column(
              children: [
                TextField(
                  controller: _orgNameController,
                  decoration: const InputDecoration(labelText: 'Organization Name *'),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _ownerNameController,
                  decoration: const InputDecoration(labelText: 'Owner Name *'),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: 'Email *'),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _phoneController,
                  decoration: const InputDecoration(labelText: 'Phone *'),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _addressController,
                  decoration: const InputDecoration(labelText: 'Address *'),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passwordController,
                  decoration: const InputDecoration(labelText: 'Password *'),
                  obscureText: true,
                ),
              ],
            ),
          ),
          Step(
            title: const Text('Parking Areas'),
            content: SingleChildScrollView(
              child: Column(
                children: [
                  TextField(
                    controller: _areaNameController,
                    decoration: const InputDecoration(labelText: 'Area Name *'),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _capacityController,
                    decoration: const InputDecoration(labelText: 'Capacity *'),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _patternController,
                    decoration: const InputDecoration(
                      labelText: 'Naming Pattern (e.g., A-{01})',
                      hintText: 'A-{01}, B-{001}, Zone-{num}',
                    ),
                  ),
                  const SizedBox(height: 16),
                  CheckboxListTile(
                    title: const Text('Auto-generate slots'),
                    value: _autoGenerate,
                    onChanged: (v) => setState(() => _autoGenerate = v ?? true),
                  ),
                  DropdownButtonFormField<String>(
                    value: _vehicleType,
                    decoration: const InputDecoration(labelText: 'Vehicle Type'),
                    items: ['car', 'motorcycle', 'truck', 'all']
                        .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                        .toList(),
                    onChanged: (v) => setState(() => _vehicleType = v ?? 'car'),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _addParkingArea,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFA500),
                    ),
                    child: const Text('Add Area'),
                  ),
                  const SizedBox(height: 16),
                  if (_parkingAreas.isNotEmpty)
                    ..._parkingAreas.map((area) => Card(
                          child: ListTile(
                            title: Text(area.areaName),
                            subtitle: Text('Capacity: ${area.capacity} slots'),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () {
                                setState(() => _parkingAreas.remove(area));
                              },
                            ),
                          ),
                        )),
                ],
              ),
            ),
          ),
          Step(
            title: const Text('Review & Submit'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Organization Details:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Name: ${_orgNameController.text}'),
                  Text('Owner: ${_ownerNameController.text}'),
                  Text('Email: ${_emailController.text}'),
                  Text('Phone: ${_phoneController.text}'),
                  Text('Address: ${_addressController.text}'),
                  const SizedBox(height: 16),
                  const Text('Parking Areas:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ..._parkingAreas.map((area) => Text('  - ${area.areaName}: ${area.capacity} slots')),
                  const SizedBox(height: 16),
                  if (_isLoading) const Center(child: CircularProgressIndicator()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

