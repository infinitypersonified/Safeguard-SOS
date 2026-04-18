// ignore_for_file: unused_field

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:safeguard/core/theme/app_theme.dart';
import 'package:safeguard/core/widgets/animated_button.dart';
import 'package:safeguard/core/widgets/glassmorphic_container.dart';
import 'package:safeguard/features/auth/presentation/providers/auth_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _fullNameController;
  late TextEditingController _matricController;
  late TextEditingController _phoneController;
  late TextEditingController _emergencyContactController;
  late TextEditingController _departmentController;

  // Medical fields
  late TextEditingController _addressController;
  late TextEditingController _ongoingSicknessController;
  late TextEditingController _bloodTypeController;
  late TextEditingController _allergiesController;
  late TextEditingController _genotypeController;
  late TextEditingController _ageController;
  late TextEditingController _priorIllnessController;
  late TextEditingController _chronicConditionsController;
  late TextEditingController _currentMedicationsController;

  bool _isEditing = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);

    _fullNameController = TextEditingController(text: user?.fullName ?? '');
    _matricController = TextEditingController(text: user?.matricNumber ?? '');
    _phoneController = TextEditingController(text: user?.phoneNumber ?? '');
    _emergencyContactController =
        TextEditingController(text: user?.emergencyContact ?? '');
    _departmentController =
        TextEditingController(text: user?.department ?? '');

    _addressController =
        TextEditingController(text: user?.address ?? '');
    _ongoingSicknessController =
        TextEditingController(text: user?.ongoingSickness ?? '');
    _bloodTypeController =
        TextEditingController(text: user?.bloodType ?? '');
    _allergiesController =
        TextEditingController(text: user?.allergies ?? '');
    _genotypeController =
        TextEditingController(text: user?.genotype ?? '');

    _ageController =
        TextEditingController(text: user?.age?.toString() ?? '');
    _priorIllnessController =
        TextEditingController(text: user?.priorIllness ?? '');
    _chronicConditionsController =
        TextEditingController(text: user?.chronicConditions ?? '');
    _currentMedicationsController =
        TextEditingController(text: user?.currentMedications ?? '');
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _matricController.dispose();
    _phoneController.dispose();
    _emergencyContactController.dispose();
    _departmentController.dispose();
    _addressController.dispose();
    _ongoingSicknessController.dispose();
    _bloodTypeController.dispose();
    _allergiesController.dispose();
    _genotypeController.dispose();
    _ageController.dispose();
    _priorIllnessController.dispose();
    _chronicConditionsController.dispose();
    _currentMedicationsController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    await ref.read(authProvider.notifier).updateProfile(
          fullName: _fullNameController.text.trim(),
          matricNumber: _matricController.text.trim(),
          phoneNumber: _phoneController.text.trim(),
          emergencyContact: _emergencyContactController.text.trim(),
          department: _departmentController.text.trim(),
          address: _addressController.text.trim(),
          ongoingSickness: _ongoingSicknessController.text.trim(),
          bloodType: _bloodTypeController.text.trim(),
          allergies: _allergiesController.text.trim(),
          genotype: _genotypeController.text.trim(),

          // ✅ ADDED FIXED FIELDS
          age: int.tryParse(_ageController.text.trim()),
          priorIllness: _priorIllnessController.text.trim(),
          chronicConditions: _chronicConditionsController.text.trim(),
          currentMedications: _currentMedicationsController.text.trim(),
        );

    if (!mounted) return;

    setState(() {
      _isSaving = false;
      _isEditing = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile updated successfully!'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [

                const SizedBox(height: 24),

                // AGE FIELD (ADDED)
                if (_isEditing) ...[
                  _buildTextField(
                    controller: _ageController,
                    label: 'Age',
                    icon: Icons.cake_outlined,
                    enabled: _isEditing,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),

                  _buildTextField(
                    controller: _priorIllnessController,
                    label: 'Prior / Past Illness',
                    icon: Icons.history_outlined,
                    enabled: _isEditing,
                  ),
                  const SizedBox(height: 16),

                  _buildTextField(
                    controller: _chronicConditionsController,
                    label: 'Chronic Conditions',
                    icon: Icons.monitor_heart_outlined,
                    enabled: _isEditing,
                  ),
                  const SizedBox(height: 16),

                  _buildTextField(
                    controller: _currentMedicationsController,
                    label: 'Current Medications',
                    icon: Icons.medication_outlined,
                    enabled: _isEditing,
                  ),
                ],

                const SizedBox(height: 32),

                if (_isEditing)
                  AnimatedGradientButton(
                    onPressed: _handleSave,
                    isLoading: _isSaving,
                    text: 'Save Changes',
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool enabled = true,
    TextInputType? keyboardType,
  }) {
    return GlassmorphicContainer(
      padding: EdgeInsets.zero,
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: InputBorder.none,
        ),
      ),
    );
  }
}