import 'package:flutter_test/flutter_test.dart';
import 'package:infocare_crm/models/lead_model.dart';
import 'package:infocare_crm/models/user_model.dart';
import 'package:infocare_crm/utils/permission_utils.dart';

UserModel u(String role, {String id = 'u1'}) => UserModel(
  id: id,
  username: 'x',
  name: 'X',
  email: 'x@t.com',
  role: role,
  branch: 'Dubai',
);

LeadModel lead({String? byId, String? byName}) => LeadModel.fromJson({
  'id': 'l1',
  'name': 'L',
  if (byId != null) 'created_by': byId,
  if (byName != null) 'captured_by': byName,
});

void main() {
  group('PermissionUtils', () {
    test('null user is denied everywhere', () {
      expect(PermissionUtils.isAdmin(null), isFalse);
      expect(PermissionUtils.canViewAdminSettings(null), isFalse);
      expect(PermissionUtils.canManageUsers(null), isFalse);
      expect(PermissionUtils.canApproveQuotations(null), isFalse);
      expect(PermissionUtils.canSeeProductCost(null), isFalse);
      expect(PermissionUtils.canChangeBranchFilter(null), isFalse);
      expect(PermissionUtils.canDeleteLead(null, lead(byId: 'u1')), isFalse);
    });

    test('role matrix', () {
      expect(PermissionUtils.canApproveQuotations(u('admin')), isTrue);
      expect(PermissionUtils.canApproveQuotations(u('management')), isTrue);
      expect(PermissionUtils.canApproveQuotations(u('branch_sales')), isFalse);
      expect(
        PermissionUtils.canSeeProductCost(u('kerala_back_office')),
        isTrue,
      );
      expect(PermissionUtils.canSeeProductCost(u('viewer')), isFalse);
      expect(PermissionUtils.canEditRecords(u('viewer')), isFalse);
      expect(PermissionUtils.canEditRecords(u('branch_sales')), isTrue);
      expect(PermissionUtils.canManageUsers(u('management')), isFalse);
    });

    test('lead deletion compares user id, not name', () {
      final owner = u('branch_sales', id: 'u1');
      expect(PermissionUtils.canDeleteLead(owner, lead(byId: 'u1')), isTrue);
      expect(PermissionUtils.canDeleteLead(owner, lead(byId: 'u2')), isFalse);
      // matching display name alone must not grant deletion
      expect(PermissionUtils.canDeleteLead(owner, lead(byName: 'X')), isFalse);
      expect(PermissionUtils.canDeleteLead(owner, lead()), isFalse);
      expect(
        PermissionUtils.canDeleteLead(
          u('branch_sales', id: ''),
          lead(byId: ''),
        ),
        isFalse,
      );
    });

    test('admin deletes any lead; viewer/management only own', () {
      expect(
        PermissionUtils.canDeleteLead(u('admin'), lead(byId: 'other')),
        isTrue,
      );
      expect(
        PermissionUtils.canDeleteLead(u('management'), lead(byId: 'other')),
        isFalse,
      );
      expect(
        PermissionUtils.canDeleteLead(u('viewer'), lead(byId: 'other')),
        isFalse,
      );
    });

    test('LeadModel tolerates missing created_by', () {
      expect(lead().capturedByUserId, isNull);
      expect(lead(byId: 'abc').capturedByUserId, 'abc');
    });
  });
}
