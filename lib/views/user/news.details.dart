import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class NewsDetailView extends StatefulWidget {
  final int newsId;

  const NewsDetailView({super.key, required this.newsId});

  @override
  State<NewsDetailView> createState() => _NewsDetailViewState();
}

class _NewsDetailViewState extends State<NewsDetailView> {
  final supabase = Supabase.instance.client;
  Map<String, dynamic>? newsDetail;
  bool _isLoading = true;
  double webFontSize = 15;
  bool isSaved = false;
  List<String> listImages = [];

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('es_ES');
    _loadDetail();
    _loadSavedStatus();
    _getImages();
  }

  Future<void> _getImages() async {
    final data = await supabase.from('newsImages')
      .select('image')
      .eq('newId', widget.newsId);

    setState(() {
      listImages = data.map<String>((e) => e['image'] as String).toList();
    });
  }

  Future<void> _loadSavedStatus() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> saved = prefs.getStringList('favoriteNews') ?? [];
    
    setState(() {
      isSaved = saved.contains(widget.newsId.toString());
    });
  }

  Future<void> _toggleSave() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> saved = prefs.getStringList('favoriteNews') ?? [];

    if (saved.contains(widget.newsId.toString())) {
      saved.remove(widget.newsId.toString());
    } else {
      saved.add(widget.newsId.toString());
    }

    await prefs.setStringList('favoriteNews', saved);
    setState(() { isSaved = !isSaved; });
  }
  
  Future<void> _loadDetail() async {
    final res = await supabase
      .from('news')
      .select()
      .eq('id', widget.newsId)
      .maybeSingle();

    setState(() {
      newsDetail = res;
      _isLoading = false;
    });
  }

  String formatDate(String? dateString) {
    if (dateString == null) return "N/A";
    final date = DateTime.parse(dateString);
    final formato = DateFormat('d \'de\' MMMM \'del\' y', 'es_ES');
    return formato.format(date);
  }

  // String? extractYoutubeId(String url) {
  //   if (url.trim().isEmpty) return null;
  //   try {
  //     Uri uri = Uri.parse(url);
  //     if (uri.host.contains("youtu.be")) {
  //       return uri.pathSegments.first;
  //     }
  //     if (uri.host.contains("youtube.com") && uri.queryParameters.containsKey("v")) {
  //       return uri.queryParameters["v"];
  //     }
  //     if (uri.pathSegments.contains("embed")) {
  //       return uri.pathSegments.last;
  //     }
  //     return null;
  //   } catch (e) {
  //     return null;
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (newsDetail == null) {
      return const Scaffold(
        body: Center(child: Text("Ocurrio un error, no se encontro la noticia.")),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Detalles',
          style: TextStyle(color: Theme.of(context).colorScheme.onPrimary)
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Card(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (newsDetail!['image'] != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(newsDetail!['image']),
                  ),
                const SizedBox(height: 12),
                Text(
                  newsDetail!['name'] ?? "N/A",
                  style: TextStyle(fontSize: webFontSize + 5, fontWeight: FontWeight.bold)
                ),
              
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () async {
                        final String url = newsDetail!['urlWeb'].toString();
                        if (await canLaunchUrl(Uri.parse(url))) {
                          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('No se pudo abrir la URL: $url')),
                          );
                        }
                      },
                      icon: const Icon(Icons.open_in_new),
                      label: const Text("Fuente"),
                    ),

                    const SizedBox(width: 8), 

                    TextButton.icon(
                      onPressed: () {
                        showModalBottomSheet(
                          context: context,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                          ),
                          builder: (_) => _buildBottomOptions(),
                        );
                      },
                      icon: Icon(Icons.more_horiz),
                      label: Text("Opciones"),
                    ),
                  ],
                ),

                const SizedBox(height: 8),
                Text(
                  formatDate(newsDetail!['created_at']),
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: webFontSize - 3
                  )
                ),
                const SizedBox(height: 14),
                Text(
                  newsDetail!['description'] ?? "N/A",
                  style: TextStyle(fontSize: webFontSize, height: 1.5, fontWeight: FontWeight.w500),
                ),

                const SizedBox(height: 24),
                Text(
                  "Galería",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold
                  ),
                ),

                SizedBox(
                  height: 200,
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1,
                    ),
                    itemCount: listImages.length,
                    itemBuilder: (context, index) {
                      if (index < listImages.length) {
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            listImages[index],
                            fit: BoxFit.cover,
                          ),
                        );
                      } else {
                        return Container(
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(8),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ]
            )
          )
        ),
      ),
    );
  }

  Widget _buildBottomOptions() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: Icon(isSaved ? Icons.bookmark : Icons.bookmark_border),
            title: Text("Guardar"),
            onTap: () {
              _toggleSave();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Guardado correctamente"))
              );
            },
          ),

          Divider(),
          ListTile(
            leading: Icon(Icons.share),
            title: Text("Compartir"),
            onTap: () async {
              Navigator.pop(context);
              final url = newsDetail!['urlWeb'] ?? "";
              await Clipboard.setData(ClipboardData(text: url));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("URl guardada en el portapapeles"))
              );
            },
          ),

          Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              "Tamaño de fuente",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton(
                onPressed: () {
                  setState(() { webFontSize = 13; });
                },
                child: Text("Pequeño"),
              ),
              ElevatedButton(
                onPressed: () {
                  setState(() { webFontSize = 15; });
                },
                child: Text("Normal"),
              ),
              ElevatedButton(
                onPressed: () {
                  setState(() { webFontSize = 18; });
                },
                child: Text("Grande"),
              ),
            ],
          ),
        ],
      ),
    );
  }
}