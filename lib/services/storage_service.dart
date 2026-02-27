import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/note.dart';

class StorageService {
  static const String _key = 'smart_notes_data';

  // Đọc dữ liệu từ thiết bị (Bước 1)
  static Future<List<Note>> loadNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final String? notesJson = prefs.getString(_key);

    if (notesJson == null) return []; // Nếu chưa có dữ liệu

    final List<dynamic> decodedList = jsonDecode(notesJson);
    return decodedList.map((item) => Note.fromJson(item)).toList();
  }

  // Ghi dữ liệu xuống thiết bị
  static Future<void> saveNotes(List<Note> notes) async {
    final prefs = await SharedPreferences.getInstance();
    final String encodedData = jsonEncode(notes.map((n) => n.toJson()).toList());
    await prefs.setString(_key, encodedData);
  }
}