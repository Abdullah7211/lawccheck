
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../widgets/app_bottom_nav.dart';

import '../widgets/app_calendar.dart';
import '../widgets/quick_actions.dart';
import '../services/dashboard_service.dart';


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DashboardService _dashboardService = DashboardService();

  late Future<DashboardData> _dashboardFuture;

  @override
  void initState() {
    super.initState();
    _dashboardFuture = _dashboardService.fetchDashboard();
  }


  DateTime? _getHearingDateTime(Map<String, dynamic> hearing) {
    final dateValue = hearing['hearing_date']?.toString();

    if (dateValue == null) return null;

    final date = DateTime.tryParse(dateValue);
    if (date == null) return null;

    final timeValue = hearing['hearing_time']?.toString();

    if (timeValue == null || timeValue.isEmpty) {
      return DateTime(
        date.year,
        date.month,
        date.day,
        23,
        59,
      );
    }

    final parts = timeValue.split(':');
    if (parts.length < 2) return null;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null || minute == null) return null;

    return DateTime(
      date.year,
      date.month,
      date.day,
      hour,
      minute,
    );
  }

  Map<String, dynamic>? _getNextHearing(
    List<Map<String, dynamic>> hearings,
  ) {
    final now = DateTime.now();

    final upcoming = hearings.where((hearing) {
      if (hearing['status']?.toString().toLowerCase() != 'scheduled') {
        return false;
      }

      final hearingDateTime = _getHearingDateTime(hearing);

      return hearingDateTime != null &&
          !hearingDateTime.isBefore(now);
    }).toList();

    if (upcoming.isEmpty) return null;

    upcoming.sort((a, b) {
      return _getHearingDateTime(a)!
          .compareTo(_getHearingDateTime(b)!);
    });

    return upcoming.first;
  }

  Map<String, dynamic>? _getNextHearingCase(DashboardData data) {
    final hearing = _getNextHearing(data.hearings);

    if (hearing == null) return null;

    final hearingCaseId = hearing['case']?.toString();

    for (final caseData in data.cases) {
      if (caseData['id']?.toString() == hearingCaseId) {
        return caseData;
      }
    }

    return null;
  }

  
  List<CalendarEvent> _buildCalendarEvents(DashboardData data) {
    final events = <CalendarEvent>[];

    // Convert hearings into calendar events.
    for (final hearing in data.hearings) {
      final status = hearing['status']?.toString().toLowerCase();

      if (status == 'cancelled') continue;

      final hearingDateTime = _getHearingDateTime(hearing);
      if (hearingDateTime == null) continue;

      Map<String, dynamic>? linkedCase;

      for (final caseData in data.cases) {
        if (caseData['id']?.toString() ==
            hearing['case']?.toString()) {
          linkedCase = caseData;
          break;
        }
      }

      final caseTitle =
          linkedCase?['title']?.toString() ?? 'Hearing';

      final caseNumber =
          linkedCase?['case_number']?.toString() ?? '';

      final courtName =
          hearing['court_name']?.toString() ?? '';

      final subtitle = [
        caseNumber,
        courtName,
      ].where((value) => value.isNotEmpty).join(' · ');

      events.add(
        CalendarEvent(
          dateTime: hearingDateTime,
          title: caseTitle,
          subtitle: subtitle.isEmpty ? 'Scheduled hearing' : subtitle,
          type: CalendarEventType.hearing,
        ),
      );
    }

    // Convert tasks into calendar events.
    for (final task in data.tasks) {
      final status = task['status']?.toString().toLowerCase();

      if (status == 'cancelled') continue;

      final dueDate = task['due_date']?.toString();

      if (dueDate == null || dueDate.isEmpty) continue;

      final taskDateTime = DateTime.tryParse(dueDate);

      if (taskDateTime == null) continue;

      final description =
          task['description']?.toString().trim() ?? '';

      final priority =
          task['priority']?.toString().toLowerCase();

      events.add(
        CalendarEvent(
          dateTime: taskDateTime,
          title: task['title']?.toString() ?? 'Task',
          subtitle: description.isEmpty ? 'Task due' : description,
          type: CalendarEventType.task,
          isHighPriority: priority == 'high' || priority == 'urgent',
        ),
      );
    }

    return events;
  }

  
  List<int> _getWeeklyWorkload(DashboardData data) {
    final now = DateTime.now();

    // Sunday is the first day of the displayed week.
    final startOfWeek = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday % 7));

    final counts = List<int>.filled(7, 0);

    void addToDay(DateTime date) {
      final dayIndex = date.difference(startOfWeek).inDays;

      if (dayIndex >= 0 && dayIndex < 7) {
        counts[dayIndex]++;
      }
    }

    // Count scheduled hearings.
    for (final hearing in data.hearings) {
      if (hearing['status']?.toString().toLowerCase() !=
          'scheduled') {
        continue;
      }

      final date = _getHearingDateTime(hearing);

      if (date != null) {
        addToDay(date);
      }
    }

    // Count tasks with due dates, excluding cancelled tasks.
    for (final task in data.tasks) {
      if (task['status']?.toString().toLowerCase() ==
          'cancelled') {
        continue;
      }

      final dueDate = task['due_date']?.toString();

      if (dueDate == null || dueDate.isEmpty) continue;

      final date = DateTime.tryParse(dueDate);

      if (date != null) {
        addToDay(date);
      }
    }

    return counts;
  }


  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DashboardData>(
      future: _dashboardFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Unable to load dashboard.\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final profile = snapshot.data!.profile;

        final firstName = (profile['first_name'] ?? '').toString().trim();
        final lastName = (profile['last_name'] ?? '').toString().trim();

        final displayName = [
          firstName,
          lastName,
        ].where((part) => part.isNotEmpty).join(' ');

        return Container(
          width: double.infinity,
          color: const Color(0xFFF5F4F0),
          child: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                AppBottomNav.contentBottomSpace(context),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _HomeHeader(
                    name: displayName.isEmpty ? 'Advocate' : displayName,
                  ),
                  SizedBox(height: 10),
                  _NextHearingCard(
                    hearing: _getNextHearing(snapshot.data!.hearings),
                    caseData: _getNextHearingCase(snapshot.data!),
                  ),
                  SizedBox(height: 10),
                  _WeeklyWorkload(
                    dailyCounts: _getWeeklyWorkload(snapshot.data!),
                  ),
                  SizedBox(height: 16),
                  AppCalendar(
                    events: _buildCalendarEvents(snapshot.data!),
                  ),
                  SizedBox(height: 16),
                  QuickActions(),
                  SizedBox(height: 16),
                  _RecentActivity(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}


// --------------------------------------------------
// HEADER
// --------------------------------------------------

class _HomeHeader extends StatelessWidget {
  final String name;

  const _HomeHeader({required this.name});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFF0D294E),
              shape: BoxShape.circle,
            ),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'A',
              style: TextStyle(
                color: Color(0xFFF5F4F0),
                fontSize: 14,
                fontFamily: 'SF Pro',
                fontWeight: FontWeight.w600,
                height: 1.43,
                letterSpacing: -0.15,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Good afternoon',
                  style: TextStyle(
                    color: Color(0xFF727B86),
                    fontSize: 12,
                    fontFamily: 'SF Pro',
                    fontWeight: FontWeight.w400,
                    height: 1.33,
                  ),
                ),
                Text(
                  name,
                  style: TextStyle(
                    color: Color(0xFF0D294E),
                    fontSize: 19,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w600,
                    height: 1.20,
                  ),
                ),
              ],
            ),
          ),
          const _HeaderIcon(icon: Icons.notifications_none_rounded),
          const _HeaderIcon(icon: Icons.search_rounded),
          _HeaderIcon(
            icon: Icons.menu_rounded, // 3 bars instead of 3 dots
            onTap: () => Scaffold.of(context).openDrawer(),
          ),
        ],
      ),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _HeaderIcon({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Icon(
          icon,
          size: 22,
          color: const Color(0xFF0D294E),
        ),
      ),
    );
  }
}
// --------------------------------------------------
// NEXT HEARING CARD
// --------------------------------------------------

