import 'dart:io';
import 'package:app_volei/core/services/event_service.dart';
import 'package:app_volei/core/models/models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:app_volei/app/theme/app_colors.dart';

class EventRecordScreen extends StatefulWidget {
  final String eventId;
  final String groupName;

  const EventRecordScreen(
      {super.key, required this.eventId, required this.groupName});

  @override
  State<EventRecordScreen> createState() => _EventRecordScreenState();
}

class _EventRecordScreenState extends State<EventRecordScreen> {
  final EventService _eventService = EventService();
  late Future<EventDetailsBundle> _detailsFuture;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  void _loadDetails() {
    _detailsFuture =
        _eventService.getEventDetailsWithAttendees(widget.eventId);
  }

  void _showAddRecordDialog(String currentRecord, String? currentImageUrl) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _AddRecordDialog(
        initialText: currentRecord,
        initialImageUrl: currentImageUrl,
        eventService: _eventService,
        eventId: widget.eventId,
      ),
    );

    if (result != null) {
      final newRecordText = result['text'] as String;
      final newImageFile = result['image'] as File?;
      String? finalImageUrl = currentImageUrl;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A salvar registro...')),
      );

      try {
        if (newImageFile != null) {
          finalImageUrl = await _eventService.uploadEventRecordImage(
              widget.eventId, newImageFile);
        }

        await _eventService.updateEventRecord(widget.eventId, newRecordText,
            imageUrl: finalImageUrl);

        if (mounted) {
          ScaffoldMessenger.of(context).removeCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Registro salvo com sucesso!'),
              backgroundColor: Colors.green,
            ),
          );
          setState(() {
            _loadDetails();
          });
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).removeCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erro ao salvar registro: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _shareRecord(String? text, String? imageUrl) async {
    if (imageUrl != null) {
      await Share.share(
          'Confira o registro do nosso último evento em ${widget.groupName}!\n\n$imageUrl');
    } else if (text != null && text.isNotEmpty) {
      await Share.share(
          'Resumo do nosso último evento em ${widget.groupName}:\n\n$text');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Registro do Evento',
            style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 1,
        centerTitle: true,
      ),
      body: FutureBuilder<EventDetailsBundle>(
        future: _detailsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return const Center(child: Text('Erro ao carregar o registro.'));
          }

          final bundle = snapshot.data!;
          final eventData = bundle.eventData;
          final recordText = eventData['record'] as String?;
          final recordImageUrl = eventData['recordImageUrl'] as String?;
          final confirmedAttendees = bundle.attendees
              .where((a) => a.status == AttendeeStatus.confirmed)
              .toList();

          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              _buildEventHeader(eventData),
              const SizedBox(height: 24),
              _buildRecordCard(recordText, recordImageUrl),
              const SizedBox(height: 24),
              _buildAttendeesCard(confirmedAttendees),
            ],
          );
        },
      ),
      floatingActionButton: FutureBuilder<EventDetailsBundle>(
        future: _detailsFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const SizedBox.shrink();

          final bundle = snapshot.data!;
          final groupDoc = bundle.groupDoc;
          final groupData = groupDoc?.data() as Map<String, dynamic>? ?? {};
          final ownerId = groupData['ownerId'];
          final adminIds = List<String>.from(groupData['admins'] ?? []);
          final currentUserId = FirebaseAuth.instance.currentUser?.uid;
          final canManageEvent = (currentUserId != null &&
              (currentUserId == ownerId || adminIds.contains(currentUserId)));

          if (canManageEvent) {
            final recordText = bundle.eventData['record'] as String? ?? '';
            final recordImageUrl =
                bundle.eventData['recordImageUrl'] as String?;
            return FloatingActionButton.extended(
              onPressed: () => _showAddRecordDialog(recordText, recordImageUrl),
              label: Text(recordText.isEmpty && recordImageUrl == null
                  ? 'Adicionar Registro'
                  : 'Editar Registro'),
              icon: const Icon(Icons.edit_document),
              backgroundColor: corPrincipal,
              foregroundColor: Colors.white,
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildEventHeader(Map<String, dynamic> eventData) {
    String formattedDate = 'Data a definir';
    if (eventData['eventDate'] != null) {
      final DateTime eventDateTime =
          (eventData['eventDate'] as Timestamp).toDate();
      formattedDate = DateFormat("dd/MM/yyyy", 'pt_BR').format(eventDateTime);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eventData['name'] ?? 'Nome do Evento',
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.group, color: Colors.grey, size: 16),
            const SizedBox(width: 4),
            Expanded(
                child: Text(widget.groupName,
                    style: const TextStyle(color: Colors.grey),
                    overflow: TextOverflow.ellipsis)),
            const SizedBox(width: 16),
            const Icon(Icons.calendar_today, color: Colors.grey, size: 16),
            const SizedBox(width: 4),
            Expanded(
                child: Text(formattedDate,
                    style: const TextStyle(color: Colors.grey),
                    overflow: TextOverflow.ellipsis)),
          ],
        )
      ],
    );
  }

  Widget _buildRecordCard(String? recordText, String? imageUrl) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imageUrl != null && imageUrl.isNotEmpty)
            Image.network(
              imageUrl,
              width: double.infinity,
              height: 200,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return const SizedBox(
                  height: 200,
                  child: Center(child: CircularProgressIndicator()),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return const SizedBox(
                  height: 200,
                  child: Center(child: Icon(Icons.error, color: Colors.red)),
                );
              },
            ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Resumo da Partida',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    if (recordText != null || imageUrl != null)
                      IconButton(
                          onPressed: () => _shareRecord(recordText, imageUrl),
                          icon: const Icon(Icons.share, color: corPrincipal)),
                  ],
                ),
                const Divider(height: 24),
                if ((recordText == null || recordText.isEmpty) &&
                    (imageUrl == null || imageUrl.isEmpty))
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 24.0),
                      child: Text(
                        'Nenhum registro adicionado para este evento.',
                        style: TextStyle(color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else if (recordText != null && recordText.isNotEmpty)
                  Text(
                    recordText,
                    style: const TextStyle(height: 1.5, fontSize: 16),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttendeesCard(List<EventAttendee> attendees) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Galera Presente (${attendees.length})',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 24),
            ...attendees
                .map((attendee) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: corPrincipal.withOpacity(0.1),
                        child: Text(
                          attendee.user.name.isNotEmpty
                              ? attendee.user.name.substring(0, 1)
                              : '?',
                          style: const TextStyle(
                              color: corPrincipal, fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(attendee.user.name),
                    ))
                .toList(),
          ],
        ),
      ),
    );
  }
}

