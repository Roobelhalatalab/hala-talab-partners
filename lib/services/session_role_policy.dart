// A missing/unknown role is not proof of a revoked or incompatible account.
enum SessionRoleDecision { allowed, incompatible, retry }

SessionRoleDecision sessionRoleDecision(String? role, Set<String> allowed) {
  final normalized = role?.trim().toLowerCase();
  if (allowed.contains(normalized)) return SessionRoleDecision.allowed;
  if (const {'customer', 'business', 'driver', 'admin'}.contains(normalized)) {
    return SessionRoleDecision.incompatible;
  }
  return SessionRoleDecision.retry;
}

/// Dashboard access requires the verified role and the same authenticated identity.
/// False means retry/block the dashboard, not sign out.
bool partnerDashboardIdentityMatches({
  required String expectedUserId,
  required String? currentUserId,
  required String? profileUserId,
  required String? verifiedRole,
  required String? profileRole,
}) =>
    expectedUserId.isNotEmpty &&
    expectedUserId == currentUserId &&
    expectedUserId == profileUserId &&
    const {'business', 'driver'}.contains(verifiedRole) &&
    verifiedRole == profileRole;
