import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/user_collection_helper.dart';

class EditVehicleNumbersScreen extends StatefulWidget {
  final List<String> initialVehicleNumbers;

  const EditVehicleNumbersScreen({
    super.key,
    required this.initialVehicleNumbers,
  });

  @override
  State<EditVehicleNumbersScreen> createState() =>
      _EditVehicleNumbersScreenState();
}

class _EditVehicleNumbersScreenState extends State<EditVehicleNumbersScreen> {
  late List<String> _vehicleNumbers;
  final Map<int, TextEditingController> _controllers = {};
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _vehicleNumbers = List<String>.from(widget.initialVehicleNumbers);
    for (int i = 0; i < _vehicleNumbers.length; i++) {
      _controllers[i] = TextEditingController(text: _vehicleNumbers[i]);
    }
  }

  @override
  void dispose() {
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addVehicleNumber() {
    setState(() {
      final newIndex = _vehicleNumbers.length;
      _vehicleNumbers.add('');
      _controllers[newIndex] = TextEditingController();
    });
  }

  void _removeVehicleNumber(int index) {
    setState(() {
      _controllers[index]?.dispose();
      _controllers.remove(index);
      _vehicleNumbers.removeAt(index);

      // Rebuild controllers map
      final newControllers = <int, TextEditingController>{};
      for (int i = 0; i < _vehicleNumbers.length; i++) {
        newControllers[i] = TextEditingController(text: _vehicleNumbers[i]);
      }
      _controllers.clear();
      _controllers.addAll(newControllers);
    });
  }

  Future<void> _saveVehicleNumbers() async {
    final validNumbers = _vehicleNumbers
        .where((number) => number.trim().isNotEmpty)
        .map((number) => number.trim())
        .toList();

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final collection = await UserCollectionHelper.detectUserCollection(user.uid);
      // Only update vehicle_numbers for drivers (not for organizations or super_admin)
      if (collection == 'drivers') {
        await FirebaseFirestore.instance
            .collection(collection)
            .doc(user.uid)
            .update({'vehicle_numbers': validNumbers});
      } else {
        throw Exception('Vehicle numbers can only be updated for drivers');
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vehicle numbers updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color backgroundColor = const Color(0xFFF5F5F5);
    final Color cardColor = Colors.white;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF333333)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Edit Vehicle Numbers',
          style: TextStyle(color: Color(0xFF333333)),
        ),
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton(
              onPressed: _saveVehicleNumbers,
              child: const Text(
                'Save',
                style: TextStyle(
                  color: Color(0xFFFFA500),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Vehicle Numbers',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'You can add multiple vehicle numbers',
            style: TextStyle(
              color: Color(0xFF999999),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 16),
          ...List.generate(_vehicleNumbers.length, (index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controllers[index],
                      decoration: InputDecoration(
                        labelText: 'Vehicle ${index + 1}',
                        border: const OutlineInputBorder(),
                        hintText: 'Enter vehicle number',
                      ),
                      onChanged: (value) {
                        _vehicleNumbers[index] = value;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _removeVehicleNumber(index),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _addVehicleNumber,
            icon: const Icon(Icons.add, color: Color(0xFFFFA500)),
            label: const Text(
              'Add Vehicle Number',
              style: TextStyle(color: Color(0xFFFFA500)),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFFFFA500)),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}

