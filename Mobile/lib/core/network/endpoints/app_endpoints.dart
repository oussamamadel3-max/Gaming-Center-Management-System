import 'endpoint_path.dart';

/// Auth REST paths. Defaults: [DefaultAuthPaths]. Config: [AuthEndpoints].
abstract interface class AuthEndpointsContract {
  String get login;
  String get refresh;
  String get logout;
  String get me;
}

/// Standard CRUD-style paths for a resource collection.
abstract interface class ResourceEndpointsContract {
  /// GET list / POST create.
  String get collection;

  /// GET/PUT/PATCH/DELETE single item — template contains `:id`.
  String get resource;

  String byId(String id);
}

/// Courses module (list, CRUD, close).
abstract interface class CoursesEndpointsContract extends ResourceEndpointsContract {
  String close(String id);
}

/// Attendance paths scoped under a course id.
abstract interface class AttendanceEndpointsContract {
  String upload(String courseId);
  String fetch(String courseId);
  String submit(String courseId);
}

/// Training centers module.
abstract interface class TrainingCentersEndpointsContract
    extends ResourceEndpointsContract {}

/// GIS / map layer paths.
abstract interface class GisEndpointsContract {
  String get layers;
  String get features;
}

/// Reports module.
abstract interface class ReportsEndpointsContract {
  String get list;
  String exportReport(String reportId);
}

/// Administration module.
abstract interface class AdminEndpointsContract {
  String get dashboard;
  String get users;
}

/// Mixin for host `AppEndpoints` classes that use `:id` templates.
mixin ResourceEndpointsMixin implements ResourceEndpointsContract {
  @override
  String byId(String id) => EndpointPath.withParams(resource, id: id);
}
