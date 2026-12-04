import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/api/api_exception.dart';
import '../data/school_repository.dart';

/// "We couldn't find your school" → a request the Vecion team reviews in the
/// Super Admin dashboard. Once they create the school, the proprietor is
/// emailed their login details.
class RequestSchoolScreen extends ConsumerStatefulWidget {
  final String initialSchoolName;
  const RequestSchoolScreen({super.key, this.initialSchoolName = ''});

  @override
  ConsumerState<RequestSchoolScreen> createState() => _RequestSchoolScreenState();
}

const _schoolTypes = [
  'Nursery & Primary',
  'Secondary',
  'Nursery, Primary & Secondary',
  'Other',
];

const _studentCounts = ['Under 100', '100 – 300', '300 – 700', 'Over 700'];

const _nigerianStates = [
  'Abia', 'Adamawa', 'Akwa Ibom', 'Anambra', 'Bauchi', 'Bayelsa', 'Benue', 'Borno',
  'Cross River', 'Delta', 'Ebonyi', 'Edo', 'Ekiti', 'Enugu', 'FCT – Abuja', 'Gombe',
  'Imo', 'Jigawa', 'Kaduna', 'Kano', 'Katsina', 'Kebbi', 'Kogi', 'Kwara', 'Lagos',
  'Nasarawa', 'Niger', 'Ogun', 'Ondo', 'Osun', 'Oyo', 'Plateau', 'Rivers', 'Sokoto',
  'Taraba', 'Yobe', 'Zamfara',
];

/// Matches the backend's REQUESTER_ROLES.
const _roles = <String, String>{
  'proprietor': 'Proprietor / Owner',
  'administrator': 'School administrator',
  'teacher': 'Teacher',
  'parent': 'Parent',
  'student': 'Student',
  'other': 'Other',
};

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
final _phonePattern = RegExp(r'^\+?[0-9 ()-]{7,20}$');

