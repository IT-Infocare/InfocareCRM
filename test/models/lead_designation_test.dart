import 'package:flutter_test/flutter_test.dart';
import 'package:infocare_crm/config/app_constants.dart';
import 'package:infocare_crm/models/lead_model.dart';
import 'package:infocare_crm/services/designation_service.dart';
import 'package:infocare_crm/utils/lead_source_utils.dart';

import '../helpers/fake_api.dart';

void main() {
  test('LeadModel secondary contact + designation roundtrip', () {
    final lead = LeadModel.fromJson({
      'id': 'l1',
      'contact_name': 'A',
      'designation': 'Manager',
      'contact_name_2': 'B',
      'contact_number_2': '+971500000001',
      'designation_2': 'Engineer',
      'created_at': '2026-10-01T10:00:00.000Z',
    });
    expect(lead.designation, 'Manager');
    final json = lead.toJson();
    expect(json['contact_name_2'], 'B');
    expect(json['contact_number_2'], '+971500000001');
    expect(json['designation_2'], 'Engineer');
    expect(lead.copyWith(designation2: 'CTO').designation2, 'CTO');
    expect(LeadModel.fromJson({'id': 'x'}).designation, isNull);
  });

  test('DesignationService GET and POST', () async {
    final adapter = FakeAdapter()
      ..on('GET /designations', [
        {'id': '1', 'name': 'Manager', 'is_active': true},
      ])
      ..on('POST /designations', {'id': '2', 'name': 'Director'});
    final svc = DesignationService(makeApi(adapter));
    final list = await svc.getDesignations();
    expect(list.success, isTrue);
    expect(list.data!.single.name, 'Manager');
    final created = await svc.createDesignation({'name': 'Director'});
    expect(created.data!.name, 'Director');
  });

  test('BNI Reference lead source', () {
    expect(AppConstants.leadSources, contains('bni_reference'));
    expect(AppConstants.leadSources.first, 'direct_visit');
    expect(LeadSourceUtils.getLabel('bni_reference'), 'BNI Reference');
  });
}
