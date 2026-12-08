// Keeps the downloaded-book cache on the phone under a size limit.
// On the web (admin site) there is nothing to manage.
export 'cache_service_stub.dart' if (dart.library.io) 'cache_service_io.dart';
