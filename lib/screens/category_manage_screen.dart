import 'package:material_ui/material_ui.dart';

import '../budget_calc.dart';
import '../models.dart';
import 'common.dart';

/// 설정 › 카테고리 관리 (6-6): 직접 추가한 카테고리만 이름 수정·삭제 (4-12)
class CategoryManageScreen extends StatefulWidget {
  final AppData data;
  final ValueChanged<AppData> onChanged;

  const CategoryManageScreen({
    super.key,
    required this.data,
    required this.onChanged,
  });

  @override
  State<CategoryManageScreen> createState() => _CategoryManageScreenState();
}

class _CategoryManageScreenState extends State<CategoryManageScreen> {
  late List<Category> _categories = widget.data.categories;

  void _save(List<Category> categories) {
    setState(() => _categories = categories);
    widget.onChanged(
      AppData(
        baseDay: widget.data.baseDay,
        categories: categories,
        entries: widget.data.entries,
      ),
    );
  }

  void _edit(Category c) {
    showDialog<void>(
      context: context,
      builder: (_) => _EditCategoryDialog(
        category: c,
        others: [
          for (final o in _categories)
            if (o.id != c.id) o,
        ],
        canDelete: canDelete(c, widget.data.entries),
        onRename: (name) => _save([
          for (final o in _categories)
            o.id == c.id ? renameCategory(o, name) : o,
        ]),
        onDelete: () => _save([
          for (final o in _categories)
            if (o.id != c.id) o,
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('카테고리 관리')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 0, 4, 12),
            child: Text(
              '직접 추가한 카테고리만 이름을 바꾸거나 지울 수 있어요.\n'
              '카테고리는 기록 추가 화면의 + 로 추가해요.',
              style: kLabelStyle,
            ),
          ),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < _categories.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: 1,
                      color: kLine,
                      indent: 72,
                      endIndent: 20,
                    ),
                  _tile(_categories[i]),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(Category c) => ListTile(
    contentPadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
    leading: CategoryIcon(c),
    title: Text(
      c.isFixed ? '${c.name}  ·  고정' : c.name,
      style: const TextStyle(fontSize: 16, color: kText),
    ),
    trailing: canRename(c)
        ? const Icon(Icons.chevron_right, color: kSubText)
        : const Text('기본', style: kLabelStyle),
    onTap: canRename(c) ? () => _edit(c) : null,
  );
}

/// 이름 수정·삭제 창. 기록이 있으면 삭제 버튼이 꺼지고 이유를 보여 준다
class _EditCategoryDialog extends StatefulWidget {
  final Category category;
  final List<Category> others; // 이름 겹침 검사용 (자기 자신 제외)
  final bool canDelete;
  final ValueChanged<String> onRename;
  final VoidCallback onDelete;

  const _EditCategoryDialog({
    required this.category,
    required this.others,
    required this.canDelete,
    required this.onRename,
    required this.onDelete,
  });

  @override
  State<_EditCategoryDialog> createState() => _EditCategoryDialogState();
}

class _EditCategoryDialogState extends State<_EditCategoryDialog> {
  late final _name = TextEditingController(text: widget.category.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = validateCategoryName(_name.text, widget.others);
    return AlertDialog(
      backgroundColor: Colors.white,
      title: const Text('카테고리 수정'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CategoryNameField(
            controller: _name,
            valid: name != null,
            onChanged: () => setState(() {}),
          ),
          if (!widget.canDelete)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                '이 카테고리로 쓴 기록이 있어서 삭제할 수 없어요',
                style: TextStyle(fontSize: 12, color: kSubText),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(foregroundColor: kRedText),
          onPressed: widget.canDelete
              ? () {
                  widget.onDelete();
                  Navigator.pop(context);
                }
              : null,
          child: const Text('삭제'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        TextButton(
          onPressed: name == null
              ? null
              : () {
                  widget.onRename(name);
                  Navigator.pop(context);
                },
          child: const Text('저장'),
        ),
      ],
    );
  }
}
