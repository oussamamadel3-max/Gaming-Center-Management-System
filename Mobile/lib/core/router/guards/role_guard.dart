import '../../config/app_core_config.dart';

/// Applies [AppCoreConfig.roleAllows] when provided. Public routes stay open.
bool roleGuardAllows({
  required String? roleCode,
  required String path,
  required RoleAccessCallback? allows,
}) {
  if (allows == null) return true;
  return allows(roleCode, path);
}