class _NextHearingCard extends StatefulWidget {
  final Map<String, dynamic>? hearing;
  final Map<String, dynamic>? caseData;

  const _NextHearingCard({
    this.hearing,
    this.caseData,
  });

  @override
  State<_NextHearingCard> createState() => _NextHearingCardState();
}

class _NextHearingCardState extends State<_NextHearingCard> {
  late DateTime _currentDateTime;
  Timer? _timer;

  @override
  void initState() {
    super.initState();

    // Get the phone's current local date and time.
    _currentDateTime = DateTime.now();

    // Refresh the displayed time every second.
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;

      setState(() {
        _currentDateTime = DateTime.now();
      });
    });
  }

  @override
  void dispose() {
    // Stop the timer when this widget is removed.
    _timer?.cancel();
    super.dispose();
  }

  // Format current time as HH:mm.
  String get _currentTime {
    final hour = _currentDateTime.hour % 12 == 0
        ? 12
        : _currentDateTime.hour % 12;

    final minute = _currentDateTime.minute.toString().padLeft(2, '0');

    final period = _currentDateTime.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  // Format current date as Wednesday, 28 October.
  String get _currentDate {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${weekdays[_currentDateTime.weekday - 1]}, '
        '${_currentDateTime.day} '
        '${months[_currentDateTime.month - 1]}';
  }


  DateTime? get _hearingDateTime {
    final hearing = widget.hearing;
    if (hearing == null) return null;

    final dateValue = hearing['hearing_date']?.toString();
    if (dateValue == null) return null;

    final date = DateTime.tryParse(dateValue);
    if (date == null) return null;

    final timeValue = hearing['hearing_time']?.toString();

    if (timeValue == null || timeValue.isEmpty) {
      return DateTime(date.year, date.month, date.day, 23, 59);
    }

    final parts = timeValue.split(':');
    if (parts.length < 2) return null;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null || minute == null) return null;

    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  String get _countdown {
    final hearingDateTime = _hearingDateTime;

    if (hearingDateTime == null) return 'No upcoming hearing';

    final difference = hearingDateTime.difference(_currentDateTime);

    if (difference.isNegative) return 'Starting now';

    final days = difference.inDays;
    final hours = difference.inHours % 24;
    final minutes = difference.inMinutes % 60;

    if (days > 0) return 'in ${days}d ${hours}h';
    if (difference.inHours > 0) return 'in ${difference.inHours}h ${minutes}m';

    return 'in ${difference.inMinutes}m';
  }

  String get _caseTitle {
    return widget.caseData?['title']?.toString() ?? 'No upcoming hearing';
  }

  String get _caseReference {
    final caseData = widget.caseData;
    if (caseData == null) return 'No scheduled hearing';

    final caseNumber = caseData['case_number']?.toString() ?? '';
    final courtName = widget.hearing?['court_name']?.toString() ?? '';

    return [
      caseNumber,
      courtName,
    ].where((value) => value.isNotEmpty).join(' · ');
  }

  String get _courtName {
    final courtName = widget.hearing?['court_name']?.toString();

    if (courtName == null || courtName.isEmpty) return '';

    return courtName;
  }


  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 206,
      padding: const EdgeInsets.all(12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF0D294E),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // BACKGROUND IMAGE
          Positioned(
            right: -35,
            bottom: -95,
            width: 340,
            height: 340,
            child: Image.asset(
              'assets/image/back.png',
              fit: BoxFit.contain,
            ),
          ),

          // CARD TEXT CONTENT
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Heading and countdown
              Row(
                children: [
                  const Text(
                    'NEXT HEARING',
                    style: TextStyle(
                      color: Color(0xFFF5F4F0),
                      fontSize: 12,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                      height: 1.33,
                      letterSpacing: 1.20,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F4F0),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      _countdown,
                      style: TextStyle(
                        color: Color(0xFF202B38),
                        fontSize: 12,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        height: 1.33,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 7),

              // CURRENT PHONE TIME
              Text(
                _currentTime,
                style: const TextStyle(
                  color: Color(0xFFF5F4F0),
                  fontSize: 72,
                  fontFamily: 'Fraunces',
                  fontWeight: FontWeight.w600,
                  height: 0.85,
                ),
              ),

              const SizedBox(height: 3),

              // CURRENT PHONE DATE
              Text(
                _currentDate,
                style: const TextStyle(
                  color: Color(0xFFF5F4F0),
                  fontSize: 14,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w400,
                  height: 1.43,
                ),
              ),

              const Spacer(),

              // Case title
              Text(
                _caseTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Color(0xFFF5F4F0),
                  fontSize: 20,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                  height: 1.40,
                ),
              ),

              const SizedBox(height: 4),

              // Case number and room
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _caseReference,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFF5F4F0),
                        fontSize: 14,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w400,
                        height: 1.43,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _courtName,
                    style: TextStyle(
                      color: Color(0xFFF5F4F0),
                      fontSize: 14,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w400,
                      height: 1.43,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// WEEKLY WORKLOAD
// --------------------------------------------------

class _WeeklyWorkload extends StatelessWidget {
  final List<int> dailyCounts;

  const _WeeklyWorkload({
    required this.dailyCounts,
  });

  double get _maxCount {
  return dailyCounts.fold<int>(0, (a, b) => a > b ? a : b).toDouble();
  }

  double _barHeight(int count) {
    if (_maxCount == 0) return 4;

    return (count / _maxCount * 55).clamp(4.0, 55.0);
  }

  int get _totalItems {
    return dailyCounts.fold<int>(0, (sum, count) => sum + count);
  }

  static const List<String> _days = [
    'S',
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 136,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Workload this week',
                style: TextStyle(
                  color: Color(0xFF0D294E),
                  fontSize: 12,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w400,
                  height: 1.33,
                ),
              ),
              Text(
                '$_totalItems items',
                style: TextStyle(
                  color: Color(0xFF0D294E),
                  fontSize: 12,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w400,
                  height: 1.33,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            height: 80,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (index) {
                final bool isToday = index == DateTime.now().weekday % 7;

                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 40,
                        height: _barHeight(dailyCounts[index]),
                        decoration: BoxDecoration(
                          color: isToday
                              ? const Color(0xFF0D294E)
                              : const Color(0xFFC8C8C8),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _days[index],
                        style: const TextStyle(
                          color: Color(0xFF0D294E),
                          fontSize: 10,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w400,
                          height: 1.50,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// RECENT ACTIVITY
// --------------------------------------------------

class _ActivityItem {
  final String name;
  final String action;
  final String meta;

  const _ActivityItem({
    required this.name,
    required this.action,
    required this.meta,
  });
}

class _RecentActivity extends StatelessWidget {
  const _RecentActivity();

  static const List<_ActivityItem> _items = [
    _ActivityItem(
      name: 'Nadia',
      action: 'uploaded Witness_Statement.pdf',
      meta: 'CS-2024/077 · 12m ago',
    ),
    _ActivityItem(
      name: 'Imran',
      action: 'completed "Collect exhibits"',
      meta: 'CS-2023/310 · 1h ago',
    ),
    _ActivityItem(
      name: 'Nusrat Traders',
      action: 'paid invoice #1042',
      meta: 'Billing · 3h ago',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Recent activity',
            style: TextStyle(
              color: Color(0xFF0D294E),
              fontSize: 19,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w600,
              height: 1.20,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(left: 20),
            decoration: const BoxDecoration(
              border: Border(
                left: BorderSide(width: 1, color: Color(0xFFF5F4F0)),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(_items.length, (index) {
                return _ActivityRow(
                  item: _items[index],
                  isFirst: index == 0,
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  final _ActivityItem item;
  final bool isFirst;

  const _ActivityRow({required this.item, required this.isFirst});

  @override
  Widget build(BuildContext context) {
    final double topPadding = isFirst ? 0 : 16;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: EdgeInsets.only(top: topPadding),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: item.name,
                        style: const TextStyle(
                          color: Color(0xFF0D294E),
                          fontSize: 14,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                          height: 1.43,
                        ),
                      ),
                      const TextSpan(
                        text: ' ',
                        style: TextStyle(
                          color: Color(0xFF0D294E),
                          fontSize: 14,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w400,
                          height: 1.43,
                        ),
                      ),
                      TextSpan(
                        text: item.action,
                        style: const TextStyle(
                          color: Color(0xFF202B38),
                          fontSize: 14,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w400,
                          height: 1.43,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  item.meta,
                  style: const TextStyle(
                    color: Color(0xFF202B38),
                    fontSize: 12,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w400,
                    height: 1.33,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Timeline dot (10px fill + 4px navy ring)
        Positioned(
          left: -26,
          top: topPadding + 6,
          child: Container(
            width: 10,
            height: 10,
            decoration: const BoxDecoration(
              color: Color(0xFFF5F4F0),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0xFF0D294E),
                  blurRadius: 0,
                  offset: Offset(0, 0),
                  spreadRadius: 4,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}