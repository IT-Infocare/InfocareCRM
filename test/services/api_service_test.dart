import 'package:flutter_test/flutter_test.dart';
import 'package:infocare_crm/services/customer_service.dart';
import 'package:infocare_crm/services/lead_service.dart';
import 'package:infocare_crm/services/quotation_service.dart';

import '../helpers/fake_api.dart';

void main() {
  test(
    'getLeadById hits only the detail endpoint (no PostgREST fallback)',
    () async {
      final a = FakeAdapter();
      final res = await LeadService(makeApi(a)).getLeadById('x1');
      expect(res.success, isFalse);
      expect(a.requests.length, 1);
      expect(a.requests.single.path, '/leads/x1');
      expect(a.requests.single.queryParameters, isEmpty);
    },
  );

  test('getLeadById success parses lead incl. created_by', () async {
    final a = FakeAdapter()
      ..on('GET /leads/x1', {'id': 'x1', 'name': 'N', 'created_by': 'u9'});
    final res = await LeadService(makeApi(a)).getLeadById('x1');
    expect(res.success, isTrue);
    expect(res.data!.capturedByUserId, 'u9');
  });

  test(
    'customer and quotation detail failures do not retry with eq. filters',
    () async {
      final a = FakeAdapter();
      final api = makeApi(a);
      expect(
        (await CustomerService(api).getCustomerById('c1')).success,
        isFalse,
      );
      expect(
        (await QuotationService(api).getQuotationById('q1')).success,
        isFalse,
      );
      expect(a.requests.length, 2);
      expect(a.requests.every((r) => r.queryParameters.isEmpty), isTrue);
    },
  );

  test('server error message is surfaced', () async {
    final a = FakeAdapter()
      ..on('GET /leads/x1', {'message': 'Forbidden'}, status: 403);
    final res = await LeadService(makeApi(a)).getLeadById('x1');
    expect(res.message, 'Forbidden');
  });
}
