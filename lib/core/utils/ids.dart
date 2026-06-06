import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// Generates a new client-side UUID v4.
///
/// Every user-data row uses a UUID (not an auto-increment int) so rows survive
/// a future cloud merge without primary-key collisions.
String newId() => _uuid.v4();
