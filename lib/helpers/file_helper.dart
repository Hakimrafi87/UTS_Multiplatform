import 'dart:convert';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/note.dart';

class FileHelper {
  static const String _notesKey = 'notes_data';
  static const String _imageKeyPrefix = 'note_image_';
  static const int _maxImagesPerNote = 3;

  // Save note data
  static Future<void> saveNote(Note note) async {
    final prefs = await SharedPreferences.getInstance();
    final notes = await loadAllNotes();

    // Remove existing note with same id if exists
    notes.removeWhere((n) => n.id == note.id);
    notes.add(note);

    // Sort by lastModified descending
    notes.sort((a, b) => b.lastModified.compareTo(a.lastModified));

    final notesJson = notes.map((n) => n.toJson()).toList();
    await prefs.setString(_notesKey, jsonEncode(notesJson));
  }

  // Load note by ID
  static Future<Note?> loadNote(String noteId) async {
    try {
      final notes = await loadAllNotes();
      for (final note in notes) {
        if (note.id == noteId) return note;
      }
      return null;
    } catch (e) {
      print('Error loading note: $e');
      return null;
    }
  }

  // Load all notes
  static Future<List<Note>> loadAllNotes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final notesString = prefs.getString(_notesKey);

      if (notesString == null || notesString.isEmpty) {
        return [];
      }

      final List<dynamic> notesJson = jsonDecode(notesString);
      final notes = notesJson
          .map((json) => Note.fromJson(json as Map<String, dynamic>))
          .toList();

      notes.sort((a, b) => b.lastModified.compareTo(a.lastModified));
      return notes;
    } catch (e) {
      print('Error loading all notes: $e');
      return [];
    }
  }

  // Save image for a note at specific index based on source path
  static Future<bool> saveNoteImage(
    String noteId,
    int index,
    String sourcePath,
  ) async {
    try {
      if (index < 1 || index > _maxImagesPerNote) {
        throw Exception('Image index must be between 1 and $_maxImagesPerNote');
      }

      // Read image bytes from the source path
      final xFile = XFile(sourcePath);
      final Uint8List imageBytes = await xFile.readAsBytes();

      final prefs = await SharedPreferences.getInstance();
      final key = '${_imageKeyPrefix}${noteId}_$index';
      final base64Image = base64Encode(imageBytes);
      await prefs.setString(key, base64Image);

      // Update note's imageCount
      final note = await loadNote(noteId);
      if (note != null) {
        final maxIndex = _getMaxImageIndex(note.imageCount, index);
        await saveNote(note.copyWith(imageCount: maxIndex));
      }

      return true;
    } catch (e) {
      print('Error saving note image: $e');
      return false;
    }
  }

  // Get the maximum image index based on current and new index
  static int _getMaxImageIndex(int currentCount, int newIndex) {
    return newIndex > currentCount ? newIndex : currentCount;
  }

  // Delete image at specific index
  static Future<bool> deleteNoteImage(String noteId, int index) async {
    try {
      if (index < 1 || index > _maxImagesPerNote) {
        throw Exception('Image index must be between 1 and $_maxImagesPerNote');
      }

      final prefs = await SharedPreferences.getInstance();
      final key = '${_imageKeyPrefix}${noteId}_$index';
      await prefs.remove(key);

      // Update note's imageCount
      final note = await loadNote(noteId);
      if (note != null) {
        // Recalculate imageCount
        int newCount = 0;
        for (int i = 1; i <= _maxImagesPerNote; i++) {
          final checkKey = '${_imageKeyPrefix}${noteId}_$i';
          if (prefs.getString(checkKey) != null) {
            newCount = i;
          }
        }
        await saveNote(note.copyWith(imageCount: newCount));
      }

      return true;
    } catch (e) {
      print('Error deleting note image: $e');
      return false;
    }
  }

  // Get image bytes at specific index
  static Future<Uint8List?> getNoteImageBytes(String noteId, int index) async {
    try {
      if (index < 1 || index > _maxImagesPerNote) {
        return null;
      }

      final prefs = await SharedPreferences.getInstance();
      final key = '${_imageKeyPrefix}${noteId}_$index';
      final base64Image = prefs.getString(key);

      if (base64Image != null && base64Image.isNotEmpty) {
        return base64Decode(base64Image);
      }

      return null;
    } catch (e) {
      print('Error getting note image: $e');
      return null;
    }
  }

  // Get list of available image indices for a note
  static Future<List<int>> getNoteImageIndices(String noteId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final indices = <int>[];

      for (int i = 1; i <= _maxImagesPerNote; i++) {
        final key = '${_imageKeyPrefix}${noteId}_$i';
        if (prefs.getString(key) != null) {
          indices.add(i);
        }
      }

      return indices;
    } catch (e) {
      print('Error getting note image indices: $e');
      return [];
    }
  }

  // Check if image slot is available
  static Future<bool> isImageSlotAvailable(String noteId, int index) async {
    try {
      if (index < 1 || index > _maxImagesPerNote) {
        return false;
      }

      final prefs = await SharedPreferences.getInstance();
      final key = '${_imageKeyPrefix}${noteId}_$index';
      return prefs.getString(key) == null;
    } catch (e) {
      print('Error checking image slot: $e');
      return false;
    }
  }

  // Get max images per note constant
  static int get maxImagesPerNote => _maxImagesPerNote;

  // Delete entire note including all images
  static Future<bool> deleteNote(String noteId) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Delete all images
      for (int i = 1; i <= _maxImagesPerNote; i++) {
        final key = '${_imageKeyPrefix}${noteId}_$i';
        await prefs.remove(key);
      }

      // Remove note from notes list
      final notes = await loadAllNotes();
      notes.removeWhere((n) => n.id == noteId);

      final notesJson = notes.map((n) => n.toJson()).toList();
      await prefs.setString(_notesKey, jsonEncode(notesJson));

      return true;
    } catch (e) {
      print('Error deleting note: $e');
      return false;
    }
  }
}
