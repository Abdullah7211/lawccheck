import 'package:material_ui/material_ui.dart';

import '../edit/edit_case_screen.dart';
import '../forms/add_case_expense_screen.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_button.dart';
import '../../services/cases_service.dart';
import '../../services/documents_service.dart';
import 'package:file_picker/file_picker.dart';
import '../../services/dashboard_service.dart';
import '../../services/case_records_service.dart';

// --------------------------------------------------
// SHARED STYLES
// --------------------------------------------------

const Color _dangerColor = Color(0xFFB3261E);

TextStyle _text(
  double size,
  Color color, {
  FontWeight weight = FontWeight.w400,
  double? height,
  double? letterSpacing,
  TextDecoration? decoration,
}) {
  return TextStyle(
    color: color,
    fontSize: size,
    fontFamily: 'SF Pro',
    fontWeight: weight,
    height: height,
    letterSpacing: letterSpacing,
    decoration: decoration,
  );
}

Color _statusColorFor(String label) {
  switch (label) {
    case 'Active':
      return AppColors.statusActive;
    case 'Pending':
      return AppColors.statusPending;
    default:
      return AppColors.statusInactive;
  }
}

String _orDash(String value) => value.trim().isEmpty ? '—' : value;

// --------------------------------------------------
// MODALS  (confirm dialog + action sheet + edit note sheet)
// --------------------------------------------------

enum _ItemAction { edit, remove }

/// "Remove …?" confirmation dialog. Returns true if the user confirmed.
Future<bool> _confirmRemove(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      title: Text(
        title,
        style: _text(
          17,
          AppColors.textNavy,
          weight: FontWeight.w600,
          letterSpacing: -0.43,
        ),
      ),
      content: Text(
        message,
        style: _text(14, AppColors.textDark, height: 1.43, letterSpacing: -0.15),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text('Cancel', style: _text(14, AppColors.textMuted)),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(
            'Remove',
            style: _text(14, _dangerColor, weight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Bottom sheet with "Edit" and "Remove" rows.
Future<_ItemAction?> _showItemActions(
  BuildContext context, {
  required String title,
  required String editLabel,
  required String removeLabel,
}) {
  Widget row(BuildContext ctx, IconData icon, String label, Color color,
      _ItemAction action) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(ctx).pop(action),
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 12),
            Text(label, style: _text(15, color, letterSpacing: -0.23)),
          ],
        ),
      ),
    );
  }

  return showModalBottomSheet<_ItemAction>(
    context: context,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _text(
                17,
                AppColors.textNavy,
                weight: FontWeight.w600,
                letterSpacing: -0.43,
              ),
            ),
          ),
          row(ctx, Icons.edit_outlined, editLabel, AppColors.textDark,
              _ItemAction.edit),
          row(ctx, Icons.delete_outline_rounded, removeLabel, _dangerColor,
              _ItemAction.remove),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

/// Bottom sheet for editing a note. Returns the new text, or null if cancelled.
Future<String?> _showEditNoteSheet(BuildContext context, String initial) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: _EditNoteSheet(initial: initial),
    ),
  );
}

class _EditNoteSheet extends StatefulWidget {
  final String initial;
  const _EditNoteSheet({required this.initial});

  @override
  State<_EditNoteSheet> createState() => _EditNoteSheetState();
}

