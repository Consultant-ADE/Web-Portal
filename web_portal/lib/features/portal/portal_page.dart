import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'service_page.dart'; // ← tambah import ini
import '../../core/auth/auth_service.dart';
import '../login/login_page.dart';

class PortalPage extends StatelessWidget {
  final AuthService auth;

  const PortalPage({super.key, required this.auth});

  @override
  Widget build(BuildContext context) {
    final sections = [
      _PortalSection(label: "ADMIN",  path: "/admin"),
      _PortalSection(label: "USER",   path: "/user"),
      _PortalSection(label: "VIEWER", path: "/viewer"),
    ];
    // final sections = [
    //   _PortalSection(label: "ADMIN",  path: "/admin",  allowedFor: ["admin"]),
    //   _PortalSection(label: "USER",   path: "/user",   allowedFor: ["admin", "user"]),
    //   _PortalSection(label: "VIEWER", path: "/viewer", allowedFor: ["admin", "user", "viewer"]),
    // ];

    return Scaffold(
      appBar: AppBar(
        title: const Text("Web Portal"),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              child: Wrap(
                spacing: 6,
                children: auth.roles
                    .map((r) => Chip(
                          label: Text(r.toUpperCase(), style: const TextStyle(fontSize: 12)),
                          backgroundColor: _roleColor(r).withOpacity(0.15),
                          side: BorderSide(color: _roleColor(r)),
                        ))
                    .toList(),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: "Logout",
            onPressed: () => _handleLogout(context),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          int crossAxisCount = 2;
          if (constraints.maxWidth > 1200) crossAxisCount = 5;
          else if (constraints.maxWidth > 900) crossAxisCount = 4;
          else if (constraints.maxWidth > 600) crossAxisCount = 3;

          return GridView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sections.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.0,
            ),
            itemBuilder: (context, index) => _buildTile(context, sections[index]),
          );
        },
      ),
    );
  }

  Widget _buildTile(BuildContext context, _PortalSection section) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _openViaKong(context, section.path), // selalu bisa diklik
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: _tileColor(section.label).withOpacity(0.08),
          border: Border.all(
            color: _tileColor(section.label),
            width: 2,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(_getIcon(section.label), size: 48, color: _tileColor(section.label)),
              const SizedBox(height: 12),
              Text(
                section.label,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _tileColor(section.label),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openViaKong(BuildContext context, String path) async {
    final String urlString = "http://localhost:8000$path";
    final Uri url = Uri.parse(urlString);

    try {
      final response = await http.get(
        url,
        headers: {'Authorization': 'Bearer ${auth.accessToken ?? ""}'},
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 403) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Akses ditolak: ${response.body}"),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      if (response.statusCode >= 400) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Error dari server: ${response.statusCode}"),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // ✅ Verifikasi berhasil → buka ServicePage
      if (context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ServicePage(
              title: path.replaceAll("/", "").toUpperCase(),
              content: response.body,
            ),
          ),
        );
      }

    } catch (e) {
      debugPrint("Error connecting to Kong: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Tidak bisa terhubung ke Kong.\nPastikan Kong berjalan di port 8000"),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Future<void> _handleLogout(BuildContext context) async {
    await auth.logout();
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => LoginPage(auth: auth)),
    );
  }

  Color _roleColor(String role) {
    switch (role.toLowerCase()) {
      case "admin":  return Colors.red;
      case "user":   return Colors.blue;
      case "viewer": return Colors.green;
      default:       return Colors.grey;
    }
  }

  Color _tileColor(String label) {
    switch (label.toUpperCase()) {
      case "ADMIN":  return Colors.red;
      case "USER":   return Colors.blue;
      case "VIEWER": return Colors.green;
      default:       return Colors.grey;
    }
  }

  IconData _getIcon(String label) {
    switch (label.toUpperCase()) {
      case "ADMIN":  return Icons.admin_panel_settings;
      case "USER":   return Icons.person;
      case "VIEWER": return Icons.visibility;
      default:       return Icons.apps;
    }
  }
}

class _PortalSection {
  final String label;
  final String path;

  const _PortalSection({
    required this.label,
    required this.path,
  });
}

// class _PortalSection {
//   final String label;
//   final String path;
//   final List<String> allowedFor;

//   const _PortalSection({
//     required this.label,
//     required this.path,
//     required this.allowedFor,
//   });
// }