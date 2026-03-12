import 'package:flutter/material.dart';
import 'package:uninews/views/admin/panel.admin.dart';

class AdminLoginView extends StatefulWidget {
  const AdminLoginView({super.key});

  @override
  State<AdminLoginView> createState() => _AdminLoginViewState();
}

class _AdminLoginViewState extends State<AdminLoginView> {
  final TextEditingController _userCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();

  final String adminUser = "admin";
  final String adminPass = "1234";

  bool obscure = true;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Login Panel Admin',
          style: TextStyle(color: Theme.of(context).colorScheme.onPrimary)
        ),        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
      ),

      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [

                  Icon(
                    Icons.admin_panel_settings,
                    size: 80,
                    color: isDark ? Colors.grey[300] : Colors.blueGrey,
                  ),
                  const SizedBox(height: 30),

                  TextField(
                    controller: _userCtrl,
                    decoration: InputDecoration(
                      labelText: "Usuario",
                      prefixIcon: const Icon(Icons.person),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  TextField(
                    controller: _passCtrl,
                    obscureText: obscure,
                    decoration: InputDecoration(
                      labelText: "Contraseña",
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscure ? Icons.visibility : Icons.visibility_off
                        ),
                        onPressed: () => setState(() {
                          obscure = !obscure;
                        }),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _validateLogin,
                      child: const Text("Entrar"),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _validateLogin() {
    final String user = _userCtrl.text.trim();
    final String pass = _passCtrl.text.trim();

    if (user == adminUser && pass == adminPass) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => AdminPanelView()));
    } else {
      ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("Credenciales incorrectas")));
    }
  }
}