class _EditNoteSheetState extends State<_EditNoteSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final value = _controller.text.trim();
    if (value.isEmpty) return;
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Edit note',
              style: _text(
                17,
                AppColors.textNavy,
                weight: FontWeight.w600,
                letterSpacing: -0.43,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(width: 1, color: AppColors.border),
              ),
              child: TextField(
                controller: _controller,
                autofocus: true,
                minLines: 2,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                cursorColor: AppColors.textNavy,
                style: _text(15, AppColors.textDark, letterSpacing: -0.23),
                decoration: const InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(width: 1, color: AppColors.border),
                      ),
                      child: Text(
                        'Cancel',
                        style: _text(14, AppColors.textNavy, letterSpacing: -0.15),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppButton(
                    text: 'Save',
                    onPressed: _save,
                    height: 44,
                    borderRadius: 8,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------
// DATA
// --------------------------------------------------

enum _CaseTab {
  overview('Overview'),
  hearings('Hearings'),
  documents('Documents'),
  expenses('Expenses'),
  notes('Notes');

  const _CaseTab(this.label);
  final String label;
}


class _Hearing {
  final String label;
  final bool isPast;

  // Separate Hearing API record ID.
  final int? id;

  // True when this hearing comes from the Case model.
  final bool isCaseNextHearing;

  final DateTime? date;
  final TimeOfDay? time;
  final String courtName;
  final String judgeName;
  final String status;
  final String outcome;
  final String notes;

  const _Hearing(
    this.label, {
    required this.isPast,
    this.id,
    this.isCaseNextHearing = false,
    this.date,
    this.time,
    this.courtName = '',
    this.judgeName = '',
    this.status = 'scheduled',
    this.outcome = '',
    this.notes = '',
  });
}


class _CaseDocument {
  final int id;
  final String name;
  final String dateLabel;
  final Map<String, dynamic> data;

  const _CaseDocument({
    required this.id,
    required this.name,
    required this.dateLabel,
    required this.data,
  });

  factory _CaseDocument.fromJson(Map<String, dynamic> json) {
    final uploadedAt = DateTime.tryParse(
      json['uploaded_at']?.toString() ?? '',
    );

    final fileUrl = json['file']?.toString() ?? '';
    final fileName = fileUrl.split('/').last;

    return _CaseDocument(
      id: int.parse(json['id'].toString()),
      name: json['title']?.toString().trim().isNotEmpty == true
          ? json['title'].toString()
          : fileName,
      dateLabel: uploadedAt == null
          ? '—'
          : formatShortDate(uploadedAt.toLocal()),
      data: json,
    );
  }
}

// --------------------------------------------------
// SCREEN
// --------------------------------------------------

class CaseDetailsScreen extends StatefulWidget {
  final int? caseId;
  final Map<String, dynamic> caseData;
  final String title;
  final String caseNumber;
  final String client;
  final String statusLabel;
  final Color statusColor;

  const CaseDetailsScreen({
    super.key,
    required this.title,
    required this.caseNumber,
    required this.client,
    required this.statusLabel,
    required this.statusColor,
    this.caseId,
    this.caseData = const {},
  });

  @override
  State<CaseDetailsScreen> createState() => _CaseDetailsScreenState();
}

class _CaseNote {
  final int id;
  final String content;

  const _CaseNote({
    required this.id,
    required this.content,
  });
}

class _CaseDetailsScreenState extends State<CaseDetailsScreen> {
  final CasesService _casesService = CasesService();
  final DocumentsService _documentsService = DocumentsService();
  _CaseTab _tab = _CaseTab.overview;
  final DashboardService _dashboardService = DashboardService();
  final CaseRecordsService _caseRecordsService = CaseRecordsService();

  // 1 = moving to a tab on the right, -1 = moving to a tab on the left.
  int _slideDirection = 1;

  // Case fields (editable through EditCaseScreen).
  late String _title;
  late String _caseNumber;
  late String _client;
  late String _statusLabel;
  late Color _statusColor;

  // Replace all of this with real data from your repository / provider later.
  String _clientContact = '';
  String _practiceArea = '';
  String _court = '';
  String _judge = '';
  String _opposingParty = '';
  String _opposingCounsel = '';
  DateTime? _filingDate;
  String _courtRoom = '';
  DateTime? _nextHearing;
  TimeOfDay? _hearingTime;
  String _description = '';

  final List<_Hearing> _hearings = [];

  bool _hearingsLoading = false;

  final List<_CaseDocument> _documents = [];

  bool _documentsLoading = false;

  final List<CaseExpense> _expenses = [];

  final List<_CaseNote> _notes = [];

  final TextEditingController _noteController = TextEditingController();

  CaseExpense _expenseFromJson(Map<String, dynamic> json) {
  return CaseExpense(
    id: int.parse(json['id'].toString()),
    title: json['title'].toString(),
    amount: double.tryParse(json['amount'].toString()) ?? 0,
    date: DateTime.tryParse(json['date'].toString()) ?? DateTime.now(),
    category: json['category'].toString(),
    type: json['type'].toString(),
  );
}

_CaseNote _noteFromJson(Map<String, dynamic> json) {
  return _CaseNote(
    id: int.parse(json['id'].toString()),
    content: json['content'].toString(),
  );
}

String _dateForApi(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');

  return '$year-$month-$day';
}

  @override
  void initState() {
    super.initState();

    final data = widget.caseData;

    _title = widget.title;
    _caseNumber = widget.caseNumber;
    _client = widget.client;
    _statusLabel = widget.statusLabel;
    _statusColor = widget.statusColor;

    _practiceArea = data['case_type']?.toString() ?? '';
    _court = data['court_name']?.toString() ?? '';
    _description = data['description']?.toString() ?? '';

    _judge = data['judge_name']?.toString() ?? '';
    _opposingParty = data['opposing_party']?.toString() ?? '';
    _opposingCounsel = data['opposing_counsel']?.toString() ?? '';
    _courtRoom = data['court_room']?.toString() ?? '';

    final hearingTime = data['next_hearing_time'];
    if (hearingTime != null && hearingTime.toString().isNotEmpty) {
      final parts = hearingTime.toString().split(':');

      if (parts.length >= 2) {
        _hearingTime = TimeOfDay(
          hour: int.tryParse(parts[0]) ?? 0,
          minute: int.tryParse(parts[1]) ?? 0,
        );
      }
    }

    final filingDate = data['filing_date'];
    if (filingDate != null && filingDate.toString().isNotEmpty) {
      _filingDate = DateTime.tryParse(filingDate.toString());
    }

    final nextHearingDate = data['next_hearing_date'];
    if (nextHearingDate != null &&
        nextHearingDate.toString().isNotEmpty) {
      _nextHearing = DateTime.tryParse(nextHearingDate.toString());
    }
        _loadDocuments();
        _loadHearings();
        _loadCaseRecords();
  }

Future<void> _loadCaseRecords() async {
  final id = widget.caseId;
  if (id == null) return;

  try {
    final expenses = await _caseRecordsService.fetchExpenses(id);
    final notes = await _caseRecordsService.fetchNotes(id);

    if (!mounted) return;

    setState(() {
      _expenses
        ..clear()
        ..addAll(expenses.map(_expenseFromJson));

      _notes
        ..clear()
        ..addAll(notes.map(_noteFromJson));
    });
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Unable to load case expenses and notes: $e')),
    );
  }
}

Future<void> _loadHearings() async {
  final caseId = widget.caseId;

  if (caseId == null) return;

  setState(() => _hearingsLoading = true);

  final mappedHearings = <_Hearing>[];
  final seenHearings = <String>{};
  String? loadError;

  final now = DateTime.now();

  String dateKey(DateTime date, String time) {
    return '${date.year}-${date.month}-${date.day}|$time';
  }

  // 1. Add the hearing saved in the Case model.
  if (_nextHearing != null) {
    final date = _nextHearing!;

    final time = _hearingTime == null
        ? ''
        : '${_hearingTime!.hour.toString().padLeft(2, '0')}:'
            '${_hearingTime!.minute.toString().padLeft(2, '0')}';

    final timeLabel = time.isEmpty ? '' : ' · $time';
    final courtLabel = _court.isEmpty ? '' : ' · $_court';

    mappedHearings.add(
      _Hearing(
        '${formatShortDate(date)}$timeLabel$courtLabel',
        isPast: DateTime(
          date.year,
          date.month,
          date.day,
          23,
          59,
        ).isBefore(now),
        isCaseNextHearing: true,
        date: date,
        time: _hearingTime,
        courtName: _court,
        judgeName: _judge,
      ),
    );

    seenHearings.add(dateKey(date, time));
  }

  // 2. Fetch separately created Hearing records.
  try {
    final result = await _dashboardService.fetchHearings(
      caseId: caseId,
    );

    if (!mounted) return;

    // 3. Add API hearings, avoiding duplicates.
    for (final json in result) {
      final date = DateTime.tryParse(
        json['hearing_date']?.toString() ?? '',
      );

      final time = json['hearing_time']?.toString();

      final normalizedTime =
          time == null || time.isEmpty ? '' : time.substring(0, 5);

      if (date != null) {
        final key = dateKey(date, normalizedTime);

        if (seenHearings.contains(key)) continue;
        seenHearings.add(key);
      }

      final timeLabel =
          normalizedTime.isEmpty ? '' : ' · $normalizedTime';

      final court = json['court_name']?.toString() ?? '';

      final label = date == null
          ? 'Unknown date'
          : '${formatShortDate(date)}$timeLabel'
              '${court.isEmpty ? '' : ' · $court'}';

      final isPast = date != null &&
          DateTime(
            date.year,
            date.month,
            date.day,
            23,
            59,
          ).isBefore(now);

      final timeParts = normalizedTime.split(':');

      final parsedTime = timeParts.length >= 2
          ? TimeOfDay(
              hour: int.tryParse(timeParts[0]) ?? 0,
              minute: int.tryParse(timeParts[1]) ?? 0,
            )
          : null;

      final hearingId = int.tryParse(
        json['id']?.toString() ?? '',
      );

      mappedHearings.add(
        _Hearing(
          label,
          isPast: isPast,
          id: hearingId,
          date: date,
          time: parsedTime,
          courtName: court,
          judgeName: json['judge_name']?.toString() ?? '',
          status: json['status']?.toString() ?? 'scheduled',
          outcome: json['outcome']?.toString() ?? '',
          notes: json['notes']?.toString() ?? '',
        ),
      );
    }
  } catch (error) {
    loadError = error.toString();
  }

  if (!mounted) return;

  setState(() {
    _hearings
      ..clear()
      ..addAll(mappedHearings);
    _hearingsLoading = false;
  });

  if (loadError != null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Could not load additional hearings: $loadError'),
      ),
    );
  }
}

