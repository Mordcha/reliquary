import 'json.dart';

/// One field on [AnkiCurrentCard.fields].
class AnkiField {
  const AnkiField({required this.value, required this.order});

  final String value;
  final int order;

  factory AnkiField.fromJson(Map<String, Object?> json, String context) {
    return AnkiField(
      value: jsonString(json['value'], '$context.value'),
      order: jsonInt(json['order'], '$context.order'),
    );
  }
}

/// `guiCurrentCard` result. [question]/[answer] are Anki HTML — do not log.
class AnkiCurrentCard {
  const AnkiCurrentCard({
    required this.cardId,
    required this.question,
    required this.answer,
    required this.deckName,
    required this.modelName,
    required this.fieldOrder,
    required this.fields,
    required this.buttons,
    this.template,
    this.nextReviews,
    this.css,
  });

  final int cardId;
  final String question;
  final String answer;
  final String deckName;
  final String modelName;
  final int fieldOrder;
  final Map<String, AnkiField> fields;

  /// Ease buttons Anki is showing (3 or 4). Values are 1–4.
  final List<int> buttons;
  final String? template;

  /// Present when the answer side is showing.
  final List<String>? nextReviews;
  final String? css;

  bool get hasFourButtons => buttons.length >= 4;

  factory AnkiCurrentCard.fromJson(Map<String, Object?> json) {
    final rawFields = json['fields'];
    final fields = <String, AnkiField>{};
    if (rawFields != null) {
      final map = jsonObject(rawFields, 'guiCurrentCard.fields');
      for (final entry in map.entries) {
        fields[entry.key] = AnkiField.fromJson(
          jsonObject(entry.value, 'guiCurrentCard.fields.${entry.key}'),
          'guiCurrentCard.fields.${entry.key}',
        );
      }
    }

    List<String>? nextReviews;
    final rawNext = json['nextReviews'];
    if (rawNext != null) {
      nextReviews = jsonStringList(rawNext, 'guiCurrentCard.nextReviews');
    }

    return AnkiCurrentCard(
      cardId: jsonInt(json['cardId'], 'guiCurrentCard.cardId'),
      question: jsonString(json['question'], 'guiCurrentCard.question'),
      answer: jsonString(json['answer'], 'guiCurrentCard.answer'),
      deckName: jsonString(json['deckName'], 'guiCurrentCard.deckName'),
      modelName: jsonString(json['modelName'], 'guiCurrentCard.modelName'),
      fieldOrder: jsonInt(json['fieldOrder'], 'guiCurrentCard.fieldOrder'),
      fields: Map<String, AnkiField>.unmodifiable(fields),
      buttons: jsonIntList(json['buttons'], 'guiCurrentCard.buttons'),
      template: json['template'] == null
          ? null
          : jsonString(json['template'], 'guiCurrentCard.template'),
      nextReviews: nextReviews,
      css: json['css'] == null
          ? null
          : jsonString(json['css'], 'guiCurrentCard.css'),
    );
  }

  /// Safe for logs — omits HTML.
  @override
  String toString() =>
      'AnkiCurrentCard(cardId: $cardId, deckName: $deckName, '
      'modelName: $modelName, buttons: $buttons)';
}
