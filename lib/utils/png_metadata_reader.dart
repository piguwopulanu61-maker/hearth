import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import '../models/character_card.dart';

class PngMetadataReader {
  /// Extracts the 'chara' base64 encoded JSON string from a PNG file's tEXt chunk
  static Future<CharacterCard?> readCharacterCard(File file) async {
    try {
      final bytes = await file.readAsBytes();
      
      // PNG Signature check: 89 50 4E 47 0D 0A 1A 0A
      if (bytes.length < 8 ||
          bytes[0] != 0x89 ||
          bytes[1] != 0x50 ||
          bytes[2] != 0x4E ||
          bytes[3] != 0x47 ||
          bytes[4] != 0x0D ||
          bytes[5] != 0x0A ||
          bytes[6] != 0x1A ||
          bytes[7] != 0x0A) {
        throw Exception('Not a valid PNG file');
      }

      int offset = 8;
      
      while (offset < bytes.length) {
        // Read chunk length (4 bytes)
        if (offset + 4 > bytes.length) break;
        final length = ByteData.view(bytes.buffer, offset, 4).getUint32(0, Endian.big);
        offset += 4;
        
        // Read chunk type (4 bytes)
        if (offset + 4 > bytes.length) break;
        final type = String.fromCharCodes(bytes.sublist(offset, offset + 4));
        offset += 4;
        
        // Read chunk data
        if (offset + length > bytes.length) break;
        final data = bytes.sublist(offset, offset + length);
        offset += length;
        
        // Skip CRC (4 bytes)
        offset += 4;

        if (type == 'tEXt') {
          // Find the null byte separator
          final nullIdx = data.indexOf(0);
          if (nullIdx != -1) {
            final keyword = String.fromCharCodes(data.sublist(0, nullIdx));
            if (keyword == 'chara') {
              final textData = String.fromCharCodes(data.sublist(nullIdx + 1));
              
              // Base64 decode the textData
              try {
                final decodedBytes = base64Decode(textData);
                final jsonStr = utf8.decode(decodedBytes);
                final Map<String, dynamic> jsonMap = jsonDecode(jsonStr);
                
                // Construct and return CharacterCard
                return CharacterCard.fromJson(jsonMap);
              } catch (e) {
                print('Failed to decode chara data: $e');
              }
            }
          }
        }
        
        // Stop at IEND
        if (type == 'IEND') break;
      }
      
      return null;
    } catch (e) {
      print('Error parsing PNG metadata: $e');
      return null;
    }
  }
}
