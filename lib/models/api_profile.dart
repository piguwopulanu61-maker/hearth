import 'dart:convert';
import 'package:uuid/uuid.dart';

class ApiProfile {
  final String id;
  String name;
  String apiFormat;    // anthropic, openai, google
  String baseUrl;
  String apiPath;
  String modelName;
  String apiKey;       // stored separately via secure storage

  ApiProfile({
    String? id,
    required this.name,
    this.apiFormat = 'anthropic',
    this.baseUrl = '',
    this.apiPath = '',
    this.modelName = '',
    this.apiKey = '',
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'apiFormat': apiFormat,
    'baseUrl': baseUrl,
    'apiPath': apiPath,
    'modelName': modelName,
    // apiKey is stored separately for security
  };

  factory ApiProfile.fromJson(Map<String, dynamic> json) => ApiProfile(
    id: json['id'],
    name: json['name'] ?? '',
    apiFormat: json['apiFormat'] ?? 'anthropic',
    baseUrl: json['baseUrl'] ?? '',
    apiPath: json['apiPath'] ?? '',
    modelName: json['modelName'] ?? '',
  );

  String serialize() => jsonEncode(toJson());
  static ApiProfile deserialize(String data) => ApiProfile.fromJson(jsonDecode(data));
}
