# Advanced Image Storage System - Complete Documentation

## Project Overview

A comprehensive Flutter notes application with advanced image storage supporting up to 3 photos per note with a seamless user interface.

---

## 1. Project Structure

```
lib/
├── main.dart                      # Entry point + Notes list screen
├── models/
│   └── note.dart                  # Note class with imageCount property
├── helpers/
│   └── file_helper.dart           # File and image management utilities
└── screens/
    └── note_editor_screen.dart    # Note editor with image interface
```

---

## 2. Note Model (models/note.dart)

### Properties:
- `id`: Unique identifier for the note
- `title`: Note title
- `content`: Note content
- `createdAt`: Creation timestamp
- `lastModified`: Last modification timestamp
- **`imageCount`**: Number of attached images (0 to 3)

### Key Methods:
```dart
// Serialize to JSON for storage
Map<String, dynamic> toJson()

// Deserialize from JSON
factory Note.fromJson(Map<String, dynamic> json)

// Create modified copy
Note copyWith({...})
```

---

## 3. FileHelper (helpers/file_helper.dart)

### Storage Structure:
```
Documents/
└── notes/
    └── {noteId}/
        ├── metadata.json       (note metadata)
        └── images/
            ├── image_1.jpg
            ├── image_2.jpg
            └── image_3.jpg
```

### Core Functions:

#### **Note Management:**
```dart
// Save note metadata
Future<void> saveNote(Note note)

// Load note by ID
Future<Note?> loadNote(String noteId)

// Load all notes (sorted by lastModified)
Future<List<Note>> loadAllNotes()
```

#### **Image Management:**
```dart
// Save image at specific index (1-3)
Future<bool> saveNoteImage(String noteId, int index, String sourcePath)

// Delete image at specific index
Future<bool> deleteNoteImage(String noteId, int index)

// Get image file object
Future<File?> getNoteImage(String noteId, int index)

// Get list of available image indices
Future<List<int>> getNoteImageIndices(String noteId)

// Check if image slot is available
Future<bool> isImageSlotAvailable(String noteId, int index)
```

#### **Note Deletion:**
```dart
// Delete entire note with all images
Future<bool> deleteNote(String noteId)
```

### Features:
✅ Support for up to 3 images per note
✅ Standard naming: image_1.jpg, image_2.jpg, image_3.jpg
✅ Automatic imageCount update on save/delete
✅ Independent image deletion without affecting others
✅ Safe file management with error handling

---

## 4. NoteEditorScreen (screens/note_editor_screen.dart)

### Features:

#### **Input Fields:**
- Title field with built-in validation
- Multi-line content editor

#### **Image Display:**
```dart
// Horizontal scrollable image list
- Horizontal scrolling through images
- Smooth navigation between photos
- Position indicator (e.g., 1/3)
```

#### **Image Management:**
```
┌─────────────────────────────────┐
│  Images (2/3)    [Add Image]    │
├─────────────────────────────────┤
│  [Image 1] [Image 2] [+]        │
│     ✕ #1/3   ✕ #2/3           │
└─────────────────────────────────┘
```

- ✅ "Add Image" button only visible when slots available
- ✅ Each image has delete button in top-right corner
- ✅ Index number displayed in bottom-left corner

#### **Functions:**
```dart
// Pick and save image from gallery
_pickAndSaveImage()

// Delete image with confirmation
_deleteImage(int index)

// Save note with all data
_saveNote()

// Delete entire note
_deleteNote()
```

---

## 5. NotesListScreen (main.dart)

### Features:
- ✅ Display all notes in a list
- ✅ Sort by lastModified (newest first)
- ✅ Show for each note:
  - Title
  - Content preview (max 2 lines)
  - Image count (e.g., 2/3)
  - Last modified time ("just now", "1 hour ago", etc.)

- ✅ Add new note button (+)

---

## 6. Workflow

### Creating a New Note:
```
1. Tap + button on main screen
2. Enter title and content
3. Optional: Add images (up to 3)
4. Tap "Save Note"
5. Appears in main list
```

### Editing Existing Note:
```
1. Tap note from list
2. Edit title/content
3. Add or delete images
4. Tap "Save Note"
```

### Managing Images:
```
Adding:
  - [Add Image] button works only if < 3 images
  - Images saved as: image_1.jpg, image_2.jpg, image_3.jpg
  
Deleting:
  - Each image has ✕ button in top corner
  - Deletion is independent (doesn't affect others)
  - Confirmation before deletion
```

---

## 7. Storage Format

### metadata.json Structure:
```json
{
  "id": "1234567890",
  "title": "My First Note",
  "content": "Note content here",
  "createdAt": "2026-04-27T10:30:00.000Z",
  "lastModified": "2026-04-27T14:45:00.000Z",
  "imageCount": 2
}
```

### Complete Storage Hierarchy:
```
Documents/
└── notes.json                    (notes index - optional)
└── notes/
    ├── 1704067200000/
    │   ├── metadata.json
    │   └── images/
    │       ├── image_1.jpg
    │       └── image_2.jpg
    └── 1704153600000/
        ├── metadata.json
        └── images/
            └── image_1.jpg
```

---

## 8. Required Dependencies

```yaml
dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8
  path_provider: ^2.1.5      # Access document directory
  image_picker: ^1.1.0       # Pick images from gallery
  flutter_image_compress: ^2.4.0  # Image compression (optional)
```

---

## 9. Design Highlights

### Security:
- ✅ Unique time-based identifiers
- ✅ Separate folders per note
- ✅ Safe JSON serialization with error handling

### Performance:
- ✅ Asynchronous image loading
- ✅ Efficient horizontal scrolling
- ✅ Optimized memory management with FutureBuilder

### User Experience:
- ✅ Arabic-compatible interface
- ✅ Clear confirmation and error messages
- ✅ Contextual button availability
- ✅ Image quota display

### Scalability:
- ✅ Easy to increase max images (change MAX_IMAGES_PER_NOTE)
- ✅ Customizable image formats
- ✅ Comprehensive exception handling

---

## 10. Usage Examples

### From Within App:
```dart
// Save new image
await FileHelper.saveNoteImage(noteId, 1, '/path/to/image.jpg');

// Get available images
List<int> indices = await FileHelper.getNoteImageIndices(noteId);

// Delete image
await FileHelper.deleteNoteImage(noteId, 2);

// Load note
Note? note = await FileHelper.loadNote(noteId);

// Load all notes
List<Note> allNotes = await FileHelper.loadAllNotes();
```

---

## 11. Implementation Checklist

- ✅ Note model with imageCount property
- ✅ FileHelper with saveNoteImage method
- ✅ FileHelper with deleteNoteImage method
- ✅ NoteEditorScreen with horizontal image display
- ✅ Image list scrollable in horizontal direction
- ✅ Add image button conditional (only when quota available)
- ✅ Delete image buttons with confirmation
- ✅ Standard image naming (image_1.jpg, etc.)
- ✅ Image quota display (e.g., 2/3)
- ✅ Save/delete note functionality
- ✅ Arabic language support
- ✅ Error handling and user feedback

---

## Summary

A complete, production-ready notes application featuring:
- **Robust Data Model** (Note class with imageCount)
- **Advanced File Management** (FileHelper with image operations)
- **Intuitive UI** (NoteEditorScreen with image management)
- **Smart Performance** (Efficient loading and memory management)

The system is ready for use and future enhancements.
