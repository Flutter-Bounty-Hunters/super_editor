import 'dart:convert';
import 'package:flutter/services.dart';

class RichSample {
  RichSample(this.data);
  final Map<String, dynamic> data;
  String get id => data['id'] as String;
  String get title => data['title'] as String;
  String get description => data['description'] as String;
  String get kind => data['kind'] as String;
  bool get hasPretextAdapter => kind == 'document' || id == 'wildchat-170';
  String get source => data['source'] as String;
  String get sourceCase => data['sourceCase'] as String;
  List<String> get features => List<String>.from(data['features'] as List);
  List<String> get adaptations =>
      List<String>.from(data['adaptations'] as List);
  List<Map<String, dynamic>> get messages => (data['messages'] as List? ?? [])
      .map((m) => Map<String, dynamic>.from(m as Map))
      .toList();
  static Future<List<RichSample>> load({AssetBundle? bundle}) async {
    final assets = bundle ?? rootBundle;
    final captured =
        jsonDecode(await assets.loadString('assets/samples/cases.json'))
            as List;
    final conversation = jsonDecode(
            await assets.loadString('assets/samples/chatgpt_conversation.json'))
        as Map;
    return [
      ...captured.map((r) => RichSample(Map<String, dynamic>.from(r as Map))),
      RichSample(Map<String, dynamic>.from(conversation)),
    ];
  }
}