class _AddRecordDialog extends StatefulWidget {
  final String initialText;
  final String? initialImageUrl;
  final EventService eventService;
  final String eventId;
  const _AddRecordDialog(
      {required this.initialText,
      this.initialImageUrl,
      required this.eventService,
      required this.eventId});

  @override
  State<_AddRecordDialog> createState() => _AddRecordDialogState();
}

class _AddRecordDialogState extends State<_AddRecordDialog> {
  late final TextEditingController _textController;
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _getImage(ImageSource source) async {
    try {
      final XFile? pickedFile =
          await _picker.pickImage(source: source, imageQuality: 80);
      if (pickedFile != null) {
        setState(() {
          _imageFile = File(pickedFile.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao selecionar imagem: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showImageSourceActionSheet() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext bc) {
        return SafeArea(
          child: Wrap(
            children: <Widget>[
              ListTile(
                  leading: const Icon(Icons.photo_library),
                  title: const Text('Galeria'),
                  onTap: () {
                    Navigator.of(context).pop();
                    _getImage(ImageSource.gallery);
                  }),
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('Câmera'),
                onTap: () {
                  Navigator.of(context).pop();
                  _getImage(ImageSource.camera);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget imagePreview;
    if (_imageFile != null) {
      imagePreview = Image.file(_imageFile!,
          height: 150, width: double.infinity, fit: BoxFit.cover);
    } else if (widget.initialImageUrl != null) {
      imagePreview = Image.network(widget.initialImageUrl!,
          height: 150, width: double.infinity, fit: BoxFit.cover);
    } else {
      imagePreview = const SizedBox.shrink();
    }

    return AlertDialog(
      title: const Text('Registro do Evento'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8.0),
              child: imagePreview,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _showImageSourceActionSheet,
              icon: const Icon(Icons.image),
              label: Text(_imageFile != null || widget.initialImageUrl != null
                  ? 'Alterar Imagem'
                  : 'Adicionar Imagem'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _textController,
              maxLines: 8,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Descreva o que aconteceu no evento...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop({
            'text': _textController.text,
            'image': _imageFile,
          }),
          style: ElevatedButton.styleFrom(
              backgroundColor: corPrincipal, foregroundColor: Colors.white),
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}