Future<void> _addHearing() async {
  await _showHearingForm();
}

Future<void> _editHearing(_Hearing hearing) async {
  if (hearing.isCaseNextHearing) {
    await _editCase();
    return;
  }

  await _showHearingForm(hearing: hearing);
}

Future<void> _showHearingForm({_Hearing? hearing}) async {
  final caseId = widget.caseId;
  if (caseId == null) return;

  final dateController = TextEditingController(
    text: hearing?.date == null
        ? ''
        : '${hearing!.date!.year}-'
            '${hearing.date!.month.toString().padLeft(2, '0')}-'
            '${hearing.date!.day.toString().padLeft(2, '0')}',
  );

  final courtController = TextEditingController(
    text: hearing?.courtName ?? '',
  );
  final judgeController = TextEditingController(
    text: hearing?.judgeName ?? '',
  );
  final outcomeController = TextEditingController(
    text: hearing?.outcome ?? '',
  );
  final notesController = TextEditingController(
    text: hearing?.notes ?? '',
  );

  DateTime? selectedDate = hearing?.date;
  TimeOfDay? selectedTime = hearing?.time;
  String selectedStatus = hearing?.status ?? 'scheduled';

  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(
              hearing == null ? 'Add Hearing' : 'Edit Hearing',
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: dateController,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Hearing Date *',
                      suffixIcon: Icon(Icons.calendar_today),
                    ),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: dialogContext,
                        initialDate: selectedDate ?? DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );

                      if (picked != null) {
                        setDialogState(() {
                          selectedDate = picked;
                          dateController.text =
                              '${picked.year}-'
                              '${picked.month.toString().padLeft(2, '0')}-'
                              '${picked.day.toString().padLeft(2, '0')}';
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    readOnly: true,
                    decoration: InputDecoration(
                      labelText: 'Hearing Time',
                      hintText: 'Select time',
                      suffixIcon: const Icon(Icons.access_time),
                    ),
                    controller: TextEditingController(
                      text: selectedTime?.format(context) ?? '',
                    ),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: dialogContext,
                        initialTime: selectedTime ?? TimeOfDay.now(),
                      );

                      if (picked != null) {
                        setDialogState(() {
                          selectedTime = picked;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: courtController,
                    decoration: const InputDecoration(
                      labelText: 'Court Name',
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: judgeController,
                    decoration: const InputDecoration(
                      labelText: 'Judge Name',
                    ),
                  ),
                  const SizedBox(height: 12),

                  DropdownButtonFormField<String>(
                    value: selectedStatus,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'scheduled',
                        child: Text('Scheduled'),
                      ),
                      DropdownMenuItem(
                        value: 'completed',
                        child: Text('Completed'),
                      ),
                      DropdownMenuItem(
                        value: 'postponed',
                        child: Text('Postponed'),
                      ),
                      DropdownMenuItem(
                        value: 'cancelled',
                        child: Text('Cancelled'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          selectedStatus = value;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: outcomeController,
                    decoration: const InputDecoration(
                      labelText: 'Outcome',
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: notesController,
                    decoration: const InputDecoration(
                      labelText: 'Notes',
                    ),
                    maxLines: 3,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: selectedDate == null
                    ? null
                    : () => Navigator.pop(dialogContext, true),
                child: const Text('Save'),
              ),
            ],
          );
        },
      );
    },
  );

  if (result == true && selectedDate != null) {
  final dateString =
      '${selectedDate!.year}-'
      '${selectedDate!.month.toString().padLeft(2, '0')}-'
      '${selectedDate!.day.toString().padLeft(2, '0')}';

  final timeString = selectedTime == null
      ? null
      : '${selectedTime!.hour.toString().padLeft(2, '0')}:'
          '${selectedTime!.minute.toString().padLeft(2, '0')}:00';

  try {
    if (hearing == null) {
      await _dashboardService.createHearing(
        caseId: caseId,
        hearingDate: dateString,
        hearingTime: timeString,
        courtName: courtController.text.trim(),
        judgeName: judgeController.text.trim(),
        status: selectedStatus,
        outcome: outcomeController.text.trim(),
        notes: notesController.text.trim(),
      );
    } else {
      if (hearing.id == null) return;

      await _dashboardService.updateHearing(
        hearingId: hearing.id!,
        caseId: caseId,
        hearingDate: dateString,
        hearingTime: timeString,
        courtName: courtController.text.trim(),
        judgeName: judgeController.text.trim(),
        status: selectedStatus,
        outcome: outcomeController.text.trim(),
        notes: notesController.text.trim(),
      );
    }

    await _loadHearings();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          hearing == null
              ? 'Hearing added successfully.'
              : 'Hearing updated successfully.',
        ),
      ),
    );
  } catch (error) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not save hearing: $error')),
    );
  }
}

  dateController.dispose();
  courtController.dispose();
  judgeController.dispose();
  outcomeController.dispose();
  notesController.dispose();
}

