import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:uninews/views/user/news.details.dart';

class NewsView extends StatefulWidget {
  final String catName;
  final int catId;
  
  const NewsView({super.key, required this.catId, required this.catName});
  
  @override
  State<NewsView> createState() => _NewsInfoState();
}

class _NewsInfoState extends State<NewsView> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> listNews = [];

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('es_ES');
    _getNews();
  }

  Future<void> _getNews() async {
    final data = await supabase.from('news')
      .select()
      .eq('categoryId', widget.catId)
      .order('id', ascending: false)
      .limit(20);

    setState(() {
      listNews = List<Map<String, dynamic>>.from(data);
    });
  }

  String formatDate(String dateString) {
    final date = DateTime.parse(dateString);
    final formatoMedio = DateFormat('d \'de\' MMMM \'del\' y', 'es_ES').format(date);
    return formatoMedio;
  }

  @override
  Widget build(BuildContext context) {
    if (listNews.isEmpty) {
      return RefreshIndicator(
        onRefresh: _getNews,
        child: ListView(
          children: const [
            SizedBox(height: 300),
            Center(
              child: Text(
                'No hay noticias disponibles en esta categoría.',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ),
          ],
        ),
      );
    }

    final firstItem = listNews.first;
    final otherItems = listNews.skip(1).toList();
  
    return RefreshIndicator(
      onRefresh: _getNews,
      child: ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 3),
          child: Text("Noticia mas reciente",
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w600
            )
          )
        ),
        _buildFirstNewsItem(firstItem),

        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.only(left: 3),
          child: Text(
            "Últimos publicados",
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w600
            )
          ),
        ),
        ...otherItems.map((item) => _buildNewsItem(item)),
      ])
    );
  }
  
  Widget _buildFirstNewsItem(Map<String, dynamic> news) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: InkWell(
        onTap: () {
        final id = news['id'];
        Navigator.of(context).push(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => NewsDetailView(newsId: id),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              const begin = Offset(1.0, 0.0);
              const end = Offset.zero;
              const curve = Curves.easeInOut;
              var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
              return SlideTransition(position: animation.drive(tween), child: child);
            }
          ));
          
          _getNews();
        },
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              child: Image.network(
                news['image'],
                height: 150,
                width: double.infinity,
                fit: BoxFit.fitWidth,
              ),
            ),

            const SizedBox(height: 6),
            Text(
              news['name'] ?? 'N/A',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
              
            const SizedBox(height: 2),
            Text(
              formatDate(news['created_at']),
              style: const TextStyle(fontSize: 11, color: Color.fromARGB(221, 116, 116, 116)),
            ) 
          ]
        ))
      )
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
                return SlideTransition(position: animation.drive(tween), child: child);
              }
            )
          );

          _getNews();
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
                      style: const TextStyle(color: Color.fromARGB(221, 99, 99, 99), fontSize: 11),
                    )
                  ]
                )
              )
            ]
          )
        )
      )
    );
  }
}