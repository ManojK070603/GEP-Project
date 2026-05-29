import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';

/// Schedule Meeting Page - Web-style UI with section-wise white cards
class ScheduleMeetingPage extends StatefulWidget {
  final String? leadId;
  final String? studentName;
  final String? studentEmail;
  final String? studentPhone;

  const ScheduleMeetingPage({
    super.key,
    this.leadId,
    this.studentName,
    this.studentEmail,
    this.studentPhone,
  });

  @override
  State<ScheduleMeetingPage> createState() => _ScheduleMeetingPageState();
}

class _ScheduleMeetingPageState extends State<ScheduleMeetingPage> {
  // Form controllers
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _studentEmailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _agendaController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _meetingLinkController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  // State variables
  String? _selectedMeetingType;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String _selectedDuration = "1";
  String _selectedMinutes = "0";
  String _selectedTimezone = "GMT+5:30";
  String? _selectedTitleType;
  List<Map<String, dynamic>> _leads = [];
  Map<String, dynamic>? _selectedLead;

  @override
  void initState() {
    super.initState();
    _loadLeads();
    if (widget.leadId != null) {
      _selectedLead = {
        'id': widget.leadId,
        'lead_name': widget.studentName,
        'email': widget.studentEmail,
        'phone': widget.studentPhone,
      };
      _studentEmailController.text = widget.studentEmail ?? '';
      _phoneController.text = widget.studentPhone ?? '';
    }
  }

