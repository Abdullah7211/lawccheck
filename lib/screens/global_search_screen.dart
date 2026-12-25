
import 'package:material_ui/material_ui.dart';

import '../services/cases_service.dart';
import '../services/tasks_service.dart';
import '../services/documents_service.dart';
import 'details/case_details_screen.dart';
import 'details/client_details_screen.dart';
import 'edit/edit_task_screen.dart';
import 'forms/add_task_screen.dart';

class GlobalSearchScreen extends StatefulWidget {
  const GlobalSearchScreen({super.key});

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  final CasesService _casesService = CasesService();
  final TasksService _tasksService = TasksService();
  final DocumentsService _documentsService = DocumentsService();

  final TextEditingController _searchController = TextEditingController();

  final List<_SearchResult> _allResults = [];

  String _query = '';
  String _selectedCategory = 'All';
  bool _isLoading = true;
  String? _error;

  final List<String> _categories = [
    'All',
    'Cases',
    'Clients',
    'Tasks',
    'Documents',
  ];

  @override
  void initState() {
    super.initState();
    _loadSearchData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSearchData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    _allResults.clear();

    try {
      final casesData = await _casesService.fetchCasesData();

      for (final record in casesData.cases) {
        _allResults.add(
          _SearchResult(
            category: 'Cases',
            title: (record['title'] ?? 'Untitled Case').toString(),
            subtitle: 'Case No: ${record['case_number'] ?? 'N/A'}',
            data: record,
          ),
        );
      }

      for (final record in casesData.clients) {
        _allResults.add(
          _SearchResult(
            category: 'Clients',
            title: (record['full_name'] ?? 'Unnamed Client').toString(),
            subtitle: 'Phone: ${record['phone_number'] ?? 'N/A'}',
            data: record,
          ),
        );
      }

      final tasks = await _tasksService.fetchTasks();

      for (final record in tasks) {
        _allResults.add(
          _SearchResult(
            category: 'Tasks',
            title: (record['title'] ?? 'Untitled Task').toString(),
            subtitle: 'Status: ${record['status'] ?? 'Pending'}',
            data: record,
          ),
        );
      }

      final documents = await _documentsService.fetchDocuments();

      for (final record in documents) {
        _allResults.add(
          _SearchResult(
            category: 'Documents',
            title: (record['title'] ?? 'Untitled Document').toString(),
            subtitle: 'Document',
            data: record,
          ),
        );
      }
    } catch (e) {
      _error = 'Unable to load search data. Please try again.';
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  List<_SearchResult> get _filteredResults {
    final query = _query.trim().toLowerCase();

    return _allResults.where((result) {
      final matchesCategory = _selectedCategory == 'All' ||
          result.category == _selectedCategory;

      if (!matchesCategory) return false;
      if (query.isEmpty) return true;

      final searchableText = [
        result.title,
        result.subtitle,
        result.data.toString(),
      ].join(' ').toLowerCase();

      return searchableText.contains(query);
    }).toList();
  }

  IconData _categoryIcon(String category) {
    switch (category) {
        case 'Cases':
            return Icons.folder_outlined;
        case 'Clients':
            return Icons.people_outline;
        case 'Tasks':
            return Icons.task_alt;
        case 'Documents':
            return Icons.picture_as_pdf_outlined;
        default:
            return Icons.search;
        }
  }

  Future<void> _openResult(_SearchResult result) async {
  switch (result.category) {
    case 'Cases': {
        final record = result.data;

        await Navigator.of(context).push(
        MaterialPageRoute(
            builder: (_) => CaseDetailsScreen(
            caseId: record['id'] as int,
            caseData: record,
            title: (record['title'] ?? '').toString(),
            caseNumber: (record['case_number'] ?? '').toString(),
            client: (record['client_name'] ?? '').toString(),
            statusLabel: (record['status'] ?? '').toString(),
            statusColor: Colors.blue,
            ),
        ),
        );
        break;
    }

    case 'Tasks':
        await _openTask(result.data);
        break;

    case 'Clients': {
        final record = result.data;
        final id = record['id'];

        await Navigator.of(context).push(
        MaterialPageRoute(
            builder: (_) => ClientDetailsScreen(
            name: (record['full_name'] ?? '').toString(),
            clientId: 'CL-${id.toString().padLeft(3, '0')}',
            phone: (record['phone_number'] ?? '').toString(),
            ),
        ),
        );
        break;
    }

    case 'Documents':
        await _documentsService.downloadAndOpenDocument(result.data);
        break;
    }
}

Future<void> _openTask(Map<String, dynamic> record) async {
  final dueDate = DateTime.tryParse(
    record['due_date']?.toString() ?? '',
  );

  if (dueDate == null) return;

  final rawTime = record['due_time']?.toString();
  TimeOfDay? taskTime;

  if (rawTime != null && rawTime.isNotEmpty) {
    final parts = rawTime.split(':');
    if (parts.length >= 2) {
      taskTime = TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 0,
        minute: int.tryParse(parts[1]) ?? 0,
      );
    }
  }

  final linkedCaseId = record['case'] is int
      ? record['case'] as int
      : int.tryParse(record['case']?.toString() ?? '');

  final formData = TaskFormData(
    title: (record['title'] ?? '').toString(),
    description: (record['description'] ?? '').toString(),
    dueDate: dueDate,
    time: taskTime,
    priority: (record['priority'] ?? 'medium')
        .toString()
        .toLowerCase()
        .replaceFirstMapped(
          RegExp(r'^\w'),
          (match) => match.group(0)!.toUpperCase(),
        ),
    linkedCase: null,
    linkedCaseId: linkedCaseId,
    assignedTo: 'Me',
  );

  final casesData = await _casesService.fetchCasesData();

if (!mounted) return;

await Navigator.of(context).push(
  MaterialPageRoute(
    builder: (_) => EditTaskScreen(
      initial: formData,
      cases: casesData.cases,
    ),
  ),
);
}

  @override
  Widget build(BuildContext context) {
    final results = _filteredResults;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _query = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search cases, clients, tasks...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _query = '';
                            });
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),

            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: _categories.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final category = _categories[index];
                  final selected = _selectedCategory == category;

                  return ChoiceChip(
                    label: Text(category),
                    selected: selected,
                    onSelected: (_) {
                      setState(() {
                        _selectedCategory = category;
                      });
                    },
                  );
                },
              ),
            ),

            const SizedBox(height: 12),

            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton(
                                  onPressed: _loadSearchData,
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : results.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.search_off,
                                    size: 48,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .outline,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    _query.isEmpty
                                        ? 'No records found'
                                        : 'No matching results',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Try a different search term.',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                4,
                                16,
                                24,
                              ),
                              itemCount: results.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final result = results[index];

                                return ListTile(
                                  contentPadding:
                                      const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 6,
                                  ),
                                  leading: CircleAvatar(
                                    child: Icon(
                                      _categoryIcon(result.category),
                                    ),
                                  ),
                                  title: Text(
                                    result.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text(
                                    result.subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: Text(
                                    result.category,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall,
                                  ),
                                  onTap: () => _openResult(result),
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

class _SearchResult {
  final String category;
  final String title;
  final String subtitle;
  final Map<String, dynamic> data;

  const _SearchResult({
    required this.category,
    required this.title,
    required this.subtitle,
    required this.data,
  });
}
