import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:infocare_crm/controllers/auth_controller.dart';
import 'package:infocare_crm/controllers/lead_controller.dart';
import 'package:infocare_crm/models/activity_model.dart';
import 'package:infocare_crm/models/lead_model.dart';
import 'package:infocare_crm/models/user_model.dart';
import 'package:infocare_crm/screens/leads/forms/follow_up_action_dialogs.dart';
import '../helpers/fake_api.dart';

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
  });

  tearDown(Get.reset);

  test('ActivityModel parses is_completed and completed_at', () {
    final a = ActivityModel.fromJson({
      'id': 'a1',
      'lead_id': 'l1',
      'type': 'call',
      'description': 'Called client',
      'created_by': 'Soniya',
      'created_at': '2026-12-11T10:00:00Z',
      'is_completed': true,
      'completed_at': '2026-12-11T10:30:00Z',
    });
    expect(a.isCompleted, isTrue);
    expect(a.completedAt, isNotNull);
  });

  testWidgets(
    'CompleteFollowUpDialog logs completed activity and clears or schedules next follow-up',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const leadId = '11111111-1111-4111-8111-111111111111';
      final lead = LeadModel(
        id: leadId,
        contactName: 'Haroon',
        companyName: 'Sunday Mangrove',
        phone: '0563646284',
        email: '',
        source: 'direct_visit',
        branch: 'INFOCARE DXB',
        requirement: '137 CAM AND GRA',
        estimatedValue: 98000,
        status: 'new',
        stage: 'new',
        createdAt: DateTime(2026, 12, 11),
        nextFollowUpAt: DateTime(2026, 12, 12, 22, 12),
        nextFollowUpType: 'call',
      );

      final adapter = FakeAdapter()
        ..on('GET /branches', [])
        ..on('GET /industries', [])
        ..on('GET /designations', [])
        ..on('GET /leads', [])
        ..on('POST /leads/$leadId/activities', {
          'id': 'act-done-1',
          'lead_id': leadId,
          'type': 'call',
          'description': 'Completed Call follow-up — Client asked for quote',
          'created_by': 'Soniya',
          'created_at': '2026-12-11T18:00:00Z',
          'is_completed': true,
          'completed_at': '2026-12-11T18:00:00Z',
        })
        ..on('PUT /leads/$leadId', {
          ...lead.toJson(),
          'id': leadId,
          'next_follow_up_at': '2026-12-15T10:00:00Z',
          'next_follow_up_type': 'visit',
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
      final leadCtrl = Get.put(LeadController());
      leadCtrl.selectedLead.value = lead;

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => showDialog(
                  context: ctx,
                  builder: (_) => CompleteFollowUpDialog(lead: lead),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Mark Follow-up Completed'), findsOneWidget);
      expect(find.text('Schedule another / next follow-up'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField),
        'Client asked for quote',
      );
      await tester.tap(find.text('Schedule another / next follow-up'));
      await tester.pumpAndSettle();

      expect(find.text('Complete & Schedule Next'), findsOneWidget);
      await tester.ensureVisible(find.text('Complete & Schedule Next'));
      await tester.tap(find.text('Complete & Schedule Next'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(leadCtrl.leadActivities.length, 1);
      expect(leadCtrl.leadActivities.first.isCompleted, isTrue);

      final putReq = adapter.requests.lastWhere(
        (r) => r.method == 'PUT' && r.path.contains('/leads/$leadId'),
      );
      expect((putReq.data as Map)['next_follow_up_at'], isNotNull);
    },
  );

  testWidgets('ScheduleFollowUpDialog saves a new follow-up', (tester) async {
    const leadId = '22222222-2222-4222-8222-222222222222';
    final lead = LeadModel(
      id: leadId,
      contactName: 'Haroon',
      companyName: 'Sunday Mangrove',
      phone: '0563646284',
      email: '',
      source: 'direct_visit',
      branch: 'INFOCARE DXB',
      requirement: '137 CAM AND GRA',
      estimatedValue: 98000,
      status: 'new',
      stage: 'new',
      createdAt: DateTime(2026, 12, 11),
    );

    final adapter = FakeAdapter()
      ..on('GET /branches', [])
      ..on('GET /industries', [])
      ..on('GET /designations', [])
      ..on('GET /leads', [])
      ..on('PUT /leads/$leadId', {
        ...lead.toJson(),
        'id': leadId,
        'next_follow_up_at': '2026-12-14T10:00:00Z',
        'next_follow_up_type': 'call',
      });

    Get.put(makeApi(adapter));
    Get.put(AuthController());
    final leadCtrl = Get.put(LeadController());
    leadCtrl.selectedLead.value = lead;

    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showDialog(
                context: ctx,
                builder: (_) => ScheduleFollowUpDialog(lead: lead),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Add Follow-up'), findsOneWidget);
    await tester.tap(find.text('Save Follow-up'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(leadCtrl.selectedLead.value?.nextFollowUpAt, isNotNull);
    expect(leadCtrl.selectedLead.value?.nextFollowUpType, 'call');
  });

  testWidgets(
    'NotCompletedFollowUpDialog logs not-completed activity and clears follow-up',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const leadId = '33333333-3333-4333-8333-333333333333';
      final lead = LeadModel(
        id: leadId,
        contactName: 'Mr. Alex',
        companyName: 'Test Automation',
        phone: '+971 5255464664',
        email: '',
        source: 'website',
        branch: 'INFOCARE FZC',
        requirement: '40 IP Camera',
        estimatedValue: 0,
        status: 'new',
        stage: 'new',
        createdAt: DateTime(2026, 12, 14),
        nextFollowUpAt: DateTime(2026, 12, 15, 10, 0),
        nextFollowUpType: 'call',
      );

      final adapter = FakeAdapter()
        ..on('GET /branches', [])
        ..on('GET /industries', [])
        ..on('GET /designations', [])
        ..on('GET /leads', [])
        ..on('POST /leads/$leadId/activities', {
          'id': 'act-nc-1',
          'lead_id': leadId,
          'type': 'call',
          'description': 'Follow-up not completed (Call) — No answer',
          'created_by': 'Admin',
          'created_at': '2026-12-16T05:00:00Z',
          'is_completed': false,
        })
        ..on('PUT /leads/$leadId', {
          ...lead.toJson(),
          'id': leadId,
          'next_follow_up_at': null,
          'next_follow_up_type': null,
        });

      Get.put(makeApi(adapter));
      Get.put(AuthController());
      final leadCtrl = Get.put(LeadController());
      leadCtrl.selectedLead.value = lead;

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => showDialog(
                  context: ctx,
                  builder: (_) => NotCompletedFollowUpDialog(lead: lead),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Did Not Complete Follow-up'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'No answer');
      await tester.tap(find.text('Mark Not Completed'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(leadCtrl.leadActivities.length, 1);
      expect(leadCtrl.leadActivities.first.isCompleted, isFalse);
      expect(leadCtrl.selectedLead.value?.nextFollowUpAt, isNull);
    },
  );

  testWidgets('CancelFollowUpDialog logs cancellation and clears follow-up', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const leadId = '44444444-4444-4444-8444-444444444444';
    final lead = LeadModel(
      id: leadId,
      contactName: 'Mr. Alex',
      companyName: 'Test Automation',
      phone: '+971 5255464664',
      email: '',
      source: 'website',
      branch: 'INFOCARE FZC',
      requirement: '40 IP Camera',
      estimatedValue: 0,
      status: 'new',
      stage: 'new',
      createdAt: DateTime(2026, 12, 14),
      nextFollowUpAt: DateTime(2026, 12, 15, 10, 0),
      nextFollowUpType: 'call',
    );

    final adapter = FakeAdapter()
      ..on('GET /branches', [])
      ..on('GET /industries', [])
      ..on('GET /designations', [])
      ..on('GET /leads', [])
      ..on('POST /leads/$leadId/activities', {
        'id': 'act-cancel-1',
        'lead_id': leadId,
        'type': 'call',
        'description': 'Cancelled Call follow-up — Client postponed',
        'created_by': 'Admin',
        'created_at': '2026-12-16T05:00:00Z',
        'is_completed': false,
      })
      ..on('PUT /leads/$leadId', {
        ...lead.toJson(),
        'id': leadId,
        'next_follow_up_at': null,
        'next_follow_up_type': null,
      });

    Get.put(makeApi(adapter));
    Get.put(AuthController());
    final leadCtrl = Get.put(LeadController());
    leadCtrl.selectedLead.value = lead;

    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showDialog(
                context: ctx,
                builder: (_) => CancelFollowUpDialog(lead: lead),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Cancel Follow-up'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Client postponed');
    await tester.tap(find.text('Confirm Cancel'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(leadCtrl.leadActivities.length, 1);
    expect(leadCtrl.selectedLead.value?.nextFollowUpAt, isNull);
  });

  testWidgets('ScheduleFollowUpDialog in reschedule mode logs reschedule activity', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const leadId = '55555555-5555-4555-8555-555555555555';
    final lead = LeadModel(
      id: leadId,
      contactName: 'Mr. Alex',
      companyName: 'Test Automation',
      phone: '+971 5255464664',
      email: '',
      source: 'website',
      branch: 'INFOCARE FZC',
      requirement: '40 IP Camera',
      estimatedValue: 0,
      status: 'new',
      stage: 'new',
      createdAt: DateTime(2026, 12, 14),
      nextFollowUpAt: DateTime(2026, 12, 15, 10, 0),
      nextFollowUpType: 'call',
    );

    final adapter = FakeAdapter()
      ..on('GET /branches', [])
      ..on('GET /industries', [])
      ..on('GET /designations', [])
      ..on('GET /leads', [])
      ..on('PUT /leads/$leadId', {
        ...lead.toJson(),
        'id': leadId,
        'next_follow_up_at': '2026-12-17T10:00:00Z',
        'next_follow_up_type': 'call',
      })
      ..on('POST /leads/$leadId/activities', {
        'id': 'act-resched-1',
        'lead_id': leadId,
        'type': 'call',
        'description': 'Rescheduled Call follow-up — Client asked for tomorrow',
        'created_by': 'Admin',
        'created_at': '2026-12-16T05:00:00Z',
        'is_completed': false,
      });

    Get.put(makeApi(adapter));
    Get.put(AuthController());
    final leadCtrl = Get.put(LeadController());
    leadCtrl.selectedLead.value = lead;

    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showDialog(
                context: ctx,
                builder: (_) =>
                    ScheduleFollowUpDialog(lead: lead, isReschedule: true),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Reschedule Follow-up'), findsNWidgets(2));
    await tester.enterText(find.byType(TextField), 'Client asked for tomorrow');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Reschedule Follow-up'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(leadCtrl.leadActivities.length, 1);
    expect(leadCtrl.selectedLead.value?.nextFollowUpAt, isNotNull);
  });
}
