import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../services/onboarding_service.dart';
import '../../services/auth_service.dart';

class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  bool _isLoadingStatus = true;

  @override
  void initState() {
    super.initState();
    _checkAccessAndStatus();
  }

  Future<void> _checkAccessAndStatus() async {
    final isAdmin = await AuthService.isAdmin();
    if (isAdmin && mounted) {
      Navigator.pushReplacementNamed(context, '/main');
      return;
    }

    // Fetch current onboarding status
    try {
      final status = await OnboardingService.getOnboardingStatus();
      if (!mounted) return;

      final onboardingStatus = status['onboarding_status'];
      final otpVerified = status['otp_verified'] == true;
      final termsAccepted = status['terms_accepted'] == true;

      int initialStep = 0;
      if (onboardingStatus == 'DETAILS_COMPLETED') {
        initialStep = 1;
      } else if (onboardingStatus == 'DOCS_UPLOADED' || (onboardingStatus == 'OTP_VERIFIED' && !otpVerified)) {
        initialStep = 2;
      } else if (onboardingStatus == 'OTP_VERIFIED' || (onboardingStatus == 'UNDER_REVIEW' && !termsAccepted)) {
        initialStep = 2; // Step 3 is Agreement + OTP
      } else if (onboardingStatus == 'UNDER_REVIEW' || onboardingStatus == 'APPROVED' || onboardingStatus == 'REJECTED') {
        // If already submitted, approved or rejected, they should be at dashboard
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/main');
          return;
        }
      }

      setState(() {
        _currentStep = initialStep;
        _isLoadingStatus = false;
      });

      if (initialStep > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _pageController.jumpToPage(initialStep);
        });
      }
    } catch (e) {
      setState(() => _isLoadingStatus = false);
    }
  }

  // Step 1: Personal Info
  File? _profileImage;
  final _formKey = GlobalKey<FormState>();
  final _dobController = TextEditingController();
  String? _selectedGender;
  final _addressController = TextEditingController();
  final _countryController = TextEditingController(text: 'India');
  final _stateController = TextEditingController();
  final _cityController = TextEditingController();
  final _postalCodeController = TextEditingController();

  // Step 2: KYC Documents
  final Map<String, File?> _kycFiles = {
    'Aadhaar Front': null,
    'Aadhaar Back': null,
    'PAN Card': null,
    'Address Proof': null,
    'Bank Passbook / Cancelled Cheque': null,
    'Photograph': null,
    'Highest Qualification Certificate': null,
    'Passport (optional)': null,
    'KYC Declaration Form': null,
  };

  // Step 3: Agreement + OTP
  bool _agreedToTerms = false;
  final _otpController = TextEditingController();
  int _resendTimer = 30;
  Timer? _timer;

  @override
  void dispose() {
    _pageController.dispose();
    _dobController.dispose();
    _addressController.dispose();
    _countryController.dispose();
    _stateController.dispose();
    _cityController.dispose();
    _postalCodeController.dispose();
    _otpController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep < 3) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep++);
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep--);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingStatus) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Partner Onboarding'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          _buildStepIndicator(),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildPersonalInfoStep(),
                _buildKycDocumentsStep(),
                _buildAgreementOtpStep(),
                _buildCompleteStep(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.p16),
      color: Colors.white,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(4, (index) {
          bool isCompleted = index < _currentStep;
          bool isCurrent = index == _currentStep;
          return Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCompleted || isCurrent
                      ? AppColors.purple
                      : Colors.grey.shade300,
                ),
                child: Center(
                  child: isCompleted
                      ? const Icon(Icons.check, color: Colors.white, size: 16)
                      : Text(
                          '${index + 1}',
                          style: TextStyle(
                            color: isCurrent ? Colors.white : Colors.grey,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              if (index < 3)
                Container(
                  width: 40,
                  height: 2,
                  color: isCompleted ? AppColors.purple : Colors.grey.shade300,
                ),
            ],
          );
        }),
      ),
    );
  }

  // --- Step 1: Personal Info ---
  Widget _buildPersonalInfoStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSizes.p16),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.r12)),
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.p16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Personal Information',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSizes.p20),
                Center(
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: Colors.grey.shade200,
                        backgroundImage: _profileImage != null ? FileImage(_profileImage!) : null,
                        child: _profileImage == null
                            ? const Icon(Icons.person, size: 50, color: Colors.grey)
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: _pickProfileImage,
                          child: const CircleAvatar(
                            radius: 18,
                            backgroundColor: AppColors.purple,
                            child: Icon(Icons.camera_alt, color: Colors.white, size: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.p20),
                _buildTextField('Date of Birth', _dobController, readOnly: true, onTap: _selectDate),
                const SizedBox(height: AppSizes.p16),
                _buildDropdownField('Gender', ['Male', 'Female', 'Other'], _selectedGender, (val) {
                  setState(() => _selectedGender = val);
                }),
                const SizedBox(height: AppSizes.p16),
                _buildTextField('Address', _addressController, maxLines: 3),
                const SizedBox(height: AppSizes.p16),
                _buildTextField('Country', _countryController, readOnly: true),
                const SizedBox(height: AppSizes.p16),
                _buildTextField('State', _stateController),
                const SizedBox(height: AppSizes.p16),
                _buildTextField('City', _cityController),
                const SizedBox(height: AppSizes.p16),
                _buildTextField('Postal Code', _postalCodeController, keyboardType: TextInputType.number),
                const SizedBox(height: AppSizes.p24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _savePersonalInfo,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.purple,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.r8)),
                    ),
                    child: const Text('Save & Continue', style: TextStyle(color: Colors.white, fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- Step 2: KYC Documents ---
  Widget _buildKycDocumentsStep() {
    if (_isUploading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Uploading documents...'),
          ],
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(AppSizes.p16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: AppSizes.p12,
              mainAxisSpacing: AppSizes.p12,
              childAspectRatio: 0.85,
            ),
            itemCount: _kycFiles.length,
            itemBuilder: (context, index) {
              String label = _kycFiles.keys.elementAt(index);
              File? file = _kycFiles[label];
              return _buildKycItem(label, file);
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSizes.p16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _previousStep,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.r8)),
                  ),
                  child: const Text('Back'),
                ),
              ),
              const SizedBox(width: AppSizes.p16),
              Expanded(
                child: ElevatedButton(
                  onPressed: _submitKycDocuments,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.purple,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.r8)),
                  ),
                  child: const Text('Submit & Continue', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKycItem(String label, File? file) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.p8),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(AppSizes.r8),
        color: Colors.white,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSizes.p8),
          if (file != null)
            const Icon(Icons.check_circle, color: AppColors.success, size: 30)
          else
            const Icon(Icons.upload_file, color: Colors.grey, size: 30),
          const SizedBox(height: AppSizes.p8),
          if (file != null)
            Text(
              file.path.split('/').last,
              style: const TextStyle(fontSize: 10, color: Colors.grey),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          const SizedBox(height: AppSizes.p4),
          ElevatedButton(
            onPressed: () => _pickKycFile(label),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey.shade100,
              foregroundColor: AppColors.purple,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
              minimumSize: const Size(0, 30),
            ),
            child: Text(file == null ? 'Choose File' : 'Change', style: const TextStyle(fontSize: 11)),
          ),
        ],
      ),
    );
  }

  // --- Step 3: Agreement + OTP ---
  Widget _buildAgreementOtpStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSizes.p16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Declaration & Verification',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: AppSizes.p16),
          Container(
            height: 150,
            width: double.infinity,
            padding: const EdgeInsets.all(AppSizes.p12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(AppSizes.r8),
              color: Colors.grey.shade50,
            ),
            child: const SingleChildScrollView(
              child: Text(
                'I hereby declare that the information provided is true and correct to the best of my knowledge. I understand that any discrepancy found may lead to immediate rejection of my application and termination of my partnership with Global Minds India (GEP). I also agree to the terms and conditions of the partnership agreement.',
                style: TextStyle(fontSize: 13, color: Colors.black87),
              ),
            ),
          ),
          const SizedBox(height: AppSizes.p16),
          Row(
            children: [
              Checkbox(
                value: _agreedToTerms,
                onChanged: (val) => setState(() => _agreedToTerms = val ?? false),
                activeColor: AppColors.purple,
              ),
              const Expanded(
                child: Text('I agree to the declaration and terms & conditions.'),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.p24),
          const Text('Verification OTP', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSizes.p8),
          TextField(
            controller: _otpController,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: InputDecoration(
              hintText: 'Enter 6-digit OTP',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppSizes.r8)),
              counterText: '',
            ),
          ),
          const SizedBox(height: AppSizes.p8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _resendTimer > 0 ? 'Resend in ${_resendTimer}s' : 'Didn\'t receive OTP?',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
              TextButton(
                onPressed: _resendTimer == 0 ? _resendOtp : null,
                child: const Text('Resend OTP'),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.p32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _agreedToTerms ? _verifyAndContinue : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.purple,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.r8)),
              ),
              child: const Text('Verify & Continue', style: TextStyle(color: Colors.white, fontSize: 16)),
            ),
          ),
          const SizedBox(height: AppSizes.p16),
          Center(
            child: TextButton(
              onPressed: _previousStep,
              child: const Text('Back to Documents'),
            ),
          ),
        ],
      ),
    );
  }

  // --- Step 4: Complete ---
  Widget _buildCompleteStep() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.p24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, color: AppColors.success, size: 100),
            const SizedBox(height: AppSizes.p24),
            const Text(
              'KYC Submitted Successfully',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSizes.p16),
            const Text(
              'Your documents have been submitted for review. Our team will verify them within 24-48 hours. You will be notified once approved.',
              style: TextStyle(color: Colors.grey, fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSizes.p48),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pushNamedAndRemoveUntil(context, '/main', (route) => false),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.purple,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.r8)),
                ),
                child: const Text('Go to Home', style: TextStyle(color: Colors.white, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Helper Methods ---
  Widget _buildTextField(String label, TextEditingController controller,
      {bool readOnly = false, VoidCallback? onTap, int maxLines = 1, TextInputType? keyboardType}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          readOnly: readOnly,
          onTap: onTap,
          maxLines: maxLines,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: 'Enter $label',
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppSizes.r8)),
            filled: true,
            fillColor: readOnly ? Colors.grey.shade100 : Colors.white,
          ),
          validator: (val) => val == null || val.isEmpty ? 'Required' : null,
        ),
      ],
    );
  }

  Widget _buildDropdownField(String label, List<String> items, String? value, Function(String?) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: value,
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: 'Select $label',
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppSizes.r8)),
          ),
          validator: (val) => val == null ? 'Required' : null,
        ),
      ],
    );
  }

  // --- Actions ---
  Future<void> _pickProfileImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() => _profileImage = File(pickedFile.path));
    }
  }

  Future<void> _selectDate() async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _dobController.text = DateFormat('yyyy-MM-dd').format(picked));
    }
  }

  Future<void> _pickKycFile(String label) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (result != null) {
      setState(() => _kycFiles[label] = File(result.files.single.path!));
    }
  }

  Future<void> _savePersonalInfo() async {
    if (!_formKey.currentState!.validate()) return;
    
    try {
      await OnboardingService.savePersonalInfo({
        'date_of_birth': _dobController.text,
        'gender': _selectedGender,
        'address': _addressController.text,
        'country': _countryController.text,
        'state': _stateController.text,
        'city': _cityController.text,
        'postal_code': _postalCodeController.text,
      });
      _nextStep();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  bool _isUploading = false;

  Future<File> _compressFile(File file) async {
    final filePath = file.absolute.path;
    final extension = p.extension(filePath).toLowerCase();
    
    // Only compress images
    if (extension != '.jpg' && extension != '.jpeg' && extension != '.png') {
      return file;
    }

    final size = await file.length();
    // Only compress if larger than 2MB
    if (size < 2 * 1024 * 1024) return file;

    final tempDir = await getTemporaryDirectory();
    final targetPath = p.join(tempDir.path, "${DateTime.now().millisecondsSinceEpoch}$extension");

    final result = await FlutterImageCompress.compressAndGetFile(
      filePath,
      targetPath,
      quality: 70,
    );

    if (result == null) return file;
    return File(result.path);
  }

  Future<void> _submitKycDocuments() async {
    // Check if all non-optional files are uploaded
    bool allUploaded = true;
    _kycFiles.forEach((key, value) {
      if (value == null && !key.contains('optional')) allUploaded = false;
    });

    if (!allUploaded) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please upload all required documents')),
      );
      return;
    }

    setState(() => _isUploading = true);

    try {
      Map<String, File> filesToUpload = {};
      
      // Compress and prepare files
      for (var entry in _kycFiles.entries) {
        if (entry.value != null) {
          final compressed = await _compressFile(entry.value!);
          filesToUpload[entry.key.toLowerCase().replaceAll(' ', '_').replaceAll('/', '_')] = compressed;
        }
      }

      if (filesToUpload.isNotEmpty) {
        await OnboardingService.uploadKycDocuments(filesToUpload);
      }
      
      // SUCCESS: Only continue if upload finishes without error
      _nextStep();
      _sendOnboardingOtp(); // Trigger OTP send when moving to Step 3
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _sendOnboardingOtp() async {
    try {
      await AuthService.sendOtp();
      _startOtpTimer();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to send OTP')));
    }
  }

  void _startOtpTimer() {
    setState(() => _resendTimer = 30);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendTimer == 0) {
        timer.cancel();
      } else {
        setState(() => _resendTimer--);
      }
    });
  }

  void _resendOtp() {
    _sendOnboardingOtp();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('OTP resent successfully')));
  }

  Future<void> _verifyAndContinue() async {
    if (_otpController.text.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter 6-digit OTP')));
      return;
    }

    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please accept the declaration and terms')));
      return;
    }

    try {
      // 1. Verify OTP manually
      await OnboardingService.verifyOtp(_otpController.text);
      
      // 2. Accept Terms manually
      await OnboardingService.acceptTerms();
      
      // 3. Continue to Success Step
      _nextStep();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Verification failed: ${e.toString()}')));
    }
  }
}
