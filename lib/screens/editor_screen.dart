import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:signature/signature.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:intl/intl.dart'; // Thư viện để format ngày tháng
import '../models/note.dart';
import '../services/storage_service.dart';

class EditorScreen extends StatefulWidget {
  final Note? note;
  const EditorScreen({super.key, this.note});

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  late String _noteId;

  List<String> _imagePaths = [];
  List<String> _videoPaths = [];
  String? _drawingPath;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note?.title ?? '');
    _contentController = TextEditingController(text: widget.note?.content ?? '');
    _noteId = widget.note?.id ?? DateTime.now().millisecondsSinceEpoch.toString();

    _imagePaths = List.from(widget.note?.imagePaths ?? []);
    _videoPaths = List.from(widget.note?.videoPaths ?? []);
    _drawingPath = widget.note?.drawingPath;

    // Lắng nghe sự thay đổi của nội dung để cập nhật số ký tự (Real-time)
    _contentController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _autoSave() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty && content.isEmpty && _imagePaths.isEmpty && _videoPaths.isEmpty && _drawingPath == null) return;

    final newNote = Note(
      id: _noteId,
      title: title,
      content: content,
      updatedAt: DateTime.now(),
      imagePaths: _imagePaths,
      videoPaths: _videoPaths,
      drawingPath: _drawingPath,
    );

    final notes = await StorageService.loadNotes();
    final index = notes.indexWhere((n) => n.id == _noteId);

    if (index >= 0) {
      notes[index] = newNote;
    } else {
      notes.insert(0, newNote);
    }
    await StorageService.saveNotes(notes);
  }

  Future<void> _pickMedia(bool isVideo) async {
    final picker = ImagePicker();
    if (isVideo) {
      final file = await picker.pickVideo(source: ImageSource.gallery);
      if (file != null) setState(() => _videoPaths.add(file.path));
    } else {
      final file = await picker.pickImage(source: ImageSource.gallery);
      if (file != null) setState(() => _imagePaths.add(file.path));
    }
  }

  void _openDrawingBoard() {
    Color selectedColor = const Color(0xFF1C1C1E); // Đen nhám

    SignatureController sigController = SignatureController(
      penStrokeWidth: 4,
      penColor: selectedColor,
      exportBackgroundColor: Colors.transparent,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
          builder: (context, setModalState) {
            return SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.88,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy', style: TextStyle(color: Colors.black54, fontSize: 16))),
                        const Text('Bảng vẽ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Colors.black87)),
                        FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1C1C1E), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                          onPressed: () async {
                            if (sigController.isNotEmpty) {
                              final bytes = await sigController.toPngBytes();
                              if (bytes != null) {
                                final dir = await getApplicationDocumentsDirectory();
                                final file = File('${dir.path}/draw_${DateTime.now().millisecondsSinceEpoch}.png');
                                await file.writeAsBytes(bytes);
                                setState(() => _drawingPath = file.path);
                              }
                            }
                            if (ctx.mounted) Navigator.pop(ctx);
                          },
                          child: const Text('Lưu', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                    child: Row(
                      children: [
                        const Text('Màu nét bút:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                        const SizedBox(width: 16),
                        GestureDetector(
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (BuildContext dialogContext) {
                                Color tempColor = selectedColor;
                                return AlertDialog(
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                                  title: const Text('Chọn màu', style: TextStyle(fontWeight: FontWeight.bold)),
                                  content: SingleChildScrollView(
                                    child: ColorPicker(
                                      pickerColor: selectedColor,
                                      onColorChanged: (Color color) => tempColor = color,
                                      enableAlpha: false,
                                      displayThumbColor: true,
                                      pickerAreaHeightPercent: 0.8,
                                    ),
                                  ),
                                  actions: <Widget>[
                                    FilledButton(
                                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1C1C1E)),
                                      child: const Text('Xong', style: TextStyle(fontWeight: FontWeight.bold)),
                                      onPressed: () {
                                        setModalState(() {
                                          selectedColor = tempColor;
                                          final currentPoints = sigController.points;
                                          sigController.dispose();
                                          sigController = SignatureController(
                                            points: currentPoints,
                                            penColor: selectedColor,
                                            penStrokeWidth: 4,
                                            exportBackgroundColor: Colors.transparent,
                                          );
                                        });
                                        Navigator.of(dialogContext).pop();
                                      },
                                    ),
                                  ],
                                );
                              },
                            );
                          },
                          child: Container(
                            width: 44, height: 44,
                            decoration: BoxDecoration(
                              color: selectedColor,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.grey.shade200, width: 3),
                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8, spreadRadius: 1)],
                            ),
                            child: const Icon(Icons.colorize_rounded, color: Colors.white, size: 20),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8F9FA),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.grey.shade300, width: 1.5),
                      ),
                      clipBehavior: Clip.hardEdge,
                      child: Signature(controller: sigController, backgroundColor: Colors.transparent),
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.only(bottom: 32, top: 8),
                    child: IconButton.filledTonal(
                      iconSize: 28,
                      padding: const EdgeInsets.all(16),
                      style: IconButton.styleFrom(backgroundColor: const Color(0xFFFDE6E4), foregroundColor: Colors.redAccent),
                      onPressed: () => sigController.clear(),
                      icon: const Icon(Icons.delete_sweep_rounded),
                      tooltip: 'Xóa bảng vẽ',
                    ),
                  ),
                ],
              ),
            );
          }
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        await _autoSave();
        if (context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface, // ĐÃ SỬA: GIỮ NGUYÊN NỀN MẶC ĐỊNH
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.surface,
          scrolledUnderElevation: 0,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black87),
            onPressed: () => Navigator.maybePop(context),
          ),
        ),

        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. TIÊU ĐỀ
              TextField(
                controller: _titleController,
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Color(0xFF1C1C1E), letterSpacing: -0.5),
                decoration: InputDecoration(hintText: 'Tiêu đề...', border: InputBorder.none, hintStyle: TextStyle(color: Colors.black.withOpacity(0.8))),
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
              ),

              // 2. THÊM NGÀY GIỜ VÀ KÝ TỰ (GIỐNG ẢNH MẪU)
              Text(
                '${DateFormat('dd/M HH:mm').format(widget.note?.updatedAt ?? DateTime.now())}  |  ${_contentController.text.length} ký tự',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 20),

              // 3. HIỂN THỊ MEDIA
              if (_drawingPath != null)
                _buildLargeMediaPreview(File(_drawingPath!), Icons.draw_rounded, () => setState(() => _drawingPath = null), isDrawing: true),
              ..._imagePaths.map((path) => _buildLargeMediaPreview(File(path), Icons.image_rounded, () => setState(() => _imagePaths.remove(path)))),
              ..._videoPaths.map((path) => _buildLargeMediaPreview(null, Icons.play_circle_fill_rounded, () => setState(() => _videoPaths.remove(path)), isVideo: true)),

              if (_imagePaths.isNotEmpty || _videoPaths.isNotEmpty || _drawingPath != null)
                const SizedBox(height: 8),

              // 4. NỘI DUNG
              TextField(
                controller: _contentController,
                style: const TextStyle(fontSize: 17, height: 1.7, color: Colors.black87),
                decoration: InputDecoration(hintText: 'Bắt đầu gõ nội dung...', border: InputBorder.none, hintStyle: TextStyle(color: Colors.black.withOpacity(0.4))),
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
              ),
            ],
          ),
        ),

        // Toolbar nổi
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(40),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 24, offset: const Offset(0, 8)),
              BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 4, offset: const Offset(0, 2))
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildToolButton(Icons.image_rounded, const Color(0xFF3B82F6), () => _pickMedia(false)),
              Container(width: 1.5, height: 20, color: Colors.grey.shade200, margin: const EdgeInsets.symmetric(horizontal: 12)),
              _buildToolButton(Icons.videocam_rounded, const Color(0xFFEF4444), () => _pickMedia(true)),
              Container(width: 1.5, height: 20, color: Colors.grey.shade200, margin: const EdgeInsets.symmetric(horizontal: 12)),
              _buildToolButton(Icons.draw_rounded, const Color(0xFF8B5CF6), _openDrawingBoard),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToolButton(IconData icon, Color color, VoidCallback onPressed) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(30),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Icon(icon, color: color, size: 28),
      ),
    );
  }

  Widget _buildLargeMediaPreview(File? file, IconData icon, VoidCallback onRemove, {bool isVideo = false, bool isDrawing = false}) {
    return Stack(
      children: [
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 180, maxHeight: 400),
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: isDrawing ? Colors.white : Colors.black12,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.black.withOpacity(0.05), width: 1.5),
            image: file != null && !isVideo
                ? DecorationImage(image: FileImage(file), fit: isDrawing ? BoxFit.contain : BoxFit.cover)
                : null,
          ),
          child: isVideo ? Center(child: Icon(icon, color: Colors.white, size: 64)) : null,
        ),

        Positioned(
          top: 12, right: 12,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close_rounded, size: 18, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}