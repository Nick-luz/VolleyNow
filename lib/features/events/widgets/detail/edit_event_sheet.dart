import 'package:app_volei/core/services/event_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:app_volei/app/theme/app_colors.dart';

class EditEventSheet extends StatefulWidget {
  final String eventId;
  final Map<String, dynamic> initialData;
  final EventService eventService;
    final String? currentUserId;

  const EditEventSheet(
      {super.key,
      required this.eventId,
      required this.initialData,
      required this.eventService,
      this.currentUserId});

  @override
  State<EditEventSheet> createState() => _EditEventSheetState();
}

class _EditEventSheetState extends State<EditEventSheet> {
  late TextEditingController _locationController;
  DateTime? _eventDate;
  TimeOfDay? _eventTime;
  String? _playersPerTeam;
  String? _drawMethod;
  int _eventDurationMinutes = 120;
  bool _isRecurring = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _locationController =
        TextEditingController(text: widget.initialData['location'] ?? '');

    final eventTimestamp = widget.initialData['eventDate'] as Timestamp?;
    if (eventTimestamp != null) {
      final date = eventTimestamp.toDate();
      _eventDate = date;
      _eventTime = TimeOfDay.fromDateTime(date);
    }

    final playersOptions = [
      'Automático',
      '2',
      '3',
      '4',
      '5',
      '6',
      '7',
      '8'
    ];
    final drawOptions = [
      'Aleatório',
      'Balanceado Sequencial',
      'Balanceado Inteligente'
    ];

    var rawPlayers = widget.initialData['playersPerTeam']?.toString();
    if (rawPlayers != null && playersOptions.contains(rawPlayers)) {
      _playersPerTeam = rawPlayers;
    }
    var rawDraw = widget.initialData['drawMethod']?.toString();
    if (rawDraw != null && drawOptions.contains(rawDraw)) {
      _drawMethod = rawDraw;
    }

    final rawDuration = widget.initialData['eventDurationMinutes'];
    if (rawDuration is int && rawDuration > 0) {
      _eventDurationMinutes = rawDuration;
    }

    _isRecurring = widget.initialData['isRecurring'] == true;
  }

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    setState(() => _isSaving = true);

    DateTime? eventDateTime;
    if (_eventDate != null && _eventTime != null) {
      eventDateTime = DateTime(_eventDate!.year, _eventDate!.month,
          _eventDate!.day, _eventTime!.hour, _eventTime!.minute);
    }

    try {
      await widget.eventService.updateEventConfig(
        eventId: widget.eventId,
        location: _locationController.text,
        eventDateTime: eventDateTime,
        playersPerTeam: _playersPerTeam,
        drawMethod: _drawMethod,
        eventDurationMinutes: _eventDurationMinutes,
        isRecurring: _canEditRecurringOption ? _isRecurring : null,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Configurações salvas!"),
          backgroundColor: Colors.green,
        ));
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Erro ao salvar: $e"),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  bool get _canEditRecurringOption {
    final creatorId = widget.initialData['creatorId']?.toString();
    final currentUserId =
        widget.currentUserId ?? FirebaseAuth.instance.currentUser?.uid;
    return creatorId != null && creatorId == currentUserId;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.all(24.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Editar Configurações",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              _buildTextField(
                  label: 'Localização', controller: _locationController),
              _buildDateTimePicker(
                label: 'Data e Hora do Evento',
                date: _eventDate,
                time: _eventTime,
                onDateTap: () async {
                  final date = await showDatePicker(
                      context: context,
                      initialDate: _eventDate ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100));
                  if (date != null) setState(() => _eventDate = date);
                },
                onTimeTap: () async {
                  final time = await showTimePicker(
                      context: context,
                      initialTime: _eventTime ?? TimeOfDay.now());
                  if (time != null) setState(() => _eventTime = time);
                },
              ),
              _buildDropdown(
                label: 'Jogadores por Time',
                value: _playersPerTeam,
                items: const [
                  'Automático',
                  '2',
                  '3',
                  '4',
                  '5',
                  '6',
                  '7',
                  '8'
                ],
                onChanged: (val) => setState(() => _playersPerTeam = val),
              ),
              _buildDropdown(
                label: 'Método de Sorteio',
                value: _drawMethod,
                items: const [
                  'Aleatório',
                  'Balanceado Sequencial',
                  'Balanceado Inteligente'
                ],
                onChanged: (val) => setState(() => _drawMethod = val),
              ),
              _buildDropdown(
                label: 'Duração do Evento',
                value: _eventDurationMinutes.toString(),
                items: const [
                  '60',
                  '90',
                  '120',
                  '150',
                  '180',
                  '240'
                ],
                onChanged: (val) {
                  setState(() {
                    _eventDurationMinutes = int.tryParse(val ?? '') ?? 120;
                  });
                },
              ),
              if (_canEditRecurringOption) ...[
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('Evento recorrente semanal'),
                  subtitle: const Text(
                    'Cria automaticamente uma nova cópia 7 dias após o término.',
                  ),
                  value: _isRecurring,
                  onChanged: (value) {
                    setState(() => _isRecurring = value ?? false);
                  },
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveChanges,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: corPrincipal,
                      foregroundColor: Colors.white),
                  child: _isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text("Salvar Alterações"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
      {required String label, required TextEditingController controller}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: corPrincipal)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildDateTimePicker(
      {required String label,
      required DateTime? date,
      required TimeOfDay? time,
      required VoidCallback onDateTap,
      required VoidCallback onTimeTap}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: corPrincipal)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
                child: InkWell(
                    onTap: onDateTap,
                    child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 16, horizontal: 12),
                        decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                            borderRadius: BorderRadius.circular(12)),
                        child: Text(date != null
                            ? DateFormat('dd/MM/yyyy').format(date)
                            : 'dd/mm/aaaa')))),
            const SizedBox(width: 16),
            Expanded(
                child: InkWell(
                    onTap: onTimeTap,
                    child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 16, horizontal: 12),
                        decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                            borderRadius: BorderRadius.circular(12)),
                        child: Text(
                            time != null ? time.format(context) : 'hh:mm')))),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildDropdown(
      {required String label,
      required String? value,
      required List<String> items,
      required void Function(String?) onChanged}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: corPrincipal)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          items: items
              .map((item) => DropdownMenuItem(
                  value: item == 'Automático' ? null : item, child: Text(item)))
              .toList(),
          onChanged: onChanged,
          decoration: InputDecoration(
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              hintText: 'Automático'),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}