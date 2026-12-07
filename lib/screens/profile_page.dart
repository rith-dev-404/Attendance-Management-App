// ignore_for_file: use_build_context_synchronously

import 'dart:io';

import 'package:atendease_app/screens/login_page.dart';
import 'package:atendease_app/providers/user_provider.dart';
import 'package:atendease_app/widgets/custom_text_input.dart';
import 'package:atendease_app/Core/app_color.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _positionController = TextEditingController();
  final _phoneNumberController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  File? _selectedImage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUserData();
    });
  }

  void _loadUserData() {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    _nameController.text = userProvider.userName;
    _emailController.text = userProvider.userEmail;
    _positionController.text = userProvider.userPosition;
    _phoneNumberController.text = userProvider.userPhone;
  }

  Future<void> _pickImage() async {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Take Photo'),
              onTap: () async {
                Navigator.pop(context);
                final XFile? image = await _picker.pickImage(
                  source: ImageSource.camera,
                  maxWidth: 800,
                  maxHeight: 800,
                );
                if (image != null) {
                  setState(() {
                    _selectedImage = File(image.path);
                  });
                  _updateProfilePicture();
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Photo '),
              onTap: () async {
                Navigator.pop(context);
                final XFile? image = await _picker.pickImage(
                  source: ImageSource.gallery,
                  maxWidth: 800,
                  maxHeight: 800,
                );
                if (image != null) {
                  setState(() {
                    _selectedImage = File(image.path);
                  });
                  _updateProfilePicture();
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateProfilePicture() async {
    if (_selectedImage == null) return;

    final userProvider = Provider.of<UserProvider>(context, listen: false);

    final success = await userProvider.updateProfile(
      filePath: _selectedImage!.path,
    );

    if (!mounted) return;

    if (success) {
      await userProvider.fetchProfile();
      setState(() {
        _selectedImage = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile picture updated!'),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(userProvider.error ?? 'Failed to update picture'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _positionController.dispose();
    _phoneNumberController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (_formKey.currentState!.validate()) {
      final userProvider = Provider.of<UserProvider>(context, listen: false);

      final success = await userProvider.updateProfile(
        phoneNumber: _phoneNumberController.text.trim(),
      );

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profile updated successfully!'),
              backgroundColor: AppColors.success,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(userProvider.error ?? 'Failed to update profile'),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      }
    }
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log Out'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final userProvider = Provider.of<UserProvider>(
                context,
                listen: false,
              );
              userProvider.logout();
              Navigator.of(context).pop();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (context) => const LoginScreen()),
                (route) => false,
              );
            },
            child: const Text(
              'Log Out',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<UserProvider>(
        builder: (context, userProvider, child) {
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 20),
                  _buildProfileAvatar(userProvider),
                  const SizedBox(height: 30),
                  _buildProfileForm(userProvider),
                  const SizedBox(height: 24),
                  _buildSaveButton(userProvider),
                  const SizedBox(height: 16),
                  _buildLogoutButton(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    return const Row(
      children: [
        Text(
          'My Profile',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppColors.textMain,
          ),
        ),
      ],
    );
  }

  Widget _buildProfileAvatar(UserProvider userProvider) {
    final avatarUrl = userProvider.userAvatar;
    final fullAvatarUrl = avatarUrl.startsWith('http')
        ? avatarUrl
        : ''; //Api

    // Helper booleans for clean logic reading
    final bool hasLocalImage = _selectedImage != null;
    final bool hasNetworkImage = avatarUrl.isNotEmpty;

    return Center(
      child: Stack(
        children: [
          CircleAvatar(
            radius: 50,
            // --- UI ARCHITECTURE: Fallback Background Color ---
            // A subtle grey background ensures the default icon pops well against the UI
            backgroundColor: Colors.grey.shade200, 
            
            // --- IMAGE LOGIC: Sets background image or null ---
            backgroundImage: hasLocalImage
                ? FileImage(_selectedImage!)
                : hasNetworkImage
                    ? NetworkImage(fullAvatarUrl) as ImageProvider
                    : null, // Returning null safely triggers the child widget below
            
            // --- DEFAULT STATE: Professional User Icon Fallback ---
            // If the user has neither a local nor a network image, show this clean icon
            child: (!hasLocalImage && !hasNetworkImage)
                ? const Icon(Icons.person, size: 55, color: Colors.grey)
                : null,
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: GestureDetector(
              onTap: _pickImage,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1), // Used withOpacity for safe compilation
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(Icons.edit, size: 18, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileForm(UserProvider userProvider) {
    if (userProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Form(
      key: _formKey,
      child: Column(
        children: [
          CustomTextField(
            controller: _nameController,
            readOnly: true,
            labelText: 'Full Name',
            fillColor: const Color(0xFFF0F0F0),
             style: const TextStyle(color: Colors.black87,
                                  fontWeight: FontWeight.w500,),
          ),
          const SizedBox(height: 20),
          CustomTextField(
            controller: _emailController,
            labelText: 'Email Address',
            readOnly: true,
            fillColor: const Color(0xFFF0F0F0),
            style: const TextStyle(color: Colors.black87,
                                  fontWeight: FontWeight.w500,),
          ),
          const SizedBox(height: 20),
          CustomTextField(
            controller: _positionController,
            readOnly: true, 
            labelText: 'Position',
            fillColor: const Color(0xFFF0F0F0),
            style: const TextStyle(color: Colors.black87,
                                  fontWeight: FontWeight.w500,),
          ),
          const SizedBox(height: 20),
          CustomTextField(
            controller: _phoneNumberController,
            labelText: 'Phone Number',
            fillColor: const Color(0xFFF0F0F0),
            keyboardType: TextInputType.phone,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter your phone number';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton(UserProvider userProvider) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: userProvider.isLoading ? null : _saveProfile,
        child: userProvider.isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Text('Save Changes'),
      ),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      child: TextButton(
        onPressed: _logout,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.danger,
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        child: const Text(
          'Log Out',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}