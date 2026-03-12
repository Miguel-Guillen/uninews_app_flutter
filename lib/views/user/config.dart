import 'package:flutter/material.dart';
import 'package:uninews/views/admin/login.admin.dart';
import 'package:uninews/views/user/favorite.dart';
import 'package:uninews/views/widgets/theme.dart';

class ConfigurationView extends StatelessWidget {
  const ConfigurationView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Configuración',
          style: TextStyle(color: Theme.of(context).colorScheme.onPrimary)
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
      ),
     body: ListView(
      children: [
        ListTile(
          leading: Icon(Icons.bookmark, color: Theme.of(context).iconTheme.color),
          title: Text("Favoritos", style: Theme.of(context).textTheme.bodyLarge),
          trailing: Icon(Icons.chevron_right, color: Theme.of(context).iconTheme.color),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const FavoritesView())
            );
          },
        ),
        const Divider(height: 1),

        StatefulBuilder(
          builder: (context, setStateSwitch) {
            return ListTile(
              leading: Icon(Icons.dark_mode, color: Theme.of(context).iconTheme.color),
              title: Text("Modo nocturno", style: Theme.of(context).textTheme.bodyLarge),
              trailing: Switch(
                value: DarkTheme.isDark.value,
                onChanged: (value) {
                  setStateSwitch(() {
                    DarkTheme.setDarkMode(value);
                  });
                }
              )
            );
          }
        ),
        
        const Divider(height: 1),
        ListTile(
          leading: Icon(Icons.admin_panel_settings, color: Theme.of(context).iconTheme.color),
          title: Text("Modo admin", style: Theme.of(context).textTheme.bodyLarge),
          trailing: Icon(Icons.chevron_right, color: Theme.of(context).iconTheme.color),
          onTap: () {
            Navigator.of(context).push(
              PageRouteBuilder(
                pageBuilder: (context, animation, secondaryAnimation) =>
                  const AdminLoginView(),
                transitionsBuilder: (context, animation, secondaryAnimation, child) {
                  const begin = Offset(1.0, 0.0);
                  const end = Offset.zero;
                  const curve = Curves.easeInOut;
                  var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
                  return SlideTransition(position: animation.drive(tween), child: child);
                }
              )
            );
          },
        ),

        const Divider(height: 1),
        ListTile(
          leading: Icon(Icons.info_outline, color: Theme.of(context).iconTheme.color),
          title: Text("Acerca de", style: Theme.of(context).textTheme.bodyLarge),
          trailing: Icon(Icons.chevron_right, color: Theme.of(context).iconTheme.color),
          onTap: () {
            showAboutDialog(
              context: context,
              applicationName: "Tu App de Noticias",
              applicationVersion: "1.0.0",
              applicationIcon: const Icon(Icons.newspaper),
              children: [
                const Text(
                  "Aplicación creada para mostrar noticias con opciones de guardado, personalización y reproducción de videos."
                )
              ],
            );
          },
        ),
        const Divider(height: 1),
      ])
    );
  }
}
