import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:infocare_crm/controllers/auth_controller.dart';
import 'package:infocare_crm/controllers/lead_controller.dart';
import 'package:infocare_crm/models/branch_model.dart';
import 'package:infocare_crm/models/designation_model.dart';
import 'package:infocare_crm/models/user_model.dart';
import 'package:infocare_crm/screens/leads/forms/lead_form.dart';
import 'package:infocare_crm/utils/date_utils.dart';
import '../helpers/fake_api.dart';

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
    final adapter = FakeAdapter()
      ..on('GET /branches', [])
      ..on('GET /industries', [])
      ..on('GET /designations', [
        {'id': '1', 'name': 'Manager', 'is_active': true},
        {'id': '2', 'name': 'Director', 'is_active': true},
      ]);
    final api = makeApi(adapter);
    Get.put(api);
    final auth = Get.put(AuthController());
    auth.designations.assignAll([
      DesignationModel(id: '1', name: 'Manager'),
      DesignationModel(id: '2', name: 'Director'),
    ]);
    Get.put(LeadController());
  });

  tearDown(Get.reset);

  testWidgets(
    'LeadFormDialog renders Designation, Secondary Contact, DD.MM.YYYY date, and Google Maps picker',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const GetMaterialApp(home: Scaffold(body: LeadFormDialog())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Create New Lead'), findsOneWidget);
      expect(find.text('Company Name *'), findsOneWidget);
      expect(find.text('Contact Person *'), findsOneWidget);
      expect(find.text('Phone / WhatsApp *'), findsNothing);
      expect(find.text('Requirement Details *'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Company Name *')).dx,
        lessThan(tester.getTopLeft(find.text('Contact Person *')).dx),
      );
      expect(find.text('Designation'), findsOneWidget);
      expect(find.text('Secondary Contact (optional)'), findsOneWidget);
      expect(find.text('Contact Name 2'), findsOneWidget);
      expect(find.text('Contact Number 2'), findsOneWidget);
      expect(find.text('Designation 2'), findsOneWidget);
      expect(find.text('Created Date'), findsOneWidget);
      expect(find.text(AppDateUtils.formatFormDate(DateTime.now())), findsOneWidget);
      expect(find.text('Next Follow-up'), findsOneWidget);
      expect(find.text('Select from Google Maps'), findsOneWidget);

      // Open Google Maps picker, paste a Google Maps URL, and confirm selection.
      await tester.tap(find.text('Select from Google Maps'));
      await tester.pumpAndSettle();
      expect(find.text('Select Location from Google Maps'), findsOneWidget);

      await tester.enterText(
        find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              (w.decoration?.hintText?.contains('google.com/maps') ?? false),
        ),
        'https://www.google.com/maps/place/Al+Mirgab,+Sharjah/@25.390607,55.422953,17z',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Use This Location'));
      await tester.pumpAndSettle();

      expect(find.text('Al Mirgab, Sharjah'), findsOneWidget);
      expect(find.text('25.390607, 55.422953'), findsOneWidget);
    },
  );

  testWidgets('IndustryFormDialog creates industry and closes cleanly', (
    tester,
  ) async {
    Get.reset();
    final adapter = FakeAdapter()
      ..on('GET /branches', [])
      ..on('GET /industries', [])
      ..on('GET /designations', [])
      ..on('POST /industries', {
        'id': 'ind_1',
        'code': 'HOSP',
        'name': 'Hospitality',
        'is_active': true,
      });
    Get.put(makeApi(adapter));
    Get.put(AuthController());
    Get.put(LeadController());

    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const GetMaterialApp(home: Scaffold(body: LeadFormDialog())),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add new industry'));
    await tester.pumpAndSettle();
    expect(find.text('Add Industry'), findsOneWidget);

    await tester.enterText(
      find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == 'e.g. HOSP',
      ),
      'HOSP',
    );
    await tester.enterText(
      find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == 'e.g. Hospitality',
      ),
      'Hospitality',
    );
    await tester.tap(find.text('Save Industry'));
    await tester.pumpAndSettle();

    expect(find.text('Add Industry'), findsNothing);
    expect(find.text('Hospitality (HOSP)'), findsOneWidget);

    // Let GetX snackbar auto-dismiss timer finish cleanly.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('LeadFormDialog defaults branch to active header branch', (
    tester,
  ) async {
    Get.reset();
    final adapter = FakeAdapter()
      ..on('GET /branches', [])
      ..on('GET /industries', [])
      ..on('GET /designations', []);
    Get.put(makeApi(adapter));
    final auth = Get.put(AuthController());
    auth.currentUser.value = UserModel(
      id: 'u1',
      username: 'admin',
      name: 'Admin',
      email: 'admin@infocare.ae',
      role: 'admin',
      branch: 'Dubai',
    );
    auth.branches.assignAll([
      BranchModel(
        id: 'b_fzc',
        code: 'FZC',
        name: 'Infocare Systems FZC',
        shortName: 'INFOCARE FZC',
      ),
      BranchModel(
        id: 'b_dxb',
        code: 'DXB',
        name: 'Infocare Dubai',
        shortName: 'INFOCARE DXB',
      ),
    ]);
    auth.selectedBranch.value = 'INFOCARE DXB';
    Get.put(LeadController());

    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const GetMaterialApp(home: Scaffold(body: LeadFormDialog())),
    );
    await tester.pumpAndSettle();

    expect(find.text('INFOCARE DXB'), findsOneWidget);
  });
}
