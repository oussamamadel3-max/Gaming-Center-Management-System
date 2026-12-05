import '../../../config/gaming_center_endpoints.dart';
import '../../../core/errors/result/result.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/idempotency_key.dart';
import '../../../core/network/paged_list.dart';

class AccountListItem {
  const AccountListItem({
    required this.userId,
    required this.userName,
    required this.email,
    this.subscriptionEndUtc,
  });

  final String userId;
  final String userName;
  final String email;
  final DateTime? subscriptionEndUtc;

  factory AccountListItem.fromJson(Map<String, dynamic> json) {
    return AccountListItem(
      userId: (json['userId'] as String?) ?? '',
      userName: (json['userName'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      subscriptionEndUtc: _date(json['subscriptionEndUtc']),
    );
  }
}

class AccountDetail {
  const AccountDetail({
    required this.userId,
    required this.userName,
    required this.email,
    required this.createdAtUtc,
    required this.isActive,
    this.subscriptionStartUtc,
    this.subscriptionEndUtc,
    this.ifMatch = 'null',
  });

  final String userId;
  final String userName;
  final String email;
  final DateTime? createdAtUtc;
  final DateTime? subscriptionStartUtc;
  final DateTime? subscriptionEndUtc;
  final bool isActive;

  /// Exact `If-Match` value. `null` means the center has never been updated.
  final String ifMatch;

  factory AccountDetail.fromJson(Map<String, dynamic> json) {
    return AccountDetail(
      userId: (json['userId'] as String?) ?? '',
      userName: (json['userName'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      createdAtUtc: _date(json['createdAtUtc']),
      subscriptionStartUtc: _date(json['subscriptionStartUtc']),
      subscriptionEndUtc: _date(json['subscriptionEndUtc']),
      isActive: (json['isActive'] as bool?) ?? false,
      ifMatch: json['updatedAt'] == null ? 'null' : json['updatedAt'].toString(),
    );
  }
}

DateTime? _date(Object? raw) {
  if (raw is! String || raw.isEmpty) return null;
  return DateTime.tryParse(raw)?.toUtc();
}

class AccountsRemoteDataSource extends ApiClient {
  AccountsRemoteDataSource(super.dio);

  Future<Result<PagedList<AccountListItem>>> list({int page = 1, int pageSize = 20}) {
    return get<PagedList<AccountListItem>>(
      GamingCenterEndpoints.accounts,
      queryParameters: {'page': page, 'pageSize': pageSize},
      parser: (json) => PagedList.parse(json, AccountListItem.fromJson),
    );
  }

  Future<Result<AccountDetail>> getById(String userId) {
    return get<AccountDetail>(
      GamingCenterEndpoints.account(userId),
      parser: (json) =>
          AccountDetail.fromJson((json as Map).cast<String, dynamic>()),
    );
  }

  Future<Result<AccountDetail>> create({
    required String userName,
    required String password,
    required String email,
  }) {
    return post<AccountDetail>(
      GamingCenterEndpoints.accounts,
      data: {
        'userName': userName,
        'password': password,
        'email': email,
      },
      headers: idempotencyHeaders(),
      parser: (json) =>
          AccountDetail.fromJson((json as Map).cast<String, dynamic>()),
    );
  }

  Future<Result<AccountDetail>> setActive(
    String userId, {
    required bool active,
    required String ifMatch,
  }) {
    return post<AccountDetail>(
      active
          ? GamingCenterEndpoints.accountEnable(userId)
          : GamingCenterEndpoints.accountDisable(userId),
      headers: {'If-Match': ifMatch},
      parser: (json) =>
          AccountDetail.fromJson((json as Map).cast<String, dynamic>()),
    );
  }

  Future<Result<AccountDetail>> setSubscription({
    required String userId,
    required DateTime startUtc,
    required DateTime endUtc,
    required String ifMatch,
  }) {
    return put<AccountDetail>(
      GamingCenterEndpoints.accountSubscription(userId),
      headers: {'If-Match': ifMatch},
      data: {
        'subscriptionStartUtc': startUtc.toUtc().toIso8601String(),
        'subscriptionEndUtc': endUtc.toUtc().toIso8601String(),
      },
      parser: (json) =>
          AccountDetail.fromJson((json as Map).cast<String, dynamic>()),
    );
  }
}
