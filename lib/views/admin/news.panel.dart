import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;

class NewsPanelView extends StatefulWidget {
  const NewsPanelView({super.key});

  @override
  State<NewsPanelView> createState() => _NewsTabState();
}

class _NewsTabState extends State<NewsPanelView> {
  List<Map<String, dynamic>> newsList = [];
  List<Map<String, dynamic>> selectCat = [];
  int? selectedCId;
  List<PlatformFile> selectedImages = [];

  @override
  void initState() {
    super.initState();
    _loadNews();
    _loadCategories();
  }

  Future<void> _loadNews() async {
    final response = await Supabase.instance.client
    .from('news')
    .select()
    .order('created_at', ascending: false);

    setState(() {
      newsList = List<Map<String, dynamic>>.from(response);
    });
  }

  Future<void> _loadCategories() async {
    final response = await Supabase.instance.client
      .from('category')
      .select('id, name')
      .order('name', ascending: false);

    setState(() {
      selectCat = List<Map<String, dynamic>>.from(response);
    });
  }

  Future<void> pickMultipleImages() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: true,
      withData: true,
    );

    if (result == null) return;

    final files = result.files.take(8 - selectedImages.length).toList();

    setState(() {
      selectedImages.addAll(files);
    });
  }

  Future<List<String>> uploadGalleryImages(int newsId) async {
    final storage = Supabase.instance.client.storage.from('imagenesTecNM');
    List<String> uploadedUrls = [];

    for (var img in selectedImages) {
      Uint8List? bytes = img.bytes;

      if (bytes == null) {
        if (img.path == null) { continue; }

        final file = File(img.path!);
        bytes = await file.readAsBytes();
      }

      final fileName =
        "news_gallery_${DateTime.now().millisecondsSinceEpoch}_${img.name}";
          
      await storage.uploadBinary(fileName, bytes);

      final publicUrl = storage.getPublicUrl(fileName);
      uploadedUrls.add(publicUrl);

      await Supabase.instance.client.from('newsImages').insert({
        'image': publicUrl,
        'newId': newsId,
      });
    }

    setState(() {
      selectedImages.clear();
    });

    return uploadedUrls;
  }

  void _openCreateModal() {
    _openNewsModal(isEditing: false);
  }

  void _openEditModal(Map<String, dynamic> news) {
    _openNewsModal(isEditing: true, existing: news);
  }

  Future<void> _openNewsModal({required bool isEditing, Map<String, dynamic>? existing}) async {
    TextEditingController nameCtrl = TextEditingController(text: existing?['name'] ?? '');
    TextEditingController descCtrl = TextEditingController(text: existing?['description'] ?? '');
    TextEditingController urlCtrl = TextEditingController(text: '');

    if(!isEditing){
      nameCtrl = TextEditingController(text: '');
      descCtrl = TextEditingController(text: '');
      urlCtrl = TextEditingController(text: '');
    }

    String? imageUrl = existing?['image'];
    XFile? pickedImage;
    final ImagePicker picker = ImagePicker();

    Future<void> sendNotify(String title, String urlImg, String newsId) async {
      const int batchSize = 100;
      int offset = 0;
      bool hasMore = true;
      final String accessToken = await _getAccessToken();

      while (hasMore) {
        try {
          final response = await Supabase.instance.client
            .from('device_token')
            .select('token')
            .not('token', 'is', null)
            .range(offset, offset + batchSize - 1); 

          final List<String> tokens = (response as List)
            .map((e) => e['token'] as String)
            .where((t) => t.isNotEmpty)
            .toList();

          if (tokens.isEmpty) break;

          final List<Future> futures = tokens.map((token) async {
            await http.post(
              Uri.parse('https://fcm.googleapis.com/v1/projects/notificaciones-tecnm/messages:send'),
              headers: {
                'Authorization': 'Bearer $accessToken',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({
                "message": {
                  "token": token,
                  "notification": {
                    "title": "Nueva noticia",
                    "body": title,
                    "image": urlImg,
                  },
                  "android": {
                    "notification": {
                      "icon": "logo",
                      "color": "#003366",
                      "channel_id": "news_channel"
                    }
                  },
                  "data": {
                    "click_action": "FLUTTER_NOTIFICATION_CLICK",
                    "news_id": newsId.toString()
                  }
                }
              }),
            );
          }).toList();

          await Future.wait(futures);
          offset += batchSize;
          hasMore = tokens.length == batchSize;

        } catch (e) {
          break;
        }
      }
    }

    Future<String?> uploadImage() async {
      if (pickedImage == null) return imageUrl;
      final bytes = await pickedImage!.readAsBytes();
      final fileName =
          "news_${DateTime.now().millisecondsSinceEpoch}_${pickedImage!.name}";

      final storage = Supabase.instance.client.storage.from('imagenesTecNM');
      await storage.uploadBinary(fileName, bytes);

      final publicUrl = storage.getPublicUrl(fileName);
      return publicUrl;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) {
        Future<void> pickImage() async {
          final result = await picker.pickImage(source: ImageSource.gallery);
          if (result != null) {
            pickedImage = result;
            (context as Element).markNeedsBuild();
          }
        }

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          minChildSize: 0.3,
          maxChildSize: 0.95,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                 Padding(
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
                        isEditing ? "Editar Noticia" : "Nueva Noticia",
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 16),
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: "Título",
                          prefixIcon: Icon(Icons.text_fields),
                        ),
                      ),

                      const SizedBox(height: 12),
                      TextField(
                        controller: descCtrl,
                        minLines: 2,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: "Descripción",
                          prefixIcon: Icon(Icons.description),
                        ),
                      ),

                      const SizedBox(height: 12),
                      TextField(
                        controller: urlCtrl,
                        decoration: const InputDecoration(
                          labelText: "Fuente",
                          prefixIcon: Icon(Icons.link),
                        ),
                      ),

                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        decoration: const InputDecoration(
                          labelText: 'Categoría',
                          border: OutlineInputBorder(),
                        ),
                        value: selectedCId,
                        items: selectCat.map((cat) {
                          return DropdownMenuItem<int>(
                            value: cat['id'],
                            child: Text(cat['name']),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            selectedCId = value;
                          });
                        },
                        validator: (value) => value == null ? 'Selecciona una categoría' : null,
                      ),

                      const SizedBox(height: 14),
                      Row(
                        children: [
                          GestureDetector(
                            onTap: pickImage,
                            child: Container(
                              width: 90,
                              height: 90,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Colors.grey,
                                  width: 1,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: pickedImage != null ? Image.file(
                                File(pickedImage!.path), fit: BoxFit.cover
                              )
                              : (imageUrl != null && imageUrl.isNotEmpty)
                              ? Image.network(imageUrl, fit: BoxFit.cover)
                              : const Icon(Icons.add_a_photo, size: 32)
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Text("Imagen de la noticia"),
                        ],
                      ),

                      const SizedBox(height: 14),
                      Row(
                        children: [
                          ElevatedButton.icon(
                            onPressed: pickMultipleImages,
                            icon: const Icon(Icons.photo_library),
                            label: const Text("Mas imágenes"),
                          ),
                          const SizedBox(width: 12),
                          Text("${selectedImages.length}/8"),
                        ],
                      ),

                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: selectedImages.map((img) {
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.memory(
                              img.bytes!,
                              width: 80,
                              height: 80,
                              fit: BoxFit.cover,
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 28),
                      ElevatedButton.icon(
                        icon: Icon(isEditing ? Icons.save : Icons.add),
                        onPressed: () async {
                          final uploadedUrl = await uploadImage();
                          int newsId;

                          if (isEditing) {
                            await Supabase.instance.client
                              .from('news')
                              .update({
                                'name': nameCtrl.text,
                                'description': descCtrl.text,
                                'image': uploadedUrl,
                                'categoryId': selectedCId,
                                'iframeItem': null,
                                'urlWeb': urlCtrl.text
                              })
                              .eq('id', existing!['id']);

                              newsId = existing['id'];
                          } else {
                            final inserted = await Supabase.instance.client
                              .from('news').insert({
                              'name': nameCtrl.text,
                              'description': descCtrl.text,
                              'image': uploadedUrl,
                              'categoryId': selectedCId,
                              'iframeItem': null,
                              'urlWeb': urlCtrl.text
                            }).select().single();

                            newsId = inserted['id'];
                            final img = uploadedUrl ?? 'https://btzjcbwqpzaqxjgpmhkv.supabase.co/storage/v1/object/public/imagenesTecNM/logo.png';
                            sendNotify(nameCtrl.text, img, newsId.toString());
                          }

                          Navigator.pop(context);
                          _loadNews();
                        },
                        label: Text(isEditing ? "Guardar cambios" : "Crear noticia"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          foregroundColor: Theme.of(context).colorScheme.onPrimary,
                        ),
                      ),

                      const SizedBox(height: 12),
                    ],
                  ),
                )
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _deleteNews(int id) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("¿Borrar noticia?"),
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
      // final response = await Supabase.instance.client
      //   .from('newsImages')
      //   .select('image')
      //   .eq('newId', id);

      // final List<Map<String, dynamic>> images = List<Map<String, dynamic>>.from(response);
      // if (images.isNotEmpty) {
      //   final List<String> filePaths = images
      //     .map((img) => img['image'] as String)
      //     .where((url) => url.isNotEmpty)
      //     .map((url) {
      //       return Uri.parse(url).pathSegments.last;
      //     })
      //     .toList();

      //   if (filePaths.isNotEmpty) {
      //     await Supabase.instance.client.storage
      //       .from('imagenesTecNM')
      //       .remove(filePaths);
      //   }
      // }

      await Supabase.instance.client
        .from('newsImages')
        .delete()
        .eq('newId', id);

      await Supabase.instance.client
        .from('news')
        .delete()
        .eq('id', id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Noticia borrada correctamente")),
        );
      }

      _loadNews();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error al borrar: $e")),
        );
      }
    }
  }

  Future<String> _getAccessToken() async {
    final serviceAccount = {
      "type": "service_account",
      "project_id": "notificaciones-tecnm",
      "private_key_id": "62fe062951dc0537ba148f4203a633d7169a0e35",
      "private_key": "-----BEGIN PRIVATE KEY-----\nMIIEvAIBADANBgkqhkiG9w0BAQEFAASCBKYwggSiAgEAAoIBAQCOfgub7G8rEQfV\nd4Km89B6CQHXHDjl5uXApozDNIAICm6nWXdw7wKrfeU9fyIngZuEvfcqC920C2f6\npWSW7OaRT9tFkcWFZOLUq73AXXNLH3FcQIbQm3UG1HoUuWxinWuajfHA1SLxOPn3\nkKRmEUbU/3xLyOEIDOLG8XpXZ4ai1CDUfxX+8V5fNiQYthm0MbrlO/ukJl1JfrMu\nkD+l1NLw3xtZiBbFQA2CcRTWlNyYHivlqLyXkGmWs00iIsMhxeY8wN5Fwl9R7UT7\nNfPLv3ZK8iwc23vRg6pPfZ55k5b7pwdxw4udMG2KSIxuBgfpROVU5yiN9IDxk9Jw\ntuKm/PkXAgMBAAECggEAC64RTYqn4iPXPIw7TWwW3qn2WKebklzG4G/Gggm/pOkW\nAOm4fK1azqvXKp9NMWfSU6Muq2elmKiGsWj1QdnRXH/rPVyhkDmgzkX1m9sNJE9D\nf4hahKb5hMHN7/zzAXJd66FO+7t8zcEZ3E0i7Krl33fBvISOzZYg0KXinV+DDb2u\nSxdArYeKaJc/Z0edzdoX1VaP7Ccq5UO4Dgo+c/Fh/qmOS0ZtSqHanJK8wz0YKFVi\nSTiEXYUsi84RgYioNyU0Sp/7R28Y3KzCnc+JR/tQ9sxcR6+EtgHiZDnzzApw4VIk\nro/LZW++Ao6Sd9jN6ftROirOZd3awqtN/RDO2ebeQQKBgQDH9dY+kRfwEFuByQOP\nZxN1NEH/W6NIjca1ycH7B202WNCcnpbvNY2BF6q0Iu6ewf50na94HhclT/IWzS3S\n7TEI56DHxYU993kON6csIcV1NZn2wrwT2Rh+GCqmKg/bCIa6Dfcd3H/fv4PutxpX\n4CEcctwN0nxX18kk+T4iRaRdXwKBgQC2bSsLbjhckwQwZFS0W5wwwByeLd5urzQ1\nu541dKrOuW+qJswly5ecsc+nhHptnQ4+r7oY6qCgTFlDUBaYJjet4HRAFWEkms44\nKpRZ5BYrrlkDygZqkPrhM+BoTIx1brF1MgZIhgU284hU+UpXQ/tpUAdD36y9wgJO\nhXGz3GdHSQKBgGuyqvvz5fK0vLSAcdxw5fgAd3N0BdP0GIyc6E+uRlI5L9LLT/vy\n2g4nkxeGoQL89XIV5AZMHqdIEdnaFM5AVmK3bs9qQUOI4LiZnP6WCeYBQrW3WNlP\n2nM/zOjGStfsFbRsBSceNflrC0IteJDP9MV/z6naLoKZhIrXe3G2FLr9AoGAMqh4\nFpGB9zsgI6wI1ZjG88a1a7uDFCt1DSLPmTqPoB5ggtiJQkmaDXpXFsa0FLJTXVcB\nD6BAAKOS+h1IWPHr7k3xGkaVlkuizngMgDXVbkXZFDNKutcNw/Ha9DulmYqmnsvI\ncOU+l3bjOe2MFlWbgDAoBFIdrwgsCdAGthKTX3kCgYA26L6Q9FhzeNZLd85ZU0Qi\nm35oNjUOoS/ayUFbcNK20IMarXXpfOVEuYk2FRbrIGyabPgwQO1SJQX3mT2SjS9Z\nqgmfnyWirwPF0HnvDp2L271ce7BQ+eYSohsF9jAP4CG+mXgvgFceKJMCVZWNPJSM\n92vFjlcayA2U4us0pcgtiQ==\n-----END PRIVATE KEY-----\n",
      "client_email": "firebase-adminsdk-fbsvc@notificaciones-tecnm.iam.gserviceaccount.com",
      "client_id": "102378657382963103307",
      "auth_uri": "https://accounts.google.com/o/oauth2/auth",
      "token_uri": "https://oauth2.googleapis.com/token",
      "auth_provider_x509_cert_url": "https://www.googleapis.com/oauth2/v1/certs",
      "client_x509_cert_url": "https://www.googleapis.com/robot/v1/metadata/x509/firebase-adminsdk-fbsvc%40notificaciones-tecnm.iam.gserviceaccount.com",
      "universe_domain": "googleapis.com"
    };

    final credentials = ServiceAccountCredentials.fromJson(serviceAccount);
    final client = await clientViaServiceAccount(credentials, ['https://www.googleapis.com/auth/firebase.messaging']);
    return client.credentials.accessToken.data;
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
      body: newsList.isEmpty ? const Center(child: Text("No hay noticias")):
        ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: newsList.length,
          itemBuilder: (context, index) {
            final item = newsList[index];

            return Card(
              child: ListTile(
                leading: const Icon(Icons.article),
                title: Text(item['name'] ?? 'Sin título'),
                subtitle: Text(formatDate(item['created_at'] ?? '')),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () => _openEditModal(item),
                    ),

                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _deleteNews(item['id']),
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
