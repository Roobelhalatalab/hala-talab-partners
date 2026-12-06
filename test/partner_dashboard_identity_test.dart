import 'package:flutter_test/flutter_test.dart';
import 'package:hala_talab_partners/services/session_role_policy.dart';

void main() {
  bool matches({String? current = 'a', String? profile = 'a',
      String? role = 'business', String? profileRole = 'business'}) =>
    partnerDashboardIdentityMatches(expectedUserId: 'a', currentUserId: current,
      profileUserId: profile, verifiedRole: role, profileRole: profileRole);

  test('verified store and driver may enter their own dashboard', () {
    expect(matches(), isTrue);
    expect(matches(role: 'driver', profileRole: 'driver'), isTrue);
  });
  test('different, missing and unknown roles must retry', () {
    expect(matches(profileRole: 'driver'), isFalse);
    expect(matches(role: null), isFalse);
    expect(matches(role: 'unknown', profileRole: 'unknown'), isFalse);
    expect(matches(role: 'customer', profileRole: 'customer'), isFalse);
  });
  test('changed or missing identity must not open the dashboard', () {
    expect(matches(current: 'b'), isFalse);
    expect(matches(current: null), isFalse);
    expect(matches(profile: 'b'), isFalse);
    expect(matches(profile: null), isFalse);
  });
}