  Future<void> _loadLeads() async {
    try {
      final apiClient = ApiClient.instance;
      final response = await apiClient.get('leads/mine');

      setState(() {
        _leads = List<Map<String, dynamic>>.from(response['data'] ?? []).map((l) {
          // Normalize for UI consumption
          return {
            ...l,
            'phone': l['mobile'],
          };
        }).toList();
      });
    } catch (e) {
      debugPrint('Error loading leads: $e');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _studentEmailController.dispose();
    _phoneController.dispose();
    _agendaController.dispose();
    _notesController.dispose();
    _meetingLinkController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  /// Build custom text field
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hintText,
    bool isMultiline = false,
    int maxLines = 1,
    bool enabled = true,
  }) {
    return TextField(
      controller: controller,
      maxLines: isMultiline ? maxLines : 1,
      minLines: isMultiline ? maxLines : 1,
      enabled: enabled,
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        filled: true,
        fillColor: enabled ? Colors.white : Colors.grey.shade100,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFEC407A), width: 2), // Pink on focus
        ),
        labelStyle: const TextStyle(
          color: Color(0xFF7B1FA2), // Purple label
          fontWeight: FontWeight.w500,
        ),
        floatingLabelBehavior: FloatingLabelBehavior.auto,
      ),
      style: const TextStyle(color: Colors.black87),
      cursorColor: const Color(0xFF7B1FA2), // Purple cursor
    );
  }

  /// Build meeting type card
  Widget _buildMeetingTypeCard(String type, String title) {
    final isSelected = _selectedMeetingType == type;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedMeetingType = type;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? const Color(0xFF7B1FA2) : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
          color: isSelected ? const Color(0xFF7B1FA2).withAlpha(20) : Colors.white,
        ),
        child: Column(
          children: [
            Icon(
              type == "in-person" ? Icons.person : Icons.videocam,
              color: isSelected ? const Color(0xFF7B1FA2) : Colors.grey,
              size: 24,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: isSelected ? const Color(0xFF7B1FA2) : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build date picker button
  Widget _buildDatePickerButton() {
    return GestureDetector(
      onTap: () async {
        final DateTime? picked = await showDatePicker(
          context: context,
          initialDate: _selectedDate ?? DateTime.now(),
          firstDate: DateTime.now(),
          lastDate: DateTime(2030),
        );
        if (picked != null) {
          setState(() {
            _selectedDate = picked;
          });
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
          color: Colors.white,
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today, color: Color(0xFF7B1FA2)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _selectedDate != null
                    ? "${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}"
                    : "Select Date",
                style: TextStyle(
                  color: _selectedDate != null ? Colors.black87 : Colors.grey.shade600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build time picker button
  Widget _buildTimePickerButton() {
    return GestureDetector(
      onTap: () async {
        final TimeOfDay? picked = await showTimePicker(
          context: context,
          initialTime: _selectedTime ?? TimeOfDay.now(),
        );
        if (picked != null) {
          setState(() {
            _selectedTime = picked;
          });
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
          color: Colors.white,
        ),
        child: Row(
          children: [
            const Icon(Icons.access_time, color: Color(0xFF7B1FA2)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _selectedTime != null
                    ? _selectedTime!.format(context)
                    : "Select Time",
                style: TextStyle(
                  color: _selectedTime != null ? Colors.black87 : Colors.grey.shade600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build duration/minutes dropdown
  Widget _buildDurationDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedDuration,
      onChanged: (value) {
        if (value != null) {
          setState(() {
            _selectedDuration = value;
          });
        }
      },
      items: List.generate(24, (i) => (i + 1).toString()).map((duration) {
        return DropdownMenuItem(
          value: duration,
          child: Text("$duration h"),
        );
      }).toList(),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
    );
  }

  /// Build minutes dropdown
  Widget _buildMinutesDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedMinutes,
      onChanged: (value) {
        if (value != null) {
          setState(() {
            _selectedMinutes = value;
          });
        }
      },
      items: ["0", "15", "30", "45"].map((minutes) {
        return DropdownMenuItem(
          value: minutes,
          child: Text("$minutes m"),
        );
      }).toList(),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
    );
  }

  /// Build timezone dropdown
  Widget _buildTimezoneDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedTimezone,
      onChanged: (value) {
        if (value != null) {
          setState(() {
            _selectedTimezone = value;
          });
        }
      },
      items: ["GMT+5:30", "GMT+0:00", "GMT-5:00", "GMT-8:00"].map((tz) {
        return DropdownMenuItem(
          value: tz,
          child: Text(tz),
        );
      }).toList(),
      decoration: InputDecoration(
        labelText: "Timezone",
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        labelStyle: const TextStyle(color: Color(0xFF7B1FA2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
    );
  }

  Future<void> _createMeeting() async {
    if (_selectedLead == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a student')),
      );
      return;
    }

    if (_selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select date and time')),
      );
      return;
    }

    try {
      final apiClient = ApiClient();

      final String formattedDate = "${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}";
      final String formattedTime = "${_selectedTime!.hour.toString().padLeft(2, '0')}:${_selectedTime!.minute.toString().padLeft(2, '0')}";

      final meetingData = {
        "lead_id": _selectedLead!['id'],
        "meeting_type": "consultation",
        "meeting_mode": "online",
        "meeting_date": formattedDate,
        "meeting_time": formattedTime,
        "duration_minutes": 60,
        "timezone": "Asia/Kolkata",
        "notes": _notesController.text
      };

      final response = await apiClient.post(
        'meetings',
        data: meetingData,
      );

      if (!mounted) return;

      if (response['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Meeting scheduled successfully')),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(response['message'] ?? 'Error scheduling meeting')),
        );
      }
    } catch (e) {
      debugPrint("Meeting creation error: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error scheduling meeting')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF7B1FA2)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Schedule a Meeting",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          children: [
            // Section 1: Title + Meeting Type
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 12,
                    color: Colors.black.withAlpha(15),
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Meeting Type",
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedTitleType,
                    onChanged: (value) {
                      setState(() {
                        _selectedTitleType = value;
                      });
                    },
                    items: ["Counselling Call", "Admission Discussion", "Career Guidance", "Other"]
                        .map((type) {
                      return DropdownMenuItem(
                        value: type,
                        child: Text(type),
                      );
                    }).toList(),
                    decoration: InputDecoration(
                      hintText: "Select meeting type",
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    "Meeting Mode",
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildMeetingTypeCard("in-person", "Face to Face\n(In-Person)"),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildMeetingTypeCard("online", "Remote\n(Online)"),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Section 2: Date & Time
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 12,
                    color: Colors.black.withAlpha(15),
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Date & Time",
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 1,
                        child: _buildDatePickerButton(),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 1,
                        child: _buildTimePickerButton(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _buildDurationDropdown()),
                      const SizedBox(width: 12),
                      Expanded(child: _buildMinutesDropdown()),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildTimezoneDropdown(),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Section 3: Student Details
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 12,
                    color: Colors.black.withAlpha(15),
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Student Details",
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Autocomplete<Map<String, dynamic>>(
                    initialValue: widget.studentName != null
                        ? TextEditingValue(text: widget.studentName!)
                        : null,
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      if (textEditingValue.text.isEmpty) {
                        return const Iterable<Map<String, dynamic>>.empty();
                      }

                      return _leads.where((lead) {
                        final name = (lead['lead_name'] ?? '').toLowerCase();
                        return name.contains(textEditingValue.text.toLowerCase());
                      });
                    },
                    displayStringForOption: (option) => option['lead_name'] ?? '',
                    onSelected: (lead) {
                      setState(() {
                        _selectedLead = lead;
                        _studentEmailController.text = lead['email'] ?? '';
                        _phoneController.text = lead['phone'] ?? '';
                      });
                    },
                    fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
                      return TextField(
                        controller: controller,
                        focusNode: focusNode,
                        decoration: InputDecoration(
                          labelText: 'Student Name',
                          border: OutlineInputBorder(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    controller: _studentEmailController,
                    label: "Student Participant (Email) *",
                    hintText: "student@example.com",
                    enabled: false,
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    controller: _phoneController,
                    label: "Student Phone",
                    hintText: "Enter phone number",
                    enabled: false,
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    controller: _agendaController,
                    label: "Agenda",
                    hintText: "Meeting agenda...",
                    isMultiline: true,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    controller: _notesController,
                    label: "Notes",
                    hintText: "Additional notes...",
                    isMultiline: true,
                    maxLines: 3,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Section 4: Buttons
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 12,
                    color: Colors.black.withAlpha(15),
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 45,
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFF7B1FA2), width: 1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(10),
                          child: const Center(
                            child: Text(
                              "Cancel",
                              style: TextStyle(
                                color: Color(0xFF7B1FA2),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _createMeeting,
                      style: ButtonStyle(
                         backgroundColor: WidgetStateProperty.all(const Color(0xFF7B1FA2)),
                         foregroundColor: WidgetStateProperty.all(Colors.white),
                         minimumSize: WidgetStateProperty.all(const Size(double.infinity, 45)),
                         shape: WidgetStateProperty.all(
                           RoundedRectangleBorder(
                             borderRadius: BorderRadius.circular(10),
                           ),
                         ),
                       ),
                      child: const Text(
                        "Schedule Meeting",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
