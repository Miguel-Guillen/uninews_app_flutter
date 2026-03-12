import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uninews/views/user/news.details.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FavoritesView extends StatefulWidget {
  const FavoritesView({super.key});

  @override
  State<FavoritesView> createState() => _FavoritesViewState();
}

class _FavoritesViewState extends State<FavoritesView> {
  late Future<List<Map<String, dynamic>>> favoritesFuture;

  @override
  void initState() {
    super.initState();
    favoritesFuture = loadFavorites();
  }

  Future<List<int>> loadFavoriteIds() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('favoriteNews') ?? [];

    final ids = list.map((e){
      final clean = e.trim();
      return int.tryParse(clean);
    }).where((e) => e != null)
      .map((e) => e!)
      .toList();

    print("IDs convertidos → $ids");
    return ids;
  }

  Future<List<Map<String, dynamic>>> fetchFavoriteNews(List<int> ids) async {
    if (ids.isEmpty) return [];

    final response = await Supabase.instance.client
        .from('news')
        .select()
        .inFilter('id', ids)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  Future<List<Map<String, dynamic>>> loadFavorites() async {
    final ids = await loadFavoriteIds();
    return await fetchFavoriteNews(ids);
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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Favoritos',
          style: TextStyle(color: Theme.of(context).colorScheme.onPrimary),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
      ),

      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: favoritesFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final newsList = snapshot.data!;

          if (newsList.isEmpty) {
            return const Center(
              child: Text(
                "No tienes noticias favoritas.",
                style: TextStyle(fontSize: 16),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: newsList.length,
            itemBuilder: (context, index) {
              return _buildNewsItem(newsList[index]);
            },
          );
        }
      ),
    );
  }

  Widget _buildNewsItem(Map<String, dynamic> news) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: InkWell(
        onTap: () {
          final id = news['id'];
          Navigator.of(context).push(
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) =>
                  NewsDetailView(newsId: id),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                const begin = Offset(1.0, 0.0);
                const end = Offset.zero;
                const curve = Curves.easeInOut;
                var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
                return SlideTransition(
                    position: animation.drive(tween), child: child);
              }
            )
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              if (news['image'] != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.network(
                    news['image'],
                    width: 90,
                    height: 70,
                    fit: BoxFit.cover,
                  ),
                )
              else
                Container(
                  width: 90,
                  height: 70,
                  color: Colors.grey[300],
                  child: const Icon(Icons.image_not_supported, color: Colors.grey),
                ),
              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      news['name'] ?? 'N/A',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatDate(news['created_at'] ?? ''),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color.fromARGB(221, 99, 99, 99),
                        fontSize: 11
                      ),
                    )
                  ]
                )
              )
            ]
          ),
        ),
      ),
    );
  }
}
