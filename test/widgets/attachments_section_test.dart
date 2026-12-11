import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:infocare_crm/controllers/auth_controller.dart';
import 'package:infocare_crm/models/attachment_model.dart';
import 'package:infocare_crm/models/user_model.dart';
import 'package:infocare_crm/services/attachment_service.dart';
import 'package:infocare_crm/widgets/attachments_section.dart';
import '../helpers/fake_api.dart';

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
  });

  tearDown(Get.reset);

  test('AttachmentModel parses view_url and download_url', () {
    final m = AttachmentModel.fromJson({
      'id': 'att-1',
      'file_name': 'Proposal.pdf',
      'file_type': 'application/pdf',
      'file_size': 327680,
      'created_at': '2026-12-11T11:45:00Z',
      'view_url': 'https://example.com/view/Proposal.pdf',
      'download_url': 'https://example.com/dl/Proposal.pdf?download=Proposal.pdf',
    });
    expect(m.id, 'att-1');
    expect(m.fileName, 'Proposal.pdf');
    expect(m.viewUrl, 'https://example.com/view/Proposal.pdf');
    expect(
      m.downloadUrl,
      'https://example.com/dl/Proposal.pdf?download=Proposal.pdf',
    );
    expect(m.isUrlLikelyFresh, isTrue);
  });

  testWidgets(
    'AttachmentsSection renders Open, Download, Upload Files, and attachment count cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const leadId = '11111111-1111-4111-8111-111111111111';
      final adapter = FakeAdapter()
        ..on('GET /branches', [])
        ..on('GET /industries', [])
        ..on('GET /designations', [])
        ..on('GET /leads/$leadId/attachments', [
          {
            'id': 'att-1',
            'file_name': 'Proposal_Hexa.pdf',
            'file_type': 'application/pdf',
            'file_size': 327680,
            'created_at': '2026-12-11T11:45:00Z',
            'view_url': 'https://example.com/view/Proposal_Hexa.pdf',
            'download_url': 'https://example.com/dl/Proposal_Hexa.pdf',
          },
          {
            'id': 'att-2',
            'file_name': 'Site_Photo.jpg',
            'file_type': 'image/jpeg',
            'file_size': 102400,
            'created_at': '2026-12-11T11:46:00Z',
            'view_url': 'https://example.com/view/Site_Photo.jpg',
            'download_url': 'https://example.com/dl/Site_Photo.jpg',
          },
        ]);

      Get.put(makeApi(adapter));
      final auth = Get.put(AuthController());
      auth.currentUser.value = UserModel(
        id: 'u1',
        name: 'Admin',
        username: 'admin',
        email: 'admin@infocare.ae',
        role: 'admin',
        branch: 'INFOCARE DXB',
      );

      await tester.pumpWidget(
        const GetMaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: AttachmentsSection(
                  parent: AttachmentParent.lead,
                  parentId: leadId,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Attachments (2)'), findsOneWidget);
      expect(find.text('Upload Files'), findsOneWidget);
      expect(find.text('Proposal_Hexa.pdf'), findsOneWidget);
      expect(find.text('Site_Photo.jpg'), findsOneWidget);
      expect(find.text('Open'), findsNWidgets(2));
      expect(find.text('Download'), findsNWidgets(2));
      expect(find.byIcon(Icons.delete_outline), findsNWidgets(2));
    },
  );
}
