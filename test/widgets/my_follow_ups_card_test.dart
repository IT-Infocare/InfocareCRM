import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:infocare_crm/controllers/auth_controller.dart';
import 'package:infocare_crm/models/follow_up_model.dart';
import 'package:infocare_crm/models/user_model.dart';
import 'package:infocare_crm/utils/date_utils.dart';
import 'package:infocare_crm/widgets/my_follow_ups_card.dart';
import '../helpers/fake_api.dart';

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
  });

  tearDown(Get.reset);

  test('FollowUpsData.currentAndUpcoming puts today first in ascending order', () {
    final now = DateTime.now();
    final todayEarly = DateTime(now.year, now.month, now.day, 9, 30);
    final todayLate = DateTime(now.year, now.month, now.day, 15, 45);
    final tomorrow = DateTime(now.year, now.month, now.day + 1, 10, 0);
    final yesterday = DateTime(now.year, now.month, now.day - 1, 11, 0);

    final data = FollowUpsData.fromJson({
      'overdue': [
        {
          'kind': 'lead',
          'id': 'o1',
          'company_name': 'Overdue LLC',
          'contact_name': 'Mr Past',
          'due_at': yesterday.toUtc().toIso8601String(),
          'type': 'call',
        },
      ],
      'today': [
        {
          'kind': 'lead',
          'id': 't2',
          'company_name': 'Afternoon LLC',
          'contact_name': 'Mr Afternoon',
          'due_at': todayLate.toUtc().toIso8601String(),
          'type': 'visit',
        },
        {
          'kind': 'lead',
          'id': 't1',
          'company_name': 'Morning LLC',
          'contact_name': 'Ms Morning',
          'due_at': todayEarly.toUtc().toIso8601String(),
          'type': 'call',
        },
      ],
      'upcoming': [
        {
          'kind': 'lead',
          'id': 'u1',
          'company_name': 'Tomorrow LLC',
          'contact_name': 'Mr Next',
          'due_at': tomorrow.toUtc().toIso8601String(),
          'type': 'call',
        },
      ],
    });

    final ordered = data.currentAndUpcoming;
    expect(ordered.map((e) => e.id).toList(), ['t1', 't2', 'u1']);
    expect(ordered.first.displayHeading, 'Morning LLC');
    expect(ordered.first.displayContact, 'Ms Morning');
    expect(data.overdueAscending.map((e) => e.id).toList(), ['o1']);
  });

  testWidgets(
    'MyFollowUpsCard renders today first in ascending date & time order, with details and overdue below',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime.now();
      final todayEarly = DateTime(now.year, now.month, now.day, 10, 0);
      final todayLate = DateTime(now.year, now.month, now.day, 16, 30);
      final nextWeek = DateTime(now.year, now.month, now.day + 5, 11, 15);
      final yesterday = DateTime(now.year, now.month, now.day - 1, 14, 0);

      final adapter = FakeAdapter()
        ..on('GET /branches', [])
        ..on('GET /industries', [])
        ..on('GET /designations', [])
        ..on('GET /dashboard/follow-ups', {
          'overdue': [
            {
              'kind': 'lead',
              'id': 'ov-1',
              'company_name': 'Past Due Co',
              'contact_name': 'Mr Old',
              'phone': '+971 50 9999999',
              'requirement': 'Missed callback',
              'due_at': yesterday.toUtc().toIso8601String(),
              'type': 'call',
            },
          ],
          'today': [
            {
              'kind': 'lead',
              'id': 'td-1',
              'company_name': 'First Today LLC',
              'contact_name': 'Mr Alpha',
              'phone': '+971 50 1111111',
              'requirement': 'CCTV Site Survey',
              'due_at': todayEarly.toUtc().toIso8601String(),
              'type': 'visit',
            },
            {
              'kind': 'lead',
              'id': 'td-2',
              'company_name': 'Second Today LLC',
              'contact_name': 'Ms Beta',
              'phone': '+971 50 2222222',
              'requirement': 'Send BOQ quote',
              'due_at': todayLate.toUtc().toIso8601String(),
              'type': 'call',
            },
          ],
          'upcoming': [
            {
              'kind': 'lead',
              'id': 'up-1',
              'company_name': "SAM'S ACADAMY",
              'contact_name': 'MR. SAM',
              'phone': '+971 50 54484564',
              'requirement': 'INSTALLATION OF CCTV CAMERA',
              'due_at': nextWeek.toUtc().toIso8601String(),
              'type': 'call',
            },
          ],
        });

      Get.put(makeApi(adapter));
      final auth = Get.put(AuthController());
      auth.currentUser.value = UserModel(
        id: 'u1',
        name: 'Soniya',
        username: 'soniya',
        email: 'soniya@infocare.ae',
        role: 'branch_sales',
        branch: 'INFOCARE DXB',
      );

      await tester.pumpWidget(
        const GetMaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: MyFollowUpsCard(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Next Follow-ups'), findsOneWidget);
      expect(find.text('First Today LLC'), findsOneWidget);
      expect(find.text('Second Today LLC'), findsOneWidget);
      expect(find.text("SAM'S ACADAMY"), findsOneWidget);
      expect(find.text('Overdue (1)'), findsOneWidget);
      expect(find.text('Past Due Co'), findsOneWidget);

      // Verify Date & Time formatting is shown.
      expect(
        find.text(AppDateUtils.formatFormDate(todayEarly)),
        findsNWidgets(2),
      );
      expect(find.text('10:00 AM'), findsOneWidget);
      expect(find.text('04:30 PM'), findsOneWidget);

      // Verify vertical order: Today Early < Today Late < Next Week < Overdue.
      final yFirst = tester.getTopLeft(find.text('First Today LLC')).dy;
      final ySecond = tester.getTopLeft(find.text('Second Today LLC')).dy;
      final yUpcoming = tester.getTopLeft(find.text("SAM'S ACADAMY")).dy;
      final yOverdue = tester.getTopLeft(find.text('Past Due Co')).dy;

      expect(yFirst, lessThan(ySecond));
      expect(ySecond, lessThan(yUpcoming));
      expect(yUpcoming, lessThan(yOverdue));

      // Verify API was called with mine=true.
      final followUpReq = adapter.requests.lastWhere(
        (r) => r.path.contains('/dashboard/follow-ups'),
      );
      expect(followUpReq.queryParameters['mine'], 'true');
    },
  );
}
