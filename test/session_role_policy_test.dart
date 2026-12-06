import 'package:flutter_test/flutter_test.dart';
import 'package:hala_talab_partners/services/session_role_policy.dart';

void main() {
  test('uncertain responses never authorize or reject a session', () {
    for (final role in [null, '', 'unknown', 'anonymous', 'unregistered', 'null']) {
      expect(sessionRoleDecision(role, {'customer'}), SessionRoleDecision.retry);
      expect(sessionRoleDecision(role, {'business', 'driver'}), SessionRoleDecision.retry);
    }
  });
  test('known roles are checked against the app role', () {
    expect(sessionRoleDecision(' CUSTOMER ', {'customer'}), SessionRoleDecision.allowed);
    expect(sessionRoleDecision('business', {'customer'}), SessionRoleDecision.incompatible);
    expect(sessionRoleDecision('driver', {'business', 'driver'}), SessionRoleDecision.allowed);
    expect(sessionRoleDecision('admin', {'business', 'driver'}), SessionRoleDecision.incompatible);
  });
}
