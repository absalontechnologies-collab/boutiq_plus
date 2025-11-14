// Conditional import: use the sqflite IO implementation on native platforms,
// and the web implementation when running in the browser.
export 'database_service_io.dart'
    if (dart.library.html) 'database_service_web.dart';
