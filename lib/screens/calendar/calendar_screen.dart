import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../config/app_routes.dart';
import '../../config/app_theme.dart';
import '../../controllers/follow_up_controller.dart';
import '../../models/follow_up_model.dart';
import '../../utils/date_utils.dart';
import '../../widgets/app_header.dart';
import '../../widgets/app_sidebar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_widget.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late final FollowUpController _c;
  DateTime _focused = DateTime.now();
  late DateTime _selected = DateTime.now();

  @override
  void initState() {
    super.initState();
    _c = Get.put(FollowUpController());
    _c.load();
  }

  void _open(FollowUpItem item) {
    final leadId = item.targetLeadId;
    if (leadId != null && leadId.isNotEmpty) {
      Get.toNamed(AppRoutes.leadDetailWithId(leadId));
    } else {
      Get.toNamed(AppRoutes.tasks);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          const AppSidebar(currentRoute: AppRoutes.calendar),
          Expanded(
            child: Column(
              children: [
                const AppHeader(title: 'Follow-up Calendar'),
                Expanded(
                  child: Obx(() {
                    if (_c.isLoading.value) {
                      return const LoadingWidget(
                        message: 'Loading follow-ups...',
                      );
                    }
                    if (_c.errorMessage.value.isNotEmpty) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_c.errorMessage.value),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: _c.load,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      );
                    }
                    final dayItems = _c.itemsForDay(_selected);
                    final overdue = _c.data.value.overdue;
                    return LayoutBuilder(
                      builder: (context, box) {
                        final calendar = _buildCalendar();
                        final list = _buildDayList(dayItems, overdue);
                        if (box.maxWidth < 900) {
                          return SingleChildScrollView(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              children: [
                                calendar,
                                const SizedBox(height: 16),
                                list,
                              ],
                            ),
                          );
                        }
                        return Padding(
                          padding: const EdgeInsets.all(24),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 3,
                                child: SingleChildScrollView(child: calendar),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                flex: 2,
                                child: SingleChildScrollView(child: list),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(Widget child) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppTheme.border),
    ),
    child: child,
  );

  Widget _buildCalendar() {
    return _card(
      TableCalendar<FollowUpItem>(
        firstDay: DateTime.now().subtract(const Duration(days: 365)),
        lastDay: DateTime.now().add(const Duration(days: 365 * 3)),
        focusedDay: _focused,
        selectedDayPredicate: (d) => isSameDay(d, _selected),
        eventLoader: _c.itemsForDay,
        calendarFormat: CalendarFormat.month,
        availableCalendarFormats: const {CalendarFormat.month: 'Month'},
        onDaySelected: (sel, foc) => setState(() {
          _selected = sel;
          _focused = foc;
        }),
        onPageChanged: (foc) => _focused = foc,
        calendarStyle: const CalendarStyle(
          selectedDecoration: BoxDecoration(
            color: AppTheme.primaryTeal,
            shape: BoxShape.circle,
          ),
          todayDecoration: BoxDecoration(
            color: Color(0x4D0F766E),
            shape: BoxShape.circle,
          ),
          markerDecoration: BoxDecoration(
            color: Colors.orange,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }

  Widget _buildDayList(List<FollowUpItem> items, List<FollowUpItem> overdue) {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppDateUtils.formatDate(_selected, format: 'EEEE, d MMMM yyyy'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            const EmptyState(
              title: 'Nothing scheduled',
              description: 'No tasks or follow-ups on this day.',
              icon: Icons.event_available_outlined,
            )
          else
            ...items.map(_tile),
          if (overdue.isNotEmpty) ...[
            const Divider(height: 32),
            Text(
              'Overdue (${overdue.length})',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.redAccent,
              ),
            ),
            const SizedBox(height: 8),
            ...overdue.map(_tile),
          ],
        ],
      ),
    );
  }

  Widget _tile(FollowUpItem i) {
    final who = [
      i.contactName,
      i.companyName,
    ].where((e) => (e ?? '').isNotEmpty).join(' - ');
    final isOverdue = i.dueAt.isBefore(DateTime.now());
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        i.isTask
            ? Icons.check_box_outlined
            : (i.type == 'visit' ? Icons.place_outlined : Icons.phone_outlined),
        color: isOverdue ? Colors.redAccent : AppTheme.primaryTeal,
      ),
      title: Text(i.title, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${AppDateUtils.formatFollowUp(i.dueAt)}${who.isNotEmpty ? '\n$who' : ''}',
      ),
      isThreeLine: who.isNotEmpty,
      trailing: Text(
        i.isTask ? 'Task' : (i.type ?? 'Lead').capitalizeFirst ?? '',
      ),
      onTap: () => _open(i),
    );
  }
}
