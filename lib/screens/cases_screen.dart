
import 'package:material_ui/material_ui.dart';

import '../services/cases_service.dart';
import '../theme/app_colors.dart';
import '../widgets/app_button.dart';
import '../widgets/app_bottom_nav.dart';
import 'details/case_details_screen.dart';
import 'forms/add_case_screen.dart';

// --------------------------------------------------
// DATA
// --------------------------------------------------

enum _CaseStatus {
  active('Active', AppColors.statusActive),
  pending('Pending', AppColors.statusPending),
  onHold('On Hold', AppColors.statusInactive),
  closed('Closed', AppColors.statusInactive);

  const _CaseStatus(this.label, this.color);

  final String label;
  final Color color;
}

class _CaseItem {
  final int id;
  final Map<String, dynamic> caseData;
  final String title;
  final String caseNumber;
  final String client;
  final _CaseStatus status;
  final String nextHearing;

  const _CaseItem({
    required this.id,
    required this.caseData,
    required this.title,
    required this.caseNumber,
    required this.client,
    required this.status,
    required this.nextHearing,
  });
}

// --------------------------------------------------
// SCREEN
// --------------------------------------------------

class CasesScreen extends StatefulWidget {
  const CasesScreen({super.key});

  @override
  State<CasesScreen> createState() => _CasesScreenState();
}

class _CasesScreenState extends State<CasesScreen> {
  final CasesService _casesService = CasesService();
  final TextEditingController _searchController = TextEditingController();

  CasesData? _casesData;
  bool _isLoading = true;
  String? _loadError;