Future<void> _deleteHearing(_Hearing hearing) async {
  if (!hearing.isCaseNextHearing && hearing.id == null) return;
  if (hearing.isCaseNextHearing && widget.caseId == null) return;

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Delete Hearing'),
      content: const Text(
        'Are you sure you want to delete this hearing?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );

  if (confirmed != true || !mounted) return;

  try {
    if (hearing.isCaseNextHearing) {
      await _casesService.updateCase(
        widget.caseId!,
        {
          'next_hearing_date': null,
          'next_hearing_time': null,
        },
      );

      if (!mounted) return;

      setState(() {
        _nextHearing = null;
        _hearingTime = null;
      });
    } else {
      await _dashboardService.deleteHearing(hearing.id!);
    }

    await _loadHearings();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Hearing deleted successfully.'),
      ),
    );
  } catch (error) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not delete hearing: $error')),
    );
  }
}

    Future<void> _loadDocuments() async {
    final caseId = widget.caseId;

    // This screen can also be opened from the demo Client Details screen.
    if (caseId == null) return;

    setState(() => _documentsLoading = true);

    try {
      final result = await _documentsService.fetchDocuments(
        caseId: caseId,
      );

      if (!mounted) return;

      setState(() {
        _documents
          ..clear()
          ..addAll(
            result.map((json) => _CaseDocument.fromJson(json)),
          );
        _documentsLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _documentsLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not load documents: $error'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  double get _expenseTotal =>
      _expenses.fold<double>(0, (sum, e) => sum + e.amount);

  // ---- Tabs ----

  void _selectTab(_CaseTab tab) {
    if (tab == _tab) return;
    setState(() {
      _slideDirection = tab.index > _tab.index ? 1 : -1;
      _tab = tab;
    });
  }

  // ---- Case ----

  
Future<void> _editCase() async {
  final result = await Navigator.of(context).push<CaseEditData>(
    MaterialPageRoute(
      builder: (_) => EditCaseScreen(
        initial: CaseEditData(
          name: _title,
          caseNumber: _caseNumber,
          client: _client,
          status: _statusLabel,
          practiceArea: _practiceArea,
          court: _court,
          judge: _judge,
          opposingParty: _opposingParty,
          opposingCounsel: _opposingCounsel,
          filingDate: _filingDate,
          courtRoom: _courtRoom,
          nextHearing: _nextHearing,
          hearingTime: _hearingTime,
          description: _description,
          attachments: const [],
        ),
        clients: {
          'Rafiq Rahman',
          'Nusrat Traders Ltd',
          'Sabina Akter',
          _client,
        }.toList(),
        availableAttachments: const [],
        onUploadPdf: _uploadPdfForEditCase,
      ),
    ),
  );

  if (!mounted || result == null) return;

  try {
    // Save to Django only for cases loaded from the backend.
    if (widget.caseId != null) {
      final statusMap = {
        'Active': 'ongoing',
        'Pending': 'pending',
        'Closed': 'completed',
      };

      final backendStatus = statusMap[result.status];

      if (backendStatus == null) {
        throw Exception('Unsupported case status: ${result.status}');
      }

      // Resolve the selected client's actual backend ID.
      final data = await _casesService.fetchCasesData();

      final matchingClients = data.clients.where(
        (client) =>
            client['full_name']?.toString().trim() ==
            result.client.trim(),
      );

      if (matchingClients.isEmpty) {
        throw Exception('Could not find the selected client on the server.');
      }

      final clientId = int.tryParse(
        matchingClients.first['id'].toString(),
      );

      if (clientId == null) {
        throw Exception('Invalid client ID.');
      }

      String? formatDate(DateTime? date) {
        if (date == null) return null;

        return '${date.year.toString().padLeft(4, '0')}-'
            '${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')}';
      }

      String? formatTime(TimeOfDay? time) {
        if (time == null) return null;

        return '${time.hour.toString().padLeft(2, '0')}:'
            '${time.minute.toString().padLeft(2, '0')}:00';
      }

      final payload = <String, dynamic>{
        'client': clientId,
        'title': result.name,
        'case_number': result.caseNumber,
        'case_type': result.practiceArea,
        'court_name': result.court,
        'judge_name': result.judge,
        'opposing_party': result.opposingParty,
        'opposing_counsel': result.opposingCounsel,
        'court_room': result.courtRoom,
        'status': backendStatus,
        'filing_date': formatDate(result.filingDate),
        'next_hearing_date': formatDate(result.nextHearing),
        'next_hearing_time': formatTime(result.hearingTime),
        'description': result.description,
      };

      await _casesService.updateCase(widget.caseId!, payload);
    }

    if (!mounted) return;

    setState(() {
      _title = result.name;
      _caseNumber = result.caseNumber;
      _client = result.client;
      _statusLabel = result.status;
      _statusColor = _statusColorFor(result.status);
      _practiceArea = result.practiceArea;
      _court = result.court;
      _judge = result.judge;
      _opposingParty = result.opposingParty;
      _opposingCounsel = result.opposingCounsel;
      _filingDate = result.filingDate;
      _courtRoom = result.courtRoom;
      _nextHearing = result.nextHearing;
      _hearingTime = result.hearingTime;
      _description = result.description;
    });
    if (widget.caseId != null) {
      await _loadHearings();
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Case updated successfully.')),
    );
  } catch (error) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not update case: $error')),
    );
  }
}


  // ---- Documents ----

  Future<void> _removeDocument(int index) async {
  if (widget.caseId == null) return;

  final doc = _documents[index];

  final ok = await _confirmRemove(
    context,
    title: 'Remove document?',
    message: '“${doc.name}” will be removed from this case.',
  );

  if (!mounted || !ok) return;

  try {
    await _documentsService.deleteDocument(doc.id);

    if (!mounted) return;

    setState(() {
      _documents.removeWhere((item) => item.id == doc.id);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Document deleted successfully.')),
    );
  } catch (error) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not delete document: $error')),
    );
  }
}


