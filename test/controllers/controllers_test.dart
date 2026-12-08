import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:infocare_crm/config/app_config.dart';
import 'package:infocare_crm/controllers/auth_controller.dart';
import 'package:infocare_crm/controllers/pipeline_controller.dart';
import 'package:infocare_crm/controllers/report_controller.dart';
import 'package:infocare_crm/controllers/task_controller.dart';
import 'package:infocare_crm/services/api_service.dart';

import '../helpers/fake_api.dart';

Map<String, dynamic> task(String id) => {
  'id': id,
  'title': 'T$id',
  'assigned_user_id': 'u1',
  'assigned_user_name': 'U',
  'due_date': '2026-12-31T00:00:00Z',
  'status': 'pending',
  'created_at': '2026-12-01T00:00:00Z',
};

Map<String, dynamic> deal(String id, String stage, num value) => {
  'id': id,
  'stage': stage,
  'estimated_value': value,
};

Future<void> pumpApp(WidgetTester tester) async {
  Get.testMode = false;
  await tester.pumpWidget(
    GetMaterialApp(
      home: const SizedBox(),
      getPages: [
        GetPage(name: '/dashboard', page: () => const SizedBox()),
        GetPage(name: '/login', page: () => const SizedBox()),
      ],
    ),
  );
}

void main() {
  late FakeAdapter adapter;

  setUp(() {
    Get.testMode = true;
    Get.reset();
    adapter = FakeAdapter()
      ..on('GET /branches', [])
      ..on('GET /industries', [])
      ..on('GET /tasks', [task('t1'), task('t2')])
      ..on('GET /pipeline', [
        deal('d1', 'new', 100),
        deal('d2', 'won', 300),
        deal('d3', 'lost', 50),
      ])
      ..on('GET /quotations', []);
    Get.put<ApiService>(makeApi(adapter));
  });

  tearDown(Get.reset);

  test('AppConfig defaults and url normalisation', () {
    expect(AppConfig.defaultCurrency, 'AED');
    expect(AppConfig.defaultVatPercent, 5.0);
    expect(
      AppConfig.normalizeApiBaseUrl('http://h:3000/'),
      'http://h:3000/api',
    );
    expect(AppConfig.normalizeApiBaseUrl(''), endsWith('/api'));
  });

  group('AuthController', () {
    test('failed login sets error and no token header', () async {
      adapter.on('POST /auth/login', {
        'message': 'Invalid credentials',
      }, status: 401);
      final c = Get.put(AuthController());
      expect(await c.login('a@b.c', 'bad'), isFalse);
      expect(c.errorMessage.value, 'Invalid credentials');
      expect(c.isLoggedIn.value, isFalse);
      expect(c.isLoading.value, isFalse);
    });

    testWidgets('successful login stores user, sends bearer token afterwards', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.runAsync(() async {
        adapter.on('POST /auth/login', {
          'token': 'tok',
          'user': {
            'id': 'u1',
            'name': 'Sam',
            'email': 's@t.c',
            'role': 'branch_sales',
            'branch': 'Dubai',
          },
        });
        final c = Get.put(AuthController());
        expect(await c.login('s@t.c', 'pw'), isTrue);
        expect(c.currentUser.value?.id, 'u1');
        expect(c.isLoggedIn.value, isTrue);
        expect(c.selectedBranch.value, 'Dubai');
        await Get.find<ApiService>().get<dynamic>('/branches');
        expect(adapter.requests.last.headers['Authorization'], 'Bearer tok');
      });
    });

    test('requests carry no apikey / fallback bearer before login', () async {
      await Get.find<ApiService>().get<dynamic>('/branches');
      final h = adapter.requests.last.headers;
      expect(h.containsKey('apikey'), isFalse);
      expect(h.containsKey('Authorization'), isFalse);
    });

    testWidgets('restricted user branch filter resolves to assigned branches', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.runAsync(() async {
        adapter.on('POST /auth/login', {
          'token': 't',
          'user': {
            'id': 'u1',
            'name': 'Sam',
            'role': 'branch_sales',
            'branch': 'Dubai',
          },
        });
        final c = Get.put(AuthController());
        await c.login('s@t.c', 'pw');
        expect(c.resolveBranchFilter('All'), 'Dubai');
        expect(c.resolveBranchFilter('RAK'), 'RAK');
      });
    });
  });

  test('TaskController loads tasks', () async {
    final c = Get.put(TaskController());
    await c.fetchTasks();
    expect(c.tasks.length, 2);
    expect(c.isLoading.value, isFalse);
  });

  test('TaskController keeps empty list on API failure', () async {
    adapter.on('GET /tasks', {'message': 'boom'}, status: 500);
    final c = Get.put(TaskController());
    await c.fetchTasks();
    expect(c.tasks, isEmpty);
    expect(c.isLoading.value, isFalse);
  });

  test('PipelineController groups deals and totals by stage', () async {
    final c = Get.put(PipelineController());
    await c.fetchPipelineDeals();
    expect(c.deals.length, 3);
    expect(c.getDealsForStage('won').length, 1);
    expect(c.getStageTotalValue('won'), 300);
    expect(c.getStageTotalValue('contacted'), 0);
  });

  testWidgets('PipelineController rolls back stage move on failure', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.runAsync(() async {
      {
        {
          adapter.on('PATCH /pipeline/deals/d1/stage', {
            'message': 'nope',
          }, status: 500);
          final c = Get.put(PipelineController());
          await c.fetchPipelineDeals();
          final ok = await c.moveDealStage('d1', 'contacted');
          expect(ok, isFalse);
          expect(c.deals.firstWhere((d) => d.id == 'd1').stage, 'new');
          expect(await c.moveDealStage('missing', 'won'), isFalse);
        }
      }
    });
    // Let the error snackbar finish its animation/timers before teardown.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  test('ReportController builds snapshot from API data', () async {
    final c = Get.put(ReportController());
    await c.fetchReports();
    final s = c.snapshot.value!;
    expect(s.deals.length, 3);
    expect(s.wonValue, 300);
    expect(s.winRate, 50);
    expect(c.isLoading.value, isFalse);
  });
}
