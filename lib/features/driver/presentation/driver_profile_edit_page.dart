import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import '../services/driver_avatar_service.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/tricora_theme.dart';
import '../services/driver_service.dart';

class DriverProfileEditPage extends StatefulWidget {
  const DriverProfileEditPage({super.key});

  @override
  State<DriverProfileEditPage> createState() =>
      _DriverProfileEditPageState();
}

class _DriverProfileEditPageState
    extends State<DriverProfileEditPage> {
  final DriverService _driverService = DriverService();
  final DriverAvatarService _avatarService =
      DriverAvatarService();

  XFile? _selectedAvatar;
  Uint8List? _selectedAvatarBytes;
  String? _avatarStoragePath;
  String? _avatarUrl;
  bool _isUploadingAvatar = false;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController =
      TextEditingController();
  final TextEditingController _mobileController =
      TextEditingController();
  final TextEditingController _bioController =
      TextEditingController();
  final TextEditingController _experienceController =
      TextEditingController();
  final TextEditingController _serviceAreaController =
      TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _bioController.dispose();
    _experienceController.dispose();
    _serviceAreaController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final data = await _driverService.getDriverDetails();

      final avatarPath =
          data['avatarStoragePath']?.toString() ?? '';

      String? avatarUrl;

      if (avatarPath.isNotEmpty) {
        try {
          avatarUrl =
              await _avatarService.getAvatarUrl(avatarPath);
        } catch (_) {
          avatarUrl = null;
        }
      }

      if (!mounted) return;

      _nameController.text =
          data['fullName']?.toString() ?? '';

      _mobileController.text =
          data['mobileNumber']?.toString() ?? '';

      _bioController.text =
          data['driverBio']?.toString() ?? '';

      _experienceController.text =
          (data['yearsOfExperience'] ?? 0).toString();

      _serviceAreaController.text =
          data['serviceArea']?.toString() ?? '';

           setState(() {
        _avatarStoragePath = avatarPath.isEmpty
            ? null
            : avatarPath;
        _avatarUrl = avatarUrl;
        _isLoading = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _loadError = error
            .toString()
            .replaceFirst('Exception: ', '');
      });
    }
  }


  Future<void> _pickAvatar() async {
    try {
      final image = await _avatarService.pickAvatar();

      if (image == null) return;

      final imageBytes = await image.readAsBytes();

      if (!mounted) return;

      setState(() {
        _selectedAvatar = image;
        _selectedAvatarBytes = imageBytes;
      });
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }



  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final experience =
        int.tryParse(_experienceController.text.trim());

    if (experience == null) {
      _showMessage('Enter a valid number of years.');
      return;
    }

    setState(() {
      _isSaving = true;
      _isUploadingAvatar = _selectedAvatar != null;
    });

    String? uploadedAvatarPath;

    try {
      // 1. Upload the selected photo to Supabase.
      if (_selectedAvatar != null) {
        uploadedAvatarPath =
            await _avatarService.uploadAvatar(_selectedAvatar!);
      }

      if (!mounted) return;

      setState(() => _isUploadingAvatar = false);

      // 2. Save the driver's existing profile information.
      await _driverService.updateDriverProfile(
        fullName: _nameController.text,
        mobileNumber: _mobileController.text,
        driverBio: _bioController.text,
        yearsOfExperience: experience,
        serviceArea: _serviceAreaController.text,
      );

      // 3. Save the new avatar path in Firestore.
      if (uploadedAvatarPath != null) {
        await _driverService.updateDriverAvatar(
          uploadedAvatarPath,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your profile has been updated.'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        error.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _isUploadingAvatar = false;
        });
      }
    }
  }


  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: TriCoraTheme.red,
      ),
    );
  }

  Widget _sectionHeading(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: TriCoraTheme.navy,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: TriCoraTheme.muted,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _field({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    int maxLines = 1,
    int? maxLength,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: TriCoraTheme.navy,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          maxLength: maxLength,
          keyboardType: keyboardType,
          validator: validator,
          textCapitalization:
              maxLines > 1
                  ? TextCapitalization.sentences
                  : TextCapitalization.words,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, size: 20),
            alignLabelWithHint: maxLines > 1,
            counterStyle: const TextStyle(
              color: TriCoraTheme.muted,
              fontSize: 10,
            ),
          ),
        ),
      ],
    );
  }


  Widget _buildAvatarPicker() {
    ImageProvider? imageProvider;

    if (_selectedAvatarBytes != null) {
      imageProvider = MemoryImage(_selectedAvatarBytes!);
    } else if (_avatarUrl != null) {
      imageProvider = NetworkImage(_avatarUrl!);
    }

    return Center(
      child: Column(
        children: [
          CircleAvatar(
            radius: 52,
            backgroundColor: TriCoraTheme.page,
            backgroundImage: imageProvider,
            child: imageProvider == null
                ? const Icon(
                    Icons.person,
                    size: 48,
                    color: TriCoraTheme.muted,
                  )
                : null,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _isSaving || _isUploadingAvatar
                ? null
                : _pickAvatar,
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('Change Profile Photo'),
          ),
          const Text(
            'JPG, PNG, or WEBP · Maximum 5 MB',
            style: TextStyle(
              fontSize: 11,
              color: TriCoraTheme.muted,
            ),
          ),
        ],
      ),
    );
  }


  Widget _readOnlyNotice() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: TriCoraTheme.red.withValues(alpha: 0.12),
        ),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lock_outline,
            color: TriCoraTheme.red,
            size: 20,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Your email, registered vehicle, plate number, and verification status cannot be changed here. Contact the Terminal Operator if these details need correction.',
              style: TextStyle(
                color: TriCoraTheme.navy,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TriCoraTheme.page,
      appBar: AppBar(
        title: const Text('Edit Profile'),
        backgroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: TriCoraTheme.red,
              ),
            )
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: TriCoraTheme.red,
                          size: 42,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _loadError!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: () {
                            setState(() {
                              _isLoading = true;
                              _loadError = null;
                            });
                            _loadProfile();
                          },
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: TriCoraTheme.border,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            _buildAvatarPicker(),
const SizedBox(height: 20),
                            _sectionHeading(
                              'Personal Information',
                              'Keep your contact details up to date.',
                            ),
                            const SizedBox(height: 20),
                            _field(
                              label: 'Full Name',
                              hint: 'Enter your full name',
                              controller: _nameController,
                              icon: Icons.person_outline,
                              maxLength: 100,
                              validator: (value) {
                                if (value == null ||
                                    value.trim().length < 2) {
                                  return 'Enter your full name.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            _field(
                              label: 'Mobile Number',
                              hint: 'Enter your mobile number',
                              controller: _mobileController,
                              icon: Icons.phone_outlined,
                              keyboardType: TextInputType.phone,
                              validator: (value) {
                                if (value == null ||
                                    value.trim().length < 7) {
                                  return 'Enter a valid mobile number.';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: TriCoraTheme.border,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            _sectionHeading(
                              'Driver Information',
                              'Help passengers learn more about you.',
                            ),
                            const SizedBox(height: 20),
                            _field(
                              label: 'Driver Introduction',
                              hint:
                                  'Introduce yourself to your passengers...',
                              controller: _bioController,
                              icon: Icons.edit_note_outlined,
                              maxLines: 4,
                              maxLength: 500,
                            ),
                            const SizedBox(height: 16),
                            _field(
                              label: 'Years of Experience',
                              hint: 'Example: 3',
                              controller: _experienceController,
                              icon: Icons.work_history_outlined,
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                final years =
                                    int.tryParse(value?.trim() ?? '');

                                if (years == null ||
                                    years < 0 ||
                                    years > 60) {
                                  return 'Enter a number from 0 to 60.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            _field(
                              label: 'Service Area',
                              hint: 'Example: Bongao Proper',
                              controller: _serviceAreaController,
                              icon: Icons.location_on_outlined,
                              maxLength: 100,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _readOnlyNotice(),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed:
                              _isSaving ? null : _saveProfile,
                          icon: _isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: Text(
                            _isSaving
                                ? 'Saving Profile...'
                                : 'Save Changes',
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
    );
  }
}
