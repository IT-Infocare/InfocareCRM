import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:infocare_crm/controllers/auth_controller.dart';
import 'package:infocare_crm/controllers/lead_controller.dart';
import 'package:infocare_crm/models/designation_model.dart';
import 'package:infocare_crm/screens/leads/forms/lead_form.dart';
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
    'LeadFormDialog renders Designation and Secondary Contact fields',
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
      expect(find.text('Designation'), findsOneWidget);
      expect(find.text('Secondary Contact (optional)'), findsOneWidget);
      expect(find.text('Contact Name 2'), findsOneWidget);
      expect(find.text('Contact Number 2'), findsOneWidget);
      expect(find.text('Designation 2'), findsOneWidget);
      expect(find.text('Created Date'), findsOneWidget);
      expect(find.text('Next Follow-up'), findsOneWidget);
    },
  );
}
