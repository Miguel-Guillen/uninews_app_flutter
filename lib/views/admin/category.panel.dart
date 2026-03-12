  @override
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

class CategoryPanelView extends StatefulWidget {
  const CategoryPanelView({super.key});

  @override
  State<CategoryPanelView> createState() => _CategoryTabState();
}

class _CategoryTabState extends State<CategoryPanelView> {
  List<Map<String, dynamic>> categoryList = [];

  @override
  void initState() {
    super.initState();
    _loadCategory();
  }

  Future<void> _loadCategory() async {
    final response = await Supabase.instance.client
    .from('category')
    .select()
    .order('created_at', ascending: false);

    setState(() {
      categoryList = List<Map<String, dynamic>>.from(response);
    });
  }

  void _openCreateModal({Map<String, dynamic>? existing}) {
    final TextEditingController nameCtrl = TextEditingController(text: existing?['name'] ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Nueva categoria",
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 16),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: "Nombre",
                  prefixIcon: Icon(Icons.text_fields),
                ),
              ),

              const SizedBox(height: 26),
              ElevatedButton.icon(
                icon: Icon(Icons.add),
                onPressed: () async {
                  await Supabase.instance.client
                    .from('category').insert({
                    'name': nameCtrl.text
                  });

                  Navigator.pop(context);
                  _loadCategory();
                },
                label: Text("Crear categoria"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                ),
              ),

              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  Future<void> _deleteCategory(int id) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("¿Borrar categoria?"),
        content: const Text("Esta acción no se puede deshacer"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancelar"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text("Borrar"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await Supabase.instance.client
        .from('category')
        .delete()
        .eq('id', id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Categoria borrada correctamente")),
        );
      }

      _loadCategory();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error al borrar: $e")),
        );
      }
    }
  }

  String formatDate(String? dateString) {
    if (dateString == null) return "N/A";
    final date = DateTime.parse(dateString);
    final formato = DateFormat('d \'de\' MMMM \'del\' y', 'es_ES');
    return formato.format(date);
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: _openCreateModal,
        child: const Icon(Icons.add),
      ),
      body: categoryList.isEmpty ? const Center(child: Text("No hay categorias")):
        ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: categoryList.length,
          itemBuilder: (context, index) {
            final item = categoryList[index];

            return Card(
              child: ListTile(
                leading: const Icon(Icons.article),
                title: Text(item['name'] ?? 'Sin título'),
                subtitle: Text(formatDate(item['created_at'] ?? '')),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _deleteCategory(item['id']),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
    );
  }

}
