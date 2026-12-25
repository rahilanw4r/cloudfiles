import 'dart:convert';
import 'dart:typed_data';

import 'tdlib_transport.dart';

/// Prefix for CloudFiles vault recovery key backups stored in the user's own
/// Telegram Saved Messages chat.
const String savedMessagesKeyPrefix = 'cloudfiles-key-v1:';

/// Resolves the signed-in user's Saved Messages chat ID via `getMe` +
/// `createPrivateChat`. Returns null if TDLib does not respond or fails.
Future<int?> openSavedMessagesChatId(UpdateRouter router) async {
  try {
    final me = await router.sendRequest({'@type': 'getMe'});
    final userId = me['id'];
    if (userId is! int || userId <= 0) return null;
    final chat = await router.sendRequest({
      '@type': 'createPrivateChat',
      'user_id': userId,
      'force': true,
    });
    final chatId = chat['id'];
    return chatId is int ? chatId : userId;
  } on Object {
    return null;
  }
}

/// Encodes a 32-byte master key as a Saved Messages recovery line.
String encodeSavedMessagesKey(List<int> masterKey) {
  if (masterKey.length != 32) {
    throw ArgumentError.value(masterKey.length, 'masterKey');
  }
  return '$savedMessagesKeyPrefix${base64UrlEncode(masterKey)}';
}

/// Decodes a Saved Messages recovery line back into a 32-byte master key,
/// or returns null if the text is not a valid CloudFiles key backup.
Uint8List? decodeSavedMessagesKey(String text) {
  final trimmed = text.trim();
  if (!trimmed.startsWith(savedMessagesKeyPrefix)) return null;
  final encoded = trimmed.substring(savedMessagesKeyPrefix.length).trim();
  if (encoded.isEmpty) return null;
  try {
    final bytes = base64Url.decode(encoded);
    if (bytes.length != 32) return null;
    return Uint8List.fromList(bytes);
  } on Object {
    return null;
  }
}

String? _extractMessageText(Map<String, dynamic> message) {
  final content = message['content'];
  if (content is! Map) return null;
  if (content['@type'] != 'messageText') return null;
  final textObj = content['text'];
  if (textObj is! Map) return null;
  final text = textObj['text'];
  return text is String ? text : null;
}

/// Reads the newest valid CloudFiles recovery key from the user's Telegram
/// Saved Messages chat, or returns null when none exists.
Future<Uint8List?> readMasterKeyFromSavedMessages(UpdateRouter router) async {
  final chatId = await openSavedMessagesChatId(router);
  if (chatId == null) return null;
  try {
    final history = await router.sendRequest({
      '@type': 'getChatHistory',
      'chat_id': chatId,
      'from_message_id': 0,
      'offset': 0,
      'limit': 100,
      'only_local': false,
    });
    final messages = history['messages'];
    if (messages is! List) return null;
    for (final raw in messages) {
      if (raw is! Map<String, dynamic>) continue;
      final text = _extractMessageText(raw);
      if (text == null) continue;
      final key = decodeSavedMessagesKey(text);
      if (key != null) return key;
    }
    return null;
  } on Object {
    return null;
  }
}

/// Stores a recovery copy of [masterKey] in the user's Telegram Saved Messages
/// chat after deleting any older CloudFiles key backup messages.
Future<bool> saveMasterKeyToSavedMessages(
  UpdateRouter router,
  List<int> masterKey,
) async {
  final chatId = await openSavedMessagesChatId(router);
  if (chatId == null) return false;
  try {
    await deleteMasterKeyFromSavedMessages(router, chatIdOverride: chatId);
    final payload = encodeSavedMessagesKey(masterKey);
    await router.sendRequest({
      '@type': 'sendMessage',
      'chat_id': chatId,
      'input_message_content': {
        '@type': 'inputMessageText',
        'text': {
          '@type': 'formattedText',
          'text': payload,
        },
        'clear_draft': true,
      },
    });
    return true;
  } on Object {
    return false;
  }
}

/// Deletes all CloudFiles recovery key messages from Telegram Saved Messages.
Future<int> deleteMasterKeyFromSavedMessages(
  UpdateRouter router, {
  int? chatIdOverride,
}) async {
  final chatId = chatIdOverride ?? await openSavedMessagesChatId(router);
  if (chatId == null) return 0;
  try {
    final history = await router.sendRequest({
      '@type': 'getChatHistory',
      'chat_id': chatId,
      'from_message_id': 0,
      'offset': 0,
      'limit': 100,
      'only_local': false,
    });
    final messages = history['messages'];
    if (messages is! List) return 0;
    final ids = <int>[];
    for (final raw in messages) {
      if (raw is! Map<String, dynamic>) continue;
      final text = _extractMessageText(raw);
      if (text == null) continue;
      if (decodeSavedMessagesKey(text) == null) continue;
      final id = raw['id'];
      if (id is int) ids.add(id);
    }
    if (ids.isEmpty) return 0;
    await router.sendRequest({
      '@type': 'deleteMessages',
      'chat_id': chatId,
      'message_ids': ids,
      'revoke': true,
    });
    return ids.length;
  } on Object {
    return 0;
  }
}
