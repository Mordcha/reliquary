import 'exceptions.dart';

Map<String, Object?> jsonObject(Object? value, String context) {
  if (value is Map<String, Object?>) return value;
  if (value is Map<String, dynamic>) {
    return Map<String, Object?>.from(value);
  }
  throw AnkiConnectException(
    '$context: expected JSON object, got ${value.runtimeType}',
  );
}

int jsonInt(Object? value, String context) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  throw AnkiConnectException(
    '$context: expected int, got ${value.runtimeType}',
  );
}

bool jsonBool(Object? value, String context) {
  if (value is bool) return value;
  throw AnkiConnectException(
    '$context: expected bool, got ${value.runtimeType}',
  );
}

String jsonString(Object? value, String context) {
  if (value is String) return value;
  throw AnkiConnectException(
    '$context: expected string, got ${value.runtimeType}',
  );
}

List<Object?> jsonList(Object? value, String context) {
  if (value is List<Object?>) return value;
  if (value is List<dynamic>) return List<Object?>.from(value);
  throw AnkiConnectException(
    '$context: expected array, got ${value.runtimeType}',
  );
}

List<int> jsonIntList(Object? value, String context) {
  final list = jsonList(value, context);
  return [
    for (var i = 0; i < list.length; i++) jsonInt(list[i], '$context[$i]'),
  ];
}

List<String> jsonStringList(Object? value, String context) {
  final list = jsonList(value, context);
  return [
    for (var i = 0; i < list.length; i++) jsonString(list[i], '$context[$i]'),
  ];
}
