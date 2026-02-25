import '../models/message.dart';
import '../services/storage_service.dart';

/// Enum representing the different blocks that can be assembled into the final prompt.
enum PromptBlock {
  systemPrompt,
  personality,
  scenario,
  memoryBank,
  worldBook,
  exampleDialogue,
  chatHistory,
  authorsNote,
}

/// The result returned by the PromptBuilder containing the final system prompt 
/// and the list of messages to send to the API.
class PromptResult {
  final String systemPrompt;
  final List<Message> messages;

  PromptResult({
    required this.systemPrompt,
    required this.messages,
  });
}

class PromptBuilder {
  final StorageService _storage;

  PromptBuilder(this._storage);

  /// Assembles the prompt based on a basic hardcoded sequence for now.
  /// (Future iteration will use user-defined Prompt Preset orders and WorldBook).
  PromptResult buildPrompt({
    required List<Message> allMessages,
    required bool isAnthropicFormat,
  }) {
    final preset = _storage.getActivePromptPreset();
    List<String> systemPromptParts = [];
    
    // Always resolve chat history first, as it's the base of the messages array.
    final contextLimit = _storage.getContextLimit();
    List<Message> limitedMessages = allMessages.length <= contextLimit
        ? allMessages.toList()
        : allMessages.sublist(allMessages.length - contextLimit).toList();

    // Iterate through the block order defined by the preset
    for (var block in preset.blockOrder) {
      // Skip if the block is disabled in the preset
      if (preset.blockEnabled[block] != true) continue;

      switch (block) {
        case PromptBlock.systemPrompt:
          String sp = _storage.getSystemPrompt();
          final activeChar = _storage.getActiveCharacter();
          if (activeChar != null && activeChar.systemPrompt.isNotEmpty) {
            sp = activeChar.systemPrompt;
          }
          if (sp.isNotEmpty) {
            systemPromptParts.add(sp);
          }
          break;

        case PromptBlock.personality:
          final activeChar = _storage.getActiveCharacter();
          if (activeChar != null && activeChar.personality.isNotEmpty) {
            systemPromptParts.add('Character Personality:\n${activeChar.personality}');
          }
          break;

        case PromptBlock.scenario:
          final activeChar = _storage.getActiveCharacter();
          if (activeChar != null && activeChar.scenario.isNotEmpty) {
            systemPromptParts.add('Scenario:\n${activeChar.scenario}');
          }
          break;

        case PromptBlock.memoryBank:
          if (_storage.getMemoryEnabled()) {
            final activeChar = _storage.getActiveCharacter();
            if (activeChar != null) {
              final memories = _storage.loadAllMemories(characterId: activeChar.id);
              if (memories.isNotEmpty) {
                String memBlock = '<user_background_context>\n';
                memBlock += 'Here is a list of background facts and memories about the user collected from past interactions. Keep these in mind to personalize your responses:\n\n';
                for (var m in memories) {
                  memBlock += '- ${m.content}\n';
                }
                memBlock += '</user_background_context>';
                systemPromptParts.add(memBlock);
              }
            }
          }
          break;

        case PromptBlock.worldBook:
          final entries = _storage.loadAllWorldBookEntries();
          if (entries.isNotEmpty) {
            String wbBlock = '';
            
            // Collect the recent conversation context (e.g., last 3 messages) for keyword matching
            final numMessagesToScan = 3;
            final scanStartIndex = (limitedMessages.length - numMessagesToScan).clamp(0, limitedMessages.length);
            final recentContext = limitedMessages
                .sublist(scanStartIndex)
                .map((m) => m.content)
                .join(' ')
                .toLowerCase(); // Convert to lowercase for case-insensitive matching
            
            // Check each entry
            for (var entry in entries) {
              if (!entry.isEnabled) continue;
              
              bool isMatched = false;
              for (var keyword in entry.keywords) {
                if (keyword.trim().isEmpty) continue;
                
                // Simple case-insensitive substring match
                if (recentContext.contains(keyword.trim().toLowerCase())) {
                  isMatched = true;
                  break; // Found a match for this entry, no need to check other keywords
                }
              }
              
              if (isMatched) {
                wbBlock += '[Reference: ${entry.title}]\n${entry.content}\n\n';
              }
            }
            
            if (wbBlock.isNotEmpty) {
              systemPromptParts.add('Background Lore & World Details:\n$wbBlock');
            }
          }
          break;

        case PromptBlock.exampleDialogue:
          final activeChar = _storage.getActiveCharacter();
          if (activeChar != null && activeChar.mesExample.isNotEmpty) {
            systemPromptParts.add('Example Dialogue:\n${activeChar.mesExample}');
          }
          break;

        case PromptBlock.chatHistory:
          // Chat history is already loaded into limitedMessages.
          // If we need to truncate or format it specially later, it can be done here.
          break;

        case PromptBlock.authorsNote:
          final authorsNote = _storage.getAuthorsNote();
          if (authorsNote.isNotEmpty) {
            final depth = _storage.getAuthorsNoteDepth();
            final insertIndex = (limitedMessages.length - depth).clamp(0, limitedMessages.length);
            limitedMessages.insert(insertIndex, Message(
              id: 'authors_note',
              content: "[Author's Note: $authorsNote]",
              isUser: false,
              timestamp: DateTime.now(),
            ));
          }
          break;
      }
    }

    return PromptResult(
      // Join system prompt parts with double newlines
      systemPrompt: systemPromptParts.join('\n\n'),
      messages: limitedMessages,
    );
  }
}
