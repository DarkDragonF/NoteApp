import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:intl/intl.dart';
import '../models/note.dart';
import '../services/storage_service.dart';
import 'editor_screen.dart';

// BẢNG MÀU PASTEL HIỆN ĐẠI (Aesthetic Colors)
final List<Color> noteColors = [
  const Color(0xFFFFFFFF), // Trắng tinh khiết
  const Color(0xFFFDE6E4), // Hồng Rose nhẹ
  const Color(0xFFFCEFD1), // Vàng Sand ấm
  const Color(0xFFF4F6D3), // Xanh Lemon
  const Color(0xFFE2F4E1), // Xanh Mint trong trẻo
  const Color(0xFFDDF3F5), // Xanh Ice Blue
  const Color(0xFFE2EAFB), // Xanh Lavender Blue
  const Color(0xFFF2E6FB), // Tím Lilac mềm mại
  const Color(0xFFFDE2EC), // Hồng Blush
  const Color(0xFFEEEEEE), // Xám Cloud Gray
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Note> _allNotes = [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final notes = await StorageService.loadNotes();
    notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    setState(() => _allNotes = notes);
  }

  Future<void> _navigateToEditor([Note? note]) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => EditorScreen(note: note)),
    );
    _loadData();
  }

  Future<void> _deleteNote(String id) async {
    final notes = _allNotes.where((n) => n.id != id).toList();
    await StorageService.saveNotes(notes);
    _loadData();
  }

  List<Note> get _filteredNotes {
    if (_searchQuery.isEmpty) return _allNotes;
    return _allNotes.where((n) => n.title.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Màu nền xám trắng siêu nhạt giúp các thẻ ghi chú nổi bật hơn
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Smart Note - Nguyễn Thái Anh - 2351160502', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18)),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        scrolledUnderElevation: 0, // Xóa vệt bóng mờ khi cuộn theo chuẩn M3
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SearchBar(
              hintText: 'Tìm kiếm ghi chú...',
              hintStyle: WidgetStateProperty.all(TextStyle(color: Colors.grey.shade400)),
              leading: Icon(Icons.search_rounded, color: Colors.grey.shade600),
              elevation: WidgetStateProperty.all(4),
              shadowColor: WidgetStateProperty.all(Colors.black.withOpacity(0.1)), // Đổ bóng siêu mượt
              backgroundColor: WidgetStateProperty.all(Colors.white),
              shape: WidgetStateProperty.all(RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
              padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 20, vertical: 4)),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),

          Expanded(
            child: _allNotes.isEmpty ? _buildEmptyState() : _buildMasonryGrid(),
          ),
        ],
      ),
      // Nút FAB Đen nhám hiện đại, sang trọng
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF1C1C1E), // Đen nhám Apple
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        onPressed: () => _navigateToEditor(),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Tạo mới', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20)]),
            child: Icon(Icons.edit_note_rounded, size: 64, color: Colors.grey.shade300),
          ),
          const SizedBox(height: 24),
          Text(
            'Chưa có ghi chú nào,\nhãy viết gì đó nhé!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.grey.shade500, fontWeight: FontWeight.w500, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildMasonryGrid() {
    return MasonryGridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      gridDelegate: const SliverSimpleGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      itemCount: _filteredNotes.length,
      itemBuilder: (context, index) {
        final note = _filteredNotes[index];
        return Dismissible(
          key: Key(note.id),
          direction: DismissDirection.horizontal,
          background: _buildSwipeBackground(Alignment.centerLeft),
          secondaryBackground: _buildSwipeBackground(Alignment.centerRight),
          confirmDismiss: (direction) async {
            return await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                title: const Text('Xác nhận', style: TextStyle(fontWeight: FontWeight.bold)),
                content: const Text('Bạn có chắc chắn muốn xóa ghi chú này không?'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy', style: TextStyle(color: Colors.black54))),
                  FilledButton.tonal(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFDE6E4), foregroundColor: Colors.redAccent),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Xóa', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          },
          onDismissed: (_) => _deleteNote(note.id),
          child: _buildNoteCard(note),
        );
      },
    );
  }

  Widget _buildSwipeBackground(Alignment alignment) {
    return Container(
      decoration: BoxDecoration(color: const Color(0xFFFA5252), borderRadius: BorderRadius.circular(24)),
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 32),
    );
  }

  Widget _buildNoteCard(Note note) {
    final dateFormat = DateFormat('dd/MM/yyyy • HH:mm');
    final cardColor = noteColors[note.id.hashCode.abs() % noteColors.length];

    // Nếu là màu trắng thì thêm viền mỏng, nếu màu khác thì bỏ viền
    final isWhite = cardColor == const Color(0xFFFFFFFF);

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: isWhite ? Border.all(color: Colors.grey.shade200, width: 1.5) : Border.all(color: Colors.transparent),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _navigateToEditor(note),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (note.title.isNotEmpty)
                Text(
                  note.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1C1C1E), letterSpacing: -0.3),
                ),
              if (note.title.isNotEmpty && note.content.isNotEmpty) const SizedBox(height: 8),
              if (note.content.isNotEmpty)
                Text(
                  note.content,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.black54, fontSize: 14, height: 1.5),
                ),
              const SizedBox(height: 16),

              if (note.imagePaths.isNotEmpty || note.videoPaths.isNotEmpty || note.drawingPath != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Row(
                    children: [
                      if (note.imagePaths.isNotEmpty) const Icon(Icons.image_outlined, size: 18, color: Colors.black45),
                      if (note.imagePaths.isNotEmpty) const SizedBox(width: 6),
                      if (note.videoPaths.isNotEmpty) const Icon(Icons.play_circle_outline, size: 18, color: Colors.black45),
                      if (note.videoPaths.isNotEmpty) const SizedBox(width: 6),
                      if (note.drawingPath != null) const Icon(Icons.draw_outlined, size: 18, color: Colors.black45),
                    ],
                  ),
                ),

              Text(
                dateFormat.format(note.updatedAt),
                style: const TextStyle(color: Colors.black38, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}