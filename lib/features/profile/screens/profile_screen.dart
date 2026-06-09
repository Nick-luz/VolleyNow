import 'package:app_volei/app/routing/app_routes.dart';
import 'package:app_volei/core/services/auth_service.dart';
import 'package:app_volei/core/services/user_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:app_volei/app/theme/app_colors.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late UserService _userService;
  late AuthService _authService;
  late User? _currentUser;

  final List<Map<String, dynamic>> _statusOptions = [
    {'value': 'livre', 'label': 'Livre', 'color': Color(0xFF66BB6A), 'icon': Icons.check_circle_outline},
    {'value': 'ocupado', 'label': 'Ocupado', 'color': Color(0xFFE53935), 'icon': Icons.do_not_disturb_on_outlined},
    {'value': 'em repouso', 'label': 'Em Repouso', 'color': Color(0xFFFFC107), 'icon': Icons.bedtime_outlined},
    {'value': 'lesionado', 'label': 'Lesionado', 'color': Color(0xFFFF7043), 'icon': Icons.healing_outlined},
    {'value': 'indisponível', 'label': 'Indisponível', 'color': Color(0xFF9E9E9E), 'icon': Icons.block_outlined},
  ];

  @override
  void initState() {
    super.initState();
    _userService = UserService();
    _authService = AuthService();
    _currentUser = FirebaseAuth.instance.currentUser;
  }

  Color _statusColor(String status) {
    return _statusOptions.firstWhere(
      (s) => s['value'] == status,
      orElse: () => _statusOptions.first,
    )['color'] as Color;
  }

  IconData _statusIcon(String status) {
    return _statusOptions.firstWhere(
      (s) => s['value'] == status,
      orElse: () => _statusOptions.first,
    )['icon'] as IconData;
  }

  // ── MUDAR FOTO DE PERFIL ────────────────────────────────────────────────────
  void _showChangePhotoDialog(String currentPhotoUrl) {
    final TextEditingController urlController =
        TextEditingController(text: currentPhotoUrl);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Foto de Perfil',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (currentPhotoUrl.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: CircleAvatar(
                  radius: 40,
                  backgroundImage: NetworkImage(currentPhotoUrl),
                  onBackgroundImageError: (_, __) {},
                ),
              ),
            TextField(
              controller: urlController,
              decoration: InputDecoration(
                labelText: 'URL da imagem',
                hintText: 'https://exemplo.com/foto.jpg',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10)),
                prefixIcon: const Icon(Icons.link),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (_currentUser == null) return;
              try {
                await _userService.updateUserPhotoUrl(
                    _currentUser!.uid, urlController.text.trim());
                if (mounted) {
                  Navigator.pop(context);
                  _showSnack('Foto atualizada com sucesso!');
                }
              } catch (e) {
                if (mounted) _showSnack('Erro: $e', isError: true);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: corPrincipal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  // ── EDITAR NOME ─────────────────────────────────────────────────────────────
  void _showEditNameDialog(String currentName) {
    final TextEditingController nameController =
        TextEditingController(text: currentName);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Editar Nome',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: nameController,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: 'Novo nome',
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            prefixIcon: const Icon(Icons.person_outline),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newName = nameController.text.trim();
              if (newName.isEmpty || _currentUser == null) return;
              try {
                await _userService.updateUserName(_currentUser!.uid, newName);
                if (mounted) {
                  Navigator.pop(context);
                  _showSnack('Nome atualizado com sucesso!');
                }
              } catch (e) {
                if (mounted) _showSnack('Erro: $e', isError: true);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: corPrincipal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  // ── EDITAR EMAIL ────────────────────────────────────────────────────────────
  void _showEditEmailDialog(String currentEmail) {
    final TextEditingController emailController =
        TextEditingController(text: currentEmail);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Editar E-mail',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Novo e-mail',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10)),
                prefixIcon: const Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Um e-mail de confirmação será enviado para o novo endereço.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newEmail = emailController.text.trim();
              if (newEmail.isEmpty || _currentUser == null) return;
              try {
                await _userService.updateUserEmail(
                    _currentUser!.uid, newEmail);
                if (mounted) {
                  Navigator.pop(context);
                  _showSnack(
                      'Verifique o novo e-mail para confirmar a alteração.');
                }
              } catch (e) {
                if (mounted) _showSnack('Erro: $e', isError: true);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: corPrincipal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  // ── EDITAR SENHA ────────────────────────────────────────────────────────────
  void _showEditPasswordDialog() {
    final TextEditingController passwordController = TextEditingController();
    final TextEditingController confirmController = TextEditingController();
    final _formKey = GlobalKey<FormState>();
    bool obscureNew = true;
    bool obscureConfirm = true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Editar Senha',
              style: TextStyle(fontWeight: FontWeight.bold)),
          content: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: passwordController,
                  obscureText: obscureNew,
                  decoration: InputDecoration(
                    labelText: 'Nova senha',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(obscureNew
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                      onPressed: () =>
                          setDialogState(() => obscureNew = !obscureNew),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Digite a nova senha';
                    if (v.length < 6) return 'Mínimo 6 caracteres';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: confirmController,
                  obscureText: obscureConfirm,
                  decoration: InputDecoration(
                    labelText: 'Confirmar senha',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(obscureConfirm
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                      onPressed: () => setDialogState(
                          () => obscureConfirm = !obscureConfirm),
                    ),
                  ),
                  validator: (v) {
                    if (v != passwordController.text)
                      return 'As senhas não coincidem';
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!_formKey.currentState!.validate()) return;
                try {
                  await _userService
                      .updateUserPassword(passwordController.text);
                  if (mounted) {
                    Navigator.pop(context);
                    _showSnack('Senha atualizada com sucesso!');
                  }
                } catch (e) {
                  if (mounted) _showSnack('Erro: $e', isError: true);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: corPrincipal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
  }

  // ── ALTERAR STATUS ──────────────────────────────────────────────────────────
  void _showEditStatusDialog(String currentStatus) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Alterar Status',
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ..._statusOptions.map((s) {
              final isSelected = s['value'] == currentStatus;
              return GestureDetector(
                onTap: () async {
                  if (_currentUser == null) return;
                  try {
                    await _userService.updateUserStatus(
                        _currentUser!.uid, s['value'] as String);
                    if (mounted) {
                      Navigator.pop(context);
                      _showSnack('Status atualizado!');
                    }
                  } catch (e) {
                    if (mounted) _showSnack('Erro: $e', isError: true);
                  }
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? (s['color'] as Color).withOpacity(0.12)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: isSelected
                        ? Border.all(
                            color: s['color'] as Color, width: 1.5)
                        : null,
                  ),
                  child: Row(
                    children: [
                      Icon(s['icon'] as IconData,
                          color: s['color'] as Color),
                      const SizedBox(width: 12),
                      Text(
                        s['label'] as String,
                        style: TextStyle(
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: isSelected
                              ? s['color'] as Color
                              : Colors.black87,
                        ),
                      ),
                      const Spacer(),
                      if (isSelected)
                        Icon(Icons.check,
                            color: s['color'] as Color, size: 20),
                    ],
                  ),
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red[700] : Colors.green[700],
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUser == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Meu Perfil')),
        body: const Center(child: Text('Erro: Usuário não encontrado.')),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Meu Perfil',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 1,
        centerTitle: true,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _userService.getUserStream(_currentUser!.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Erro ao carregar o perfil.'));
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: CircularProgressIndicator());
          }

          final userData = snapshot.data!.data() as Map<String, dynamic>;
          final String name = userData['name'] ?? 'Usuário';
          final String email = userData['email'] ?? 'Sem e-mail';
          final String status = userData['status'] ?? 'livre';
          final String photoUrl = userData['photoUrl'] ?? '';
          final String initial =
              name.isNotEmpty ? name.substring(0, 1).toUpperCase() : '?';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // ── AVATAR ──────────────────────────────────────────────────
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    CircleAvatar(
                      radius: 54,
                      backgroundColor: corPrincipal.withOpacity(0.1),
                      backgroundImage: photoUrl.isNotEmpty
                          ? NetworkImage(photoUrl)
                          : null,
                      onBackgroundImageError:
                          photoUrl.isNotEmpty ? (_, __) {} : null,
                      child: photoUrl.isEmpty
                          ? Text(
                              initial,
                              style: const TextStyle(
                                fontSize: 38,
                                color: corPrincipal,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : null,
                    ),
                    GestureDetector(
                      onTap: () => _showChangePhotoDialog(photoUrl),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: corPrincipal,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt,
                            color: Colors.white, size: 16),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // ── NOME + STATUS badge ──────────────────────────────────────
                Text(
                  name,
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: corPrincipal),
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: () => _showEditStatusDialog(status),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: _statusColor(status).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: _statusColor(status), width: 1),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(_statusIcon(status),
                            color: _statusColor(status), size: 14),
                        const SizedBox(width: 4),
                        Text(
                          status,
                          style: TextStyle(
                            color: _statusColor(status),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.edit, color: _statusColor(status), size: 12),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // ── CARD INFORMAÇÕES ─────────────────────────────────────────
                Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                  color: Colors.white,
                  child: Column(
                    children: [
                      _buildInfoTile(
                        icon: Icons.person_outline,
                        label: 'Nome',
                        value: name,
                        onTap: () => _showEditNameDialog(name),
                      ),
                      const Divider(height: 1, indent: 56),
                      _buildInfoTile(
                        icon: Icons.email_outlined,
                        label: 'E-mail',
                        value: email,
                        onTap: () => _showEditEmailDialog(email),
                      ),
                      const Divider(height: 1, indent: 56),
                      _buildInfoTile(
                        icon: Icons.circle_outlined,
                        label: 'Status',
                        value: status,
                        valueColor: _statusColor(status),
                        onTap: () => _showEditStatusDialog(status),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── CARD SEGURANÇA ───────────────────────────────────────────
                Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                  color: Colors.white,
                  child: _buildInfoTile(
                    icon: Icons.lock_outline,
                    label: 'Senha',
                    value: '••••••••',
                    onTap: _showEditPasswordDialog,
                  ),
                ),
                const SizedBox(height: 24),

                // ── BOTÃO SAIR ───────────────────────────────────────────────
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.logout),
                    label: const Text('Sair da Conta'),
                    onPressed: () async {
                      await _authService.signOut();
                      if (mounted) {
                        Navigator.pushNamedAndRemoveUntil(context,
                            AppRoutes.authWrapper, (route) => false);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red[700],
                      foregroundColor: Colors.white,
                      padding:
                          const EdgeInsets.symmetric(vertical: 14.0),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0)),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
    Color? valueColor,
  }) {
    return ListTile(
      leading: Icon(icon, color: corPrincipal),
      title: Text(label,
          style: const TextStyle(fontSize: 12, color: Colors.grey)),
      subtitle: Text(
        value,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: valueColor ?? Colors.black87,
        ),
      ),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
      onTap: onTap,
    );
  }
}
