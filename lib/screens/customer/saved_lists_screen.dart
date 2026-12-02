import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/cafe.dart';
import '../../models/finance.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cafe_provider.dart';
import '../../providers/compare_provider.dart';
import '../../routes.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/cafe_widgets.dart';
import '../../widgets/common.dart';

/// Saved comparison lists (e.g. "Exam Study Spots") + favourite cafes.
class SavedListsScreen extends StatelessWidget {
  final bool embedded;
  const SavedListsScreen({super.key, this.embedded = false});

  Future<void> _editList(BuildContext context, {SavedList? existing}) async {
    final provider = context.read<CafeProvider>();
    final user = context.read<AuthProvider>().currentUser!;
    final result = await showModalBottomSheet<SavedList>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ListEditor(
        cafes: provider.cafes,
        list: existing ??
            SavedList(id: newId('sl'), customerId: user.id, name: '', cafeIds: []),
      ),
    );
    if (result == null) return;
    await provider.saveList(result);
    if (context.mounted) showSnack(context, existing == null ? 'List created' : 'List updated');
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final provider = context.watch<CafeProvider>();
    if (user == null) return const SizedBox();
    final lists = provider.savedListsFor(user.id);
    final favorites = user.favoriteCafeIds.map(provider.byId).whereType<Cafe>().toList();

    final content = ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
      children: [
        if (embedded) ...[
          const SizedBox(height: 12),
          Text('Saved', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 4),
        ],
        const Text('Your comparison lists and favourite spots.', style: TextStyle(color: AppColors.textMuted)),
        const SizedBox(height: 16),
        if (lists.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: EmptyState(
              icon: Icons.bookmarks_outlined,
              title: 'No saved lists',
              message: 'Compare cafes and tap the bookmark to save a list like "Exam Study Spots".',
            ),
          ),
        for (var i = 0; i < lists.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: FadeSlideIn(
              index: i,
              child: _ListCard(
                list: lists[i],
                cafes: lists[i].cafeIds.map(provider.byId).whereType<Cafe>().toList(),
                onEdit: () => _editList(context, existing: lists[i]),
              ),
            ),
          ),
        OutlinedButton.icon(
          onPressed: () => _editList(context),
          icon: const Icon(Icons.add_rounded),
          label: const Text('New list'),
        ),
        const SizedBox(height: 26),
        Row(children: [
          const Icon(Icons.favorite_rounded, color: AppColors.berry),
          const SizedBox(width: 8),
          Text('Favourite cafes (${favorites.length})', style: Theme.of(context).textTheme.titleLarge),
        ]),
        const SizedBox(height: 12),
        if (favorites.isEmpty)
          const Text('Tap the heart on any cafe to save it here.', style: TextStyle(color: AppColors.textMuted)),
        for (var i = 0; i < favorites.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: FadeSlideIn(
              index: i,
              child: CafeCard(
                cafe: favorites[i],
                onTap: () => Navigator.of(context).pushNamed(AppRoutes.cafeDetails, arguments: favorites[i].id),
              ),
            ),
          ),
      ],
    );

    if (embedded) return SafeArea(child: content);
    return Scaffold(appBar: AppBar(title: const Text('Saved lists')), body: content);
  }
}

class _ListCard extends StatelessWidget {
  final SavedList list;
  final List<Cafe> cafes;
  final VoidCallback onEdit;
  const _ListCard({required this.list, required this.cafes, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.latte, borderRadius: BorderRadius.circular(14)),
              child: Icon(SavedList.icons[list.iconIndex % SavedList.icons.length], color: AppColors.coffee),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(list.name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                Text('${cafes.length} cafes · saved ${Fmt.date(list.createdAt)}',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
              ]),
            ),
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'edit') onEdit();
                if (v == 'delete') {
                  final ok = await confirmDialog(context,
                      title: 'Delete list?', message: '"${list.name}" will be removed.', confirm: 'Delete', danger: true);
                  if (ok && context.mounted) {
                    await context.read<CafeProvider>().deleteList(list.id);
                  }
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit list')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in cafes)
              ActionChip(
                avatar: CircleAvatar(
                  backgroundColor: AppColors.gradientFor(c.coverIndex).first,
                  child: Text(c.name[0], style: const TextStyle(color: Colors.white, fontSize: 12)),
                ),
                label: Text(c.name),
                onPressed: () => Navigator.of(context).pushNamed(AppRoutes.cafeDetails, arguments: c.id),
              ),
          ]),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: cafes.length < 2
                  ? null
                  : () {
                      context.read<CompareProvider>().setAll(cafes.map((c) => c.id).toList());
                      Navigator.of(context).pushNamed(AppRoutes.compare);
                    },
              icon: const Icon(Icons.compare_arrows_rounded),
              label: Text(cafes.length > 3 ? 'Compare first 3' : 'Compare side-by-side'),
            ),
          ),
        ]),
      ),
    );
  }
}

class _ListEditor extends StatefulWidget {
  final List<Cafe> cafes;
  final SavedList list;
  const _ListEditor({required this.cafes, required this.list});

  @override
  State<_ListEditor> createState() => _ListEditorState();
}

class _ListEditorState extends State<_ListEditor> {
  late final _name = TextEditingController(text: widget.list.name);
  late final Set<String> _ids = {...widget.list.cafeIds};
  late int _icon = widget.list.iconIndex;
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      builder: (_, sc) => Form(
        key: _formKey,
        child: Column(children: [
          Expanded(
            child: ListView(controller: sc, padding: const EdgeInsets.symmetric(horizontal: 20), children: [
              Text(widget.list.name.isEmpty ? 'New list' : 'Edit list',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
              const SizedBox(height: 14),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'List name', hintText: 'e.g. Exam Study Spots'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Give your list a name' : null,
              ),
              const SizedBox(height: 12),
              Wrap(spacing: 8, children: [
                for (var i = 0; i < SavedList.icons.length; i++)
                  ChoiceChip(
                    label: Icon(SavedList.icons[i], size: 18, color: _icon == i ? Colors.white : AppColors.coffee),
                    selected: _icon == i,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _icon = i),
                  ),
              ]),
              const SizedBox(height: 14),
              const Text('Cafes', style: TextStyle(fontWeight: FontWeight.w800)),
              for (final c in widget.cafes)
                CheckboxListTile(
                  value: _ids.contains(c.id),
                  contentPadding: EdgeInsets.zero,
                  title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${c.area} · ${Fmt.bhd(c.avgPrice)}'),
                  onChanged: (v) => setState(() => v == true ? _ids.add(c.id) : _ids.remove(c.id)),
                ),
            ]),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (!_formKey.currentState!.validate()) return;
                    final l = widget.list
                      ..name = _name.text.trim()
                      ..cafeIds = _ids.toList()
                      ..iconIndex = _icon;
                    Navigator.pop(context, l);
                  },
                  child: Text('Save (${_ids.length} cafes)'),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