Future<void> _uploadDocument() async {
  debugPrint('UPLOAD BUTTON PRESSED');
  debugPrint('CASE ID: ${widget.caseId}');

  if (widget.caseId == null) {
    debugPrint('UPLOAD STOPPED: Case ID is null');
    return;
  }

  try {
    debugPrint('OPENING FILE PICKER');

    final files = await FilePicker.pickFiles(
      type: FileType.any,
    );

    debugPrint('FILE PICKER RESULT: $files');

    if (files.isEmpty) return;

    final file = files.single;

    if (file.path == null || file.path!.isEmpty) {
      throw Exception('Unable to access the selected file.');
    }

    setState(() => _documentsLoading = true);

    debugPrint('UPLOADING FILE: ${file.name}');

    final uploaded = await _documentsService.uploadDocument(
      caseId: widget.caseId!,
      file: file,
      title: file.name.replaceFirst(RegExp(r'\.[^.]+$'), ''),
      documentType: 'other',
    );

    if (!mounted) return;

    setState(() {
      _documents.insert(0, _CaseDocument.fromJson(uploaded));
      _documentsLoading = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Document uploaded successfully.')),
    );
  } catch (error, stackTrace) {
    debugPrint('DOCUMENT UPLOAD ERROR: $error');
    debugPrint('$stackTrace');

    if (!mounted) return;

    setState(() => _documentsLoading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not upload document: $error')),
    );
  }
}

Future<String?> _uploadPdfForEditCase() async {
  if (widget.caseId == null) return null;

  try {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (files.isEmpty) return null;

    final file = files.single;

    if (file.path == null || file.path!.isEmpty) {
      throw Exception('Unable to access the selected PDF.');
    }

    setState(() => _documentsLoading = true);

    final uploaded = await _documentsService.uploadDocument(
      caseId: widget.caseId!,
      file: file,
      title: file.name.replaceFirst(RegExp(r'\.[^.]+$'), ''),
      documentType: 'other',
    );

    if (!mounted) return null;

    setState(() {
      _documents.insert(0, _CaseDocument.fromJson(uploaded));
      _documentsLoading = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('PDF uploaded successfully.')),
    );

    return file.name;
  } catch (error) {
    if (!mounted) return null;

    setState(() => _documentsLoading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not upload PDF: $error')),
    );

    return null;
  }
}

Future<void> _openDocument(_CaseDocument document) async {
  try {
    await _documentsService.downloadAndOpenDocument(document.data);
  } catch (error) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not open document: $error')),
    );
  }
}

  // ---- Expenses ----

  Future<void> _addExpense() async {
  final caseId = widget.caseId;

  if (caseId == null) return;

  final result = await Navigator.of(context).push<CaseExpense>(
    MaterialPageRoute(
      builder: (_) => const AddCaseExpenseScreen(),
    ),
  );

  if (!mounted || result == null) return;

  try {
    final response = await _caseRecordsService.createExpense(
      caseId,
      {
        'title': result.title,
        'amount': result.amount.toStringAsFixed(2),
        'date': _dateForApi(result.date),
        'category': result.category,
        'type': result.type,
      },
    );

    if (!mounted) return;

    setState(() {
      _expenses.insert(0, _expenseFromJson(response));
    });
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Unable to save expense: $e')),
    );
  }
}

  Future<void> _expenseActions(int index) async {
  final expense = _expenses[index];
  final caseId = widget.caseId;

  final action = await _showItemActions(
    context,
    title: expense.title,
    editLabel: 'Edit expense',
    removeLabel: 'Remove expense',
  );

  if (!mounted || action == null) return;

  if (action == _ItemAction.edit) {
    final result = await Navigator.of(context).push<CaseExpense>(
      MaterialPageRoute(
        builder: (_) => AddCaseExpenseScreen(initial: expense),
      ),
    );

    if (!mounted || result == null) return;
    if (caseId == null || expense.id == null) return;

    try {
      final response = await _caseRecordsService.updateExpense(
        expense.id!,
        caseId,
        {
          'title': result.title,
          'amount': result.amount.toStringAsFixed(2),
          'date': _dateForApi(result.date),
          'category': result.category,
          'type': result.type,
        },
      );

      if (!mounted) return;

      setState(() {
        _expenses[index] = _expenseFromJson(response);
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to update expense: $e')),
      );
    }
  } else {
    final ok = await _confirmRemove(
      context,
      title: 'Remove expense?',
      message:
          '“${expense.title}” (${formatTaka(expense.amount)}) will be removed from this case.',
    );

    if (!mounted || !ok) return;
    if (expense.id == null) return;

    try {
      await _caseRecordsService.deleteExpense(expense.id!);

      if (!mounted) return;

      setState(() {
        _expenses.removeAt(index);
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to delete expense: $e')),
      );
    }
  }
}
  // ---- Notes ----

  Future<void> _addNote() async {
  final content = _noteController.text.trim();
  final caseId = widget.caseId;

  if (content.isEmpty || caseId == null) return;

  try {
    final response = await _caseRecordsService.createNote(
      caseId,
      content,
    );

    if (!mounted) return;

    setState(() {
      _notes.insert(0, _noteFromJson(response));
      _noteController.clear();
    });
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Unable to save note: $e')),
    );
  }
}

  Future<void> _noteActions(int index) async {
  final note = _notes[index];

  final action = await _showItemActions(
    context,
    title: 'Note',
    editLabel: 'Edit note',
    removeLabel: 'Remove note',
  );

  if (!mounted || action == null) return;

  if (action == _ItemAction.edit) {
    final updated = await _showEditNoteSheet(
      context,
      note.content,
    );

    if (!mounted || updated == null) return;

    try {
      await _caseRecordsService.updateNote(
        note.id,
        widget.caseId!,
        updated,
      );

      if (!mounted) return;

      setState(() {
        _notes[index] = _CaseNote(
          id: note.id,
          content: updated,
        );
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to update note: $e')),
      );
    }
  } else {
    final ok = await _confirmRemove(
      context,
      title: 'Remove note?',
      message: 'This note will be removed from the case.',
    );

    if (!mounted || !ok) return;

    try {
      await _caseRecordsService.deleteNote(note.id);

      if (!mounted) return;

      setState(() {
        _notes.removeAt(index);
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to delete note: $e')),
      );
    }
  }
}

  // ---- PDF ----

  void _openPdfPreview() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CasePdfPreviewScreen(
          title: _title,
          caseNumber: _caseNumber,
          statusLabel: _statusLabel,
          client: _client,
          clientContact: _clientContact,
          court: _court,
          judge: _judge,
          opposingParty: _opposingParty,
          hearings: [for (final h in _hearings) h.label],
          notes: [for (final note in _notes) note.content],
          documents: [for (final d in _documents) d.name],
          expenses: List<CaseExpense>.of(_expenses),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _DetailsHeader(
              onBack: () => Navigator.of(context).maybePop(),
              onEdit: _editCase,
              onPdf: _openPdfPreview,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CaseSummary(
                    title: _title,
                    caseNumber: _caseNumber,
                    client: _client,
                    statusLabel: _statusLabel,
                    statusColor: _statusColor,
                    onClientTap: () {
                      // TODO: open the client details screen.
                    },
                  ),
                  _TabsBar(selected: _tab, onSelected: _selectTab),
                  Expanded(
                    child: ClipRect(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        layoutBuilder: (current, previous) => Stack(
                          fit: StackFit.expand,
                          children: [...previous, if (current != null) current],
                        ),
                        transitionBuilder: (child, animation) {
                          final isIncoming = child.key == ValueKey(_tab);
                          final dir = _slideDirection.toDouble();
                          // Incoming slides in from the side we are moving
                          // towards; outgoing slides out the opposite way.
                          final begin = Offset(isIncoming ? dir : -dir, 0);
                          return SlideTransition(
                            position: Tween<Offset>(
                              begin: begin,
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          );
                        },
                        child: SingleChildScrollView(
                          key: ValueKey(_tab),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                          child: _buildTab(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTab() {
    switch (_tab) {
      case _CaseTab.overview:
        return _OverviewTab(
          fields: [
            _OverviewField('Court', _orDash(_court)),
            _OverviewField('Judge', _orDash(_judge)),
            _OverviewField('Opposing party', _orDash(_opposingParty)),
            _OverviewField('Opposing counsel', _orDash(_opposingCounsel)),
            _OverviewField(
              'Filing date',
              _filingDate == null ? '—' : formatShortDate(_filingDate!),
            ),
            _OverviewField(
              'Next hearing',
              _nextHearing == null ? '—' : formatShortDate(_nextHearing!),
            ),
            _OverviewField('Practice area', _orDash(_practiceArea)),
            _OverviewField('Description', _orDash(_description)),
            const _OverviewField(
              'Task · In Progress',
              'Draft written statement',
              accent: true,
            ),
          ],
        );
      case _CaseTab.hearings:
        return _HearingsTab(
          hearings: _hearings,
          loading: _hearingsLoading,
          onAdd: _addHearing,
          onEdit: _editHearing,
          onDelete: _deleteHearing,
        );
      case _CaseTab.documents:
        return _DocumentsTab(
          documents: _documents,
          loading: _documentsLoading,
          onUpload: _uploadDocument,
          onOpen: _openDocument,
          onRemove: _removeDocument,
        );
      case _CaseTab.expenses:
        return _ExpensesTab(
          expenses: _expenses,
          total: _expenseTotal,
          onAdd: _addExpense,
          onMore: _expenseActions,
        );
      case _CaseTab.notes:
        return _NotesTab(
          notes: [for (final note in _notes) note.content],
          controller: _noteController,
          onAdd: _addNote,
          onMore: _noteActions,
        );
    }
  }
}

// --------------------------------------------------
// HEADER + SUMMARY + TABS
// --------------------------------------------------

class _DetailsHeader extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onEdit;
  final VoidCallback onPdf;

  const _DetailsHeader({
    required this.onBack,
    required this.onEdit,
    required this.onPdf,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(bottom: BorderSide(width: 1, color: AppColors.border)),
      ),
      child: Row(
        children: [
          _HeaderIconButton(
            icon: Icons.chevron_left_rounded,
            size: 24,
            width: 26,
            alignment: Alignment.centerLeft,
            onTap: onBack,
          ),
          Expanded(
            child: Text(
              'Case',
              style: _text(
                17,
                AppColors.textNavy,
                weight: FontWeight.w600,
                height: 1.5,
                letterSpacing: -0.43,
              ),
            ),
          ),
          _HeaderIconButton(icon: Icons.edit_outlined, onTap: onEdit),
          _HeaderIconButton(icon: Icons.description_outlined, onTap: onPdf),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final double width;
  final Alignment alignment;

  const _HeaderIconButton({
    required this.icon,
    required this.onTap,
    this.size = 20,
    this.width = 44,
    this.alignment = Alignment.centerRight,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: width,
        height: 44,
        child: Align(
          alignment: alignment,
          child: Icon(icon, size: size, color: AppColors.textNavy),
        ),
      ),
    );
  }
}

class _CaseSummary extends StatelessWidget {
  final String title;
  final String caseNumber;
  final String client;
  final String statusLabel;
  final Color statusColor;
  final VoidCallback onClientTap;

  const _CaseSummary({
    required this.title,
    required this.caseNumber,
    required this.client,
    required this.statusLabel,
    required this.statusColor,
    required this.onClientTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _text(
              20,
              AppColors.textNavy,
              weight: FontWeight.w600,
              height: 1.4,
              letterSpacing: -0.45,
            ),
          ),
          Text(
            caseNumber,
            style: _text(
              14,
              AppColors.textMuted,
              height: 1.43,
              letterSpacing: -0.15,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  statusLabel,
                  style: _text(
                    14,
                    AppColors.textDark,
                    height: 1.43,
                    letterSpacing: -0.15,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '·',
                  style: _text(
                    14,
                    AppColors.textMuted,
                    height: 1.43,
                    letterSpacing: -0.15,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onClientTap,
                    child: Text(
                      client,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _text(
                        14,
                        AppColors.textNavy,
                        height: 1.43,
                        letterSpacing: -0.15,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TabsBar extends StatelessWidget {
  final _CaseTab selected;
  final ValueChanged<_CaseTab> onSelected;

  const _TabsBar({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(width: 1, color: AppColors.border)),
      ),
      child: Row(
        children: [
          for (final tab in _CaseTab.values)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(tab),
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        width: 2,
                        color: tab == selected
                            ? AppColors.textNavy
                            : Colors.transparent,
                      ),
                    ),
                  ),
                  child: Text(
                    tab.label,
                    maxLines: 1,
                    style: _text(
                      12,
                      tab == selected
                          ? AppColors.textNavy
                          : AppColors.textMuted,
                      weight: FontWeight.w500,
                      height: 1.33,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// SHARED CARD + LIST
// --------------------------------------------------

class _InfoCard extends StatelessWidget {
  final Widget child;
  const _InfoCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(width: 1, color: AppColors.border),
      ),
      child: child,
    );
  }
}

/// Small tappable icon used at the end of a card (more / remove).
class _CardIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CardIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: Icon(icon, size: 20, color: AppColors.textMuted),
      ),
    );
  }
}

/// Stacks widgets with an 8px gap.
class _Stack extends StatelessWidget {
  final List<Widget> children;
  const _Stack({required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          children[i],
        ],
      ],
    );
  }
}

// --------------------------------------------------
// TAB: OVERVIEW
// --------------------------------------------------

class _OverviewField {
  final String label;
  final String value;
  final bool accent;
  const _OverviewField(this.label, this.value, {this.accent = false});
}

class _OverviewTab extends StatelessWidget {
  final List<_OverviewField> fields;
  const _OverviewTab({required this.fields});

  @override
  Widget build(BuildContext context) {
    return _Stack(
      children: [
        for (final f in fields)
          _InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  f.label,
                  style: _text(
                    12,
                    f.accent ? const Color(0xFFB77924) : AppColors.textMuted,
                    height: 1.33,
                  ),
                ),
                Text(
                  f.value,
                  style: _text(
                    14,
                    AppColors.textDark,
                    height: 1.43,
                    letterSpacing: -0.15,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// --------------------------------------------------
// TAB: HEARINGS
// --------------------------------------------------


class _HearingsTab extends StatelessWidget {
  final List<_Hearing> hearings;
  final bool loading;
  final VoidCallback onAdd;
  final ValueChanged<_Hearing> onEdit;
  final ValueChanged<_Hearing> onDelete;

  const _HearingsTab({
    required this.hearings,
    required this.loading,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return _Stack(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Hearing'),
            ),
          ],
        ),

        if (loading)
          const Center(
            child: CircularProgressIndicator(),
          )
        else if (hearings.isEmpty)
          Center(
            child: Text(
              'No hearings found for this case.',
              style: _text(14, AppColors.textMuted),
            ),
          )
        else
          for (final h in hearings)
            _InfoCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          h.label,
                          style: _text(
                            14,
                            AppColors.textDark,
                            height: 1.43,
                            letterSpacing: -0.15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          h.isPast ? 'Past' : 'Upcoming',
                          style: _text(
                            12,
                            AppColors.textMuted,
                            height: 1.33,
                          ),
                        ),
                      ],
                    ),
                  ),
                    IconButton(
                      tooltip: 'Edit hearing',
                      onPressed: () => onEdit(h),
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 19,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete hearing',
                      onPressed: () => onDelete(h),
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 19,
                      ),
                    ),
                ],
              ),
            ),
      ],
    );
  }
}


// --------------------------------------------------
// TAB: DOCUMENTS
// --------------------------------------------------

class _DocumentsTab extends StatelessWidget {
  final List<_CaseDocument> documents;
  final bool loading;
  final VoidCallback onUpload;
  final ValueChanged<_CaseDocument> onOpen;
  final ValueChanged<int> onRemove;

  const _DocumentsTab({
    required this.documents,
    required this.loading,
    required this.onUpload,
    required this.onOpen,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    debugPrint(
      'DOCUMENTS: loading=$loading, '
      'documents=${documents.length}',
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: AppButton(
            text: 'Upload Document',
           onPressed: () {
            print('UPLOAD BUTTON TAPPED');
            onUpload();
          },
            height: 44,
            borderRadius: 8,
            padding: const EdgeInsets.symmetric(horizontal: 16),
          ),
        ),
        const SizedBox(height: 8),
        if (loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          )
        else if (documents.isEmpty)
          _InfoCard(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'No documents uploaded yet.',
                  style: _text(
                    14,
                    AppColors.textMuted,
                    height: 1.43,
                  ),
                ),
              ),
            ),
          )
        else
          _Stack(
            children: [
              for (var i = 0; i < documents.length; i++)
                _InfoCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onOpen(documents[i]),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                documents[i].name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _text(
                                  14,
                                  AppColors.textDark,
                                  height: 1.43,
                                  letterSpacing: -0.15,
                                ),
                              ),
                              Text(
                                documents[i].dateLabel,
                                style: _text(
                                  12,
                                  AppColors.textMuted,
                                  height: 1.33,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _CardIconButton(
                        icon: Icons.close_rounded,
                        onTap: () => onRemove(i),
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

// --------------------------------------------------
// TAB: EXPENSES
// --------------------------------------------------

class _ExpensesTab extends StatelessWidget {
  final List<CaseExpense> expenses;
  final double total;
  final VoidCallback onAdd;
  final ValueChanged<int> onMore;

  const _ExpensesTab({
    required this.expenses,
    required this.total,
    required this.onAdd,
    required this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${formatTaka(total)} total',
                style: _text(
                  14,
                  AppColors.textDark,
                  weight: FontWeight.w600,
                  height: 1.43,
                  letterSpacing: -0.15,
                ),
              ),
            ),
            AppButton(
              text: 'Add Expenses',
              onPressed: onAdd,
              height: 44,
              borderRadius: 8,
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _Stack(
          children: [
            for (var i = 0; i < expenses.length; i++)
              _InfoCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            expenses[i].title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _text(
                              14,
                              AppColors.textDark,
                              height: 1.43,
                              letterSpacing: -0.15,
                            ),
                          ),
                          Text(
                            '${formatShortDate(expenses[i].date)} · ${expenses[i].category}',
                            style: _text(12, AppColors.textMuted, height: 1.33),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatTaka(expenses[i].amount),
                      style: _text(
                        14,
                        AppColors.textDark,
                        weight: FontWeight.w700,
                        height: 1.43,
                        letterSpacing: -0.15,
                      ),
                    ),
                    _CardIconButton(
                      icon: Icons.more_horiz_rounded,
                      onTap: () => onMore(i),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// --------------------------------------------------
// TAB: NOTES
// --------------------------------------------------

class _NotesTab extends StatelessWidget {
  final List<String> notes;
  final TextEditingController controller;
  final VoidCallback onAdd;
  final ValueChanged<int> onMore;

  const _NotesTab({
    required this.notes,
    required this.controller,
    required this.onAdd,
    required this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(width: 1, color: AppColors.border),
                ),
                child: TextField(
                  controller: controller,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => onAdd(),
                  cursorColor: AppColors.textNavy,
                  style: _text(15, AppColors.textDark, letterSpacing: -0.23),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText: 'Add a note',
                    hintStyle: _text(
                      15,
                      AppColors.textHint,
                      letterSpacing: -0.23,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            AppButton(
              text: 'Add',
              onPressed: onAdd,
              height: 44,
              borderRadius: 8,
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _Stack(
          children: [
            for (var i = 0; i < notes.length; i++)
              _InfoCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        notes[i],
                        style: _text(
                          14,
                          AppColors.textDark,
                          height: 1.43,
                          letterSpacing: -0.15,
                        ),
                      ),
                    ),
                    _CardIconButton(
                      icon: Icons.more_horiz_rounded,
                      onTap: () => onMore(i),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// --------------------------------------------------
// SCREEN  (PDF preview)
// --------------------------------------------------

class CasePdfPreviewScreen extends StatelessWidget {
  final String title;
  final String caseNumber;
  final String statusLabel;
  final String client;
  final String clientContact;
  final String court;
  final String judge;
  final String opposingParty;
  final List<String> hearings;
  final List<String> notes;
  final List<String> documents;
  final List<CaseExpense> expenses;

  const CasePdfPreviewScreen({
    super.key,
    required this.title,
    required this.caseNumber,
    required this.statusLabel,
    required this.client,
    required this.clientContact,
    required this.court,
    required this.judge,
    required this.opposingParty,
    required this.hearings,
    required this.notes,
    required this.documents,
    required this.expenses,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: const BoxDecoration(
                color: AppColors.background,
                border: Border(
                  bottom: BorderSide(width: 1, color: AppColors.border),
                ),
              ),
              child: Row(
                children: [
                  _HeaderIconButton(
                    icon: Icons.chevron_left_rounded,
                    size: 24,
                    width: 26,
                    alignment: Alignment.centerLeft,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Text(
                      'Case PDF preview',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _text(
                        17,
                        AppColors.textNavy,
                        weight: FontWeight.w600,
                        height: 1.5,
                        letterSpacing: -0.43,
                      ),
                    ),
                  ),
                  AppButton(
                    text: 'Print / Save PDF',
                    onPressed: () {
                      // TODO: generate the PDF (e.g. with the `pdf` + `printing`
                      // packages) and open the print / share sheet.
                    },
                    height: 36,
                    borderRadius: 8,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(width: 1, color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: _text(
                          18,
                          AppColors.textDark,
                          weight: FontWeight.w600,
                          height: 1.56,
                          letterSpacing: -0.44,
                        ),
                      ),
                      Text(
                        '$caseNumber · $statusLabel',
                        style: _text(12, AppColors.textMuted, height: 1.63),
                      ),
                      _PdfSection(title: 'Client', lines: [client, clientContact]),
                      _PdfSection(
                        title: 'Court',
                        lines: [
                          court,
                          'Judge: $judge · Opposing: $opposingParty',
                        ],
                      ),
                      _PdfSection(title: 'Hearings', lines: hearings),
                      const _PdfSection(title: 'Deadlines', lines: []),
                      _PdfSection(
                        title: 'Notes',
                        lines: [for (final n in notes) '• $n'],
                      ),
                      _PdfSection(title: 'Documents', lines: documents),
                      _PdfSection(
                        title: 'Expenses',
                        lines: [
                          for (final e in expenses)
                            '${formatShortDate(e.date)} · ${e.title} · ${formatTaka(e.amount)}',
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PdfSection extends StatelessWidget {
  final String title;
  final List<String> lines;

  const _PdfSection({required this.title, required this.lines});

  @override
  Widget build(BuildContext context) {
    final body = lines.isEmpty ? const ['—'] : lines;

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 4),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(width: 1, color: Color(0x4D202B38)),
              ),
            ),
            child: Text(
              title.toUpperCase(),
              style: _text(
                11,
                AppColors.textDark,
                weight: FontWeight.w600,
                height: 1.63,
                letterSpacing: 0.34,
              ),
            ),
          ),
          for (final line in body)
            Text(line, style: _text(12, AppColors.textDark, height: 1.63)),
        ],
      ),
    );
  }
}