class _RequestSchoolScreenState extends ConsumerState<RequestSchoolScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _schoolName = TextEditingController(text: widget.initialSchoolName);
  final _address = TextEditingController();
  final _city = TextEditingController();
  final _schoolEmail = TextEditingController();
  final _schoolPhone = TextEditingController();
  final _propFirst = TextEditingController();
  final _propLast = TextEditingController();
  final _propEmail = TextEditingController();
  final _propPhone = TextEditingController();
  final _yourName = TextEditingController();
  final _yourEmail = TextEditingController();
  final _message = TextEditingController();

  String? _schoolType;
  String? _state;
  String? _studentCount;
  String _role = 'proprietor';
  bool _submitting = false;
  String? _error;
  String? _successMessage;

  @override
  void dispose() {
    for (final c in [
      _schoolName, _address, _city, _schoolEmail, _schoolPhone, _propFirst, _propLast,
      _propEmail, _propPhone, _yourName, _yourEmail, _message,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? v, String label) =>
      (v == null || v.trim().isEmpty) ? '$label is required' : null;

  String? _email(String? v, String label) {
    final req = _required(v, label);
    if (req != null) return req;
    return _emailPattern.hasMatch(v!.trim()) ? null : 'Enter a valid email address';
  }

  String? _phone(String? v, {required bool required}) {
    if (v == null || v.trim().isEmpty) return required ? 'Phone number is required' : null;
    return _phonePattern.hasMatch(v.trim()) ? null : 'Enter a valid phone number';
  }

  String? _trimmedOrNull(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _submitting = true;
      _error = null;
    });
    final isProprietor = _role == 'proprietor';
    final body = <String, dynamic>{
      'schoolName': _schoolName.text.trim(),
      'schoolType': ?_schoolType,
      'addressStreet': ?_trimmedOrNull(_address),
      'addressCity': _city.text.trim(),
      'addressState': _state,
      'country': 'Nigeria',
      'schoolEmail': _schoolEmail.text.trim(),
      'schoolPhone': ?_trimmedOrNull(_schoolPhone),
      'proprietorFirstName': _propFirst.text.trim(),
      'proprietorLastName': _propLast.text.trim(),
      'proprietorEmail': _propEmail.text.trim(),
      'proprietorPhone': _propPhone.text.trim(),
      'requesterRole': _role,
      if (!isProprietor) 'requesterName': _yourName.text.trim(),
      if (!isProprietor) 'requesterEmail': _yourEmail.text.trim(),
      'studentCount': ?_studentCount,
      'message': ?_trimmedOrNull(_message),
    };

    try {
      final message = await ref.read(schoolRepositoryProvider).requestSchool(body);
      if (mounted) setState(() => _successMessage = message);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not send your request. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Request your school')),
      body: SafeArea(
        child: _successMessage != null ? _buildSuccess(context) : _buildForm(context),
      ),
    );
  }

  Widget _buildSuccess(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(color: primary.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(Icons.mark_email_read_outlined, color: primary, size: 40),
            ),
            const SizedBox(height: 20),
            const Text('Request sent!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(_successMessage!, textAlign: TextAlign.center, style: const TextStyle(color: kGreyColor)),
            const SizedBox(height: 8),
            Text(
              'Once the Vecion team sets up ${_schoolName.text.trim()}, ${_propEmail.text.trim()} will receive the login details.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: kGreyColor, fontSize: 13),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Back to school search'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final isProprietor = _role == 'proprietor';
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          const Text(
            "Tell us about your school and we'll set it up on Vecion. The proprietor will get an email with their login details once it's ready.",
            style: TextStyle(color: kGreyColor),
          ),

          const _SectionTitle('About the school'),
          _field(_schoolName, 'School name', validator: (v) => _required(v, 'School name'),
              capitalization: TextCapitalization.words),
          _dropdown('School type', _schoolType, _schoolTypes, (v) => setState(() => _schoolType = v)),
          _field(_address, 'Street address (optional)', capitalization: TextCapitalization.words),
          _field(_city, 'City / Town', validator: (v) => _required(v, 'City'), capitalization: TextCapitalization.words),
          _dropdown('State', _state, _nigerianStates, (v) => setState(() => _state = v),
              validator: (v) => v == null ? 'State is required' : null),
          _field(_schoolEmail, 'School email', keyboard: TextInputType.emailAddress,
              validator: (v) => _email(v, 'School email')),
          _field(_schoolPhone, 'School phone (optional)', keyboard: TextInputType.phone,
              validator: (v) => _phone(v, required: false)),
          _dropdown('Number of students (optional)', _studentCount, _studentCounts,
              (v) => setState(() => _studentCount = v)),

          const _SectionTitle('Proprietor / school owner'),
          Row(
            children: [
              Expanded(
                child: _field(_propFirst, 'First name', validator: (v) => _required(v, 'First name'),
                    capitalization: TextCapitalization.words),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _field(_propLast, 'Last name', validator: (v) => _required(v, 'Last name'),
                    capitalization: TextCapitalization.words),
              ),
            ],
          ),
          _field(_propEmail, 'Proprietor email', keyboard: TextInputType.emailAddress,
              helper: 'Login details will be sent to this email',
              validator: (v) => _email(v, 'Proprietor email')),
          _field(_propPhone, 'Proprietor phone', keyboard: TextInputType.phone,
              validator: (v) => _phone(v, required: true)),

          const _SectionTitle('About you'),
          const Text('I am the school\'s…', style: TextStyle(color: kGreyColor)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _roles.entries
                .map(
                  (e) => ChoiceChip(
                    label: Text(e.value),
                    selected: _role == e.key,
                    onSelected: (_) => setState(() => _role = e.key),
                  ),
                )
                .toList(),
          ),
          if (!isProprietor) ...[
            const SizedBox(height: 12),
            _field(_yourName, 'Your full name', validator: (v) => _required(v, 'Your name'),
                capitalization: TextCapitalization.words),
            _field(_yourEmail, 'Your email', keyboard: TextInputType.emailAddress,
                helper: "We'll let you know when the school is added",
                validator: (v) => _email(v, 'Your email')),
          ],
          const SizedBox(height: 12),
          _field(_message, 'Anything else we should know? (optional)', maxLines: 3),

          if (_error != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(_error!, style: const TextStyle(color: Color(0xFFB91C1C))),
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: Text(_submitting ? 'Sending…' : 'Send request'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? Function(String?)? validator,
    TextInputType? keyboard,
    String? helper,
    int maxLines = 1,
    TextCapitalization capitalization = TextCapitalization.none,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: maxLines > 1 ? TextInputType.multiline : keyboard,
        textCapitalization: capitalization,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _dropdown(
    String label,
    String? value,
    List<String> items,
    ValueChanged<String?> onChanged, {
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        validator: validator,
        items: items.map((i) => DropdownMenuItem(value: i, child: Text(i))).toList(),
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
    );
  }
}