  // null means the "All" chip is selected.
  _CaseStatus? _selectedStatus;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadCasesData();
  }

  Future<void> _loadCasesData() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final data = await _casesService.fetchCasesData();

      if (!mounted) return;

      setState(() {
        _casesData = data;
        _isLoading = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _loadError = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  // Convert backend case records into the existing UI model.
  List<_CaseItem> get _allCases {
    final data = _casesData;

    if (data == null) return [];

    return data.cases.map((caseData) {
      final clientId = caseData['client'];

      final client = data.clients.firstWhere(
        (item) => item['id'].toString() == clientId.toString(),
        orElse: () => <String, dynamic>{},
      );

      final status = switch (caseData['status']) {
        'ongoing' => _CaseStatus.active,
        'pending' => _CaseStatus.pending,
        'completed' || 'dismissed' => _CaseStatus.closed,
        _ => _CaseStatus.pending,
      };

      final hearingDate = caseData['next_hearing_date'];

      return _CaseItem(
        id: int.parse(caseData['id'].toString()),
        caseData: Map<String, dynamic>.from(caseData),
        title: caseData['title']?.toString() ?? '',
        caseNumber: caseData['case_number']?.toString() ?? '',
        client: client['full_name']?.toString() ?? 'Unknown client',
        status: status,
        nextHearing:
            hearingDate == null || hearingDate.toString().isEmpty
                ? 'Not scheduled'
                : hearingDate.toString(),
      );
    }).toList();
  }

  List<_CaseItem> get _filteredCases {
    final query = _query.trim().toLowerCase();

    return _allCases.where((item) {
      final matchesStatus =
          _selectedStatus == null || item.status == _selectedStatus;

      final matchesQuery = query.isEmpty ||
          item.title.toLowerCase().contains(query) ||
          item.caseNumber.toLowerCase().contains(query) ||
          item.client.toLowerCase().contains(query);

      return matchesStatus && matchesQuery;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  
Future<void> _openAddCase() async {
  final data = _casesData;

  if (data == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Client data is not available yet. Please try again.'),
      ),
    );
    return;
  }

  if (data.clients.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please add a client before creating a case.'),
      ),
    );
    return;
  }

  final result = await Navigator.of(context).push<CaseFormData>(
    MaterialPageRoute(
      builder: (_) => AddCaseScreen(
        clients: data.clients,
      ),
    ),
  );

  if (!mounted || result == null) return;

  // Convert the form status to a backend-supported status.
  final backendStatus = switch (result.status.trim().toLowerCase()) {
    'active' => 'ongoing',
    'pending' => 'pending',
    'closed' => 'completed',
    _ => null,
  };

  if (backendStatus == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'The selected case status is not supported by the backend yet.',
        ),
      ),
    );
    return;
  }

  // Django expects dates in yyyy-MM-dd format.
  final filingDate =
      result.filingDate?.toIso8601String().split('T').first;

  final nextHearingDate =
      result.nextHearingDate?.toIso8601String().split('T').first;

  final payload = <String, dynamic>{
    'client': result.clientId,
    'case_number': result.caseNumber,
    'title': result.caseName,
    'case_type': result.practiceArea,
    'court_name': result.court,
    'judge_name': result.judge,
    'opposing_party': result.opposingParty,
    'opposing_counsel': result.opposingCounsel,
    'court_room': result.courtRoom,
    'status': backendStatus,
    'filing_date': filingDate,
    'next_hearing_date': nextHearingDate,
    'next_hearing_time': result.nextHearingTime == null
        ? null
        : '${result.nextHearingTime!.hour.toString().padLeft(2, '0')}:'
            '${result.nextHearingTime!.minute.toString().padLeft(2, '0')}:00',
    'description': result.description,
  };

  try {
    await _casesService.createCase(payload);

    if (!mounted) return;

    await _loadCasesData();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Case created successfully.'),
      ),
    );
  } catch (error) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error.toString().replaceFirst('Exception: ', ''),
        ),
      ),
    );
  }
}


  @override
  Widget build(BuildContext context) {
    final cases = _filteredCases;

    return Container(
      width: double.infinity,
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Fixed top area: title, search, filters
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CasesHeader(
                    onAddCase: _openAddCase,
                  ),
                  _SearchField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                  ),
                  _StatusFilters(
                    selected: _selectedStatus,
                    onSelected: (status) =>
                        setState(() => _selectedStatus = status),
                  ),
                ],
              ),
            ),

            // Scrollable list / loading / error
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.textNavy,
                      ),
                    )
                  : _loadError != null
                      ? _LoadErrorState(
                          message: _loadError!,
                          onRetry: _loadCasesData,
                        )
                      : cases.isEmpty
                          ? const _EmptyState()
                          : ListView.separated(
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              padding: EdgeInsets.fromLTRB(
                                20,
                                4,
                                20,
                                AppBottomNav.contentBottomSpace(context),
                              ),
                              itemCount: cases.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                return _CaseCard(
                                  item: cases[index],
                                  onReturn: _loadCasesData,
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------
// HEADER
// --------------------------------------------------

class _CasesHeader extends StatelessWidget {
  final VoidCallback onAddCase;

  const _CasesHeader({required this.onAddCase});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Cases',
              style: TextStyle(
                color: AppColors.textNavy,
                fontSize: 17,
                fontFamily: 'SF Pro',
                fontWeight: FontWeight.w600,
                height: 1.50,
                letterSpacing: -0.43,
              ),
            ),
          ),
          AppButton(
            text: 'Add Case',
            onPressed: onAddCase,
            height: 36,
            borderRadius: 8,
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// SEARCH
// --------------------------------------------------

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _SearchField({
    required this.controller,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(width: 1, color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.search_rounded,
              size: 20,
              color: AppColors.textMuted,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                cursorColor: AppColors.textNavy,
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontSize: 15,
                  fontFamily: 'SF Pro',
                  fontWeight: FontWeight.w400,
                  letterSpacing: -0.23,
                ),
                decoration: const InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: 'Search name, number, or client',
                  hintStyle: TextStyle(
                    color: AppColors.textHint,
                    fontSize: 15,
                    fontFamily: 'SF Pro',
                    fontWeight: FontWeight.w400,
                    letterSpacing: -0.23,
                  ),
                ),
              ),
            ),
            if (controller.text.isNotEmpty)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  controller.clear();
                  onChanged('');
                },
                child: const Padding(
                  padding: EdgeInsets.only(left: 8),
                  child: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------
// STATUS FILTER CHIPS
// --------------------------------------------------

class _StatusFilters extends StatelessWidget {
  final _CaseStatus? selected;
  final ValueChanged<_CaseStatus?> onSelected;

  const _StatusFilters({
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            _FilterChip(
              label: 'All',
              isSelected: selected == null,
              onTap: () => onSelected(null),
            ),
            for (final status in _CaseStatus.values) ...[
              const SizedBox(width: 8),
              _FilterChip(
                label: status.label,
                isSelected: selected == status,
                onTap: () => onSelected(status),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.textNavy : AppColors.surface,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            width: 1,
            color: isSelected ? AppColors.textNavy : AppColors.border,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isSelected ? AppColors.white : AppColors.textMuted,
            fontSize: 12,
            fontFamily: 'SF Pro',
            fontWeight: FontWeight.w500,
            height: 1.33,
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------
// CASE CARD
// --------------------------------------------------

class _CaseCard extends StatelessWidget {
  final _CaseItem item;
  final Future<void> Function() onReturn;

  const _CaseCard({
    required this.item,
    required this.onReturn,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CaseDetailsScreen(
              caseId: item.id,
              caseData: item.caseData,
              title: item.title,
              caseNumber: item.caseNumber,
              client: item.client,
              statusLabel: item.status.label,
              statusColor: item.status.color,
            ),
          ),
        );

        if (context.mounted) {
          await onReturn();
        }
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(width: 1, color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title + status
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textDark,
                      fontSize: 16,
                      fontFamily: 'SF Pro',
                      fontWeight: FontWeight.w600,
                      height: 1.50,
                      letterSpacing: -0.31,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _StatusLabel(status: item.status),
              ],
            ),

            // Case number + client
            Text(
              '${item.caseNumber} · ${item.client}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
                fontFamily: 'SF Pro',
                fontWeight: FontWeight.w400,
                height: 1.33,
              ),
            ),

            // Next hearing
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Next hearing: ${item.nextHearing}',
                style: const TextStyle(
                  color: AppColors.textNavy,
                  fontSize: 12,
                  fontFamily: 'SF Pro',
                  fontWeight: FontWeight.w400,
                  height: 1.33,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  final _CaseStatus status;

  const _StatusLabel({required this.status});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: status.color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          status.label,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 12,
            fontFamily: 'SF Pro',
            fontWeight: FontWeight.w400,
            height: 1.33,
          ),
        ),
      ],
    );
  }
}

// --------------------------------------------------
// LOADING ERROR STATE
// --------------------------------------------------

class _LoadErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _LoadErrorState({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 32,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 8),
            const Text(
              'Unable to load cases',
              style: TextStyle(
                color: AppColors.textDark,
                fontSize: 16,
                fontFamily: 'SF Pro',
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
                fontFamily: 'SF Pro',
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------
// EMPTY STATE
// --------------------------------------------------

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        AppBottomNav.contentBottomSpace(context),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 32,
              color: AppColors.textMuted,
            ),
            SizedBox(height: 8),
            Text(
              'No cases found',
              style: TextStyle(
                color: AppColors.textDark,
                fontSize: 16,
                fontFamily: 'SF Pro',
                fontWeight: FontWeight.w600,
                height: 1.50,
                letterSpacing: -0.31,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Try a different search or filter.',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
                fontFamily: 'SF Pro',
                fontWeight: FontWeight.w400,
                height: 1.33,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
