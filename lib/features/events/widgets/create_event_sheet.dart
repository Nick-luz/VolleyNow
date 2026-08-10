import 'package:app_volei/core/services/event_service.dart';
import 'package:app_volei/core/services/group_service.dart';
import 'package:app_volei/core/models/models.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:app_volei/app/theme/app_colors.dart';

// Enum para identificar qual seletor de data está a ser chamado
enum _DatePickerType { eventDate, votingDeadline, confirmationDeadline }

class CreateEventSheet extends StatefulWidget {
  final String groupId;
  const CreateEventSheet({super.key, required this.groupId});

  @override
  State<CreateEventSheet> createState() => _CreateEventSheetState();
}

class _CreateEventSheetState extends State<CreateEventSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();

  bool _isPoll = false;
  DateTime? _eventDate;
  TimeOfDay? _eventTime;
  final List<DateTime> _pollOptions = [];

  DateTime? _votingDeadlineDate;
  TimeOfDay? _votingDeadlineTime;
  DateTime? _confirmationDeadlineDate;
  TimeOfDay? _confirmationDeadlineTime;

  String? _playersPerTeam;
  String? _drawMethod;
  int _eventDurationMinutes = 120;
  bool _isRecurring = false;

  final _searchController = TextEditingController();
  List<AppUser> _allMembers = [];
  List<AppUser> _filteredMembers = [];

  final List<String> _selectedMemberIds = [];
  bool _selectAll = false;
  bool _isLoading = false;
  bool _isDataLoading = true;

  final EventService _eventService = EventService();
  final GroupService _groupService = GroupService();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_filterMembers);
    _loadInitialData();
  }

  void _loadInitialData() async {
    try {
      final members = await _groupService.getGroupMembers(widget.groupId);
      if (!mounted) return;

      setState(() {
        _allMembers = members;
        _filteredMembers = members;
        _selectAll = true;
        _selectedMemberIds.addAll(members.map((m) => m.uid));
      });

      final lastInvited =
          await _eventService.getLastEventInvitedMembers(widget.groupId);
      if (mounted && lastInvited.isNotEmpty) {
        setState(() {
          _selectedMemberIds.clear();
          _selectedMemberIds.addAll(lastInvited);
          _selectAll = _selectedMemberIds.length == _allMembers.length;
        });
      }
    } catch (e) {
      debugPrint("Erro ao carregar dados iniciais do evento: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isDataLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _filterMembers() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredMembers = _allMembers.where((member) {
        return member.name.toLowerCase().contains(query);
      }).toList();
    });
  }

  DateTime? _combine(DateTime? date, TimeOfDay? time) {
    if (date == null || time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  void _showErrorDialog(String title, String content) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            child: const Text('OK'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  Future<void> _addPollOption() async {
    if (_pollOptions.length >= 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Você pode adicionar no máximo 6 opções.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final DateTime? pickedDate = await showDatePicker(
        context: context,
        initialDate: DateTime.now(),
        firstDate: DateTime.now(),
        lastDate: DateTime(2101));
    if (pickedDate == null || !mounted) return;

    final TimeOfDay? pickedTime =
        await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (pickedTime == null || !mounted) return;

    final now = DateTime.now();
    final selectedDateTime = DateTime(pickedDate.year, pickedDate.month,
        pickedDate.day, pickedTime.hour, pickedTime.minute);

    if (selectedDateTime.isBefore(now.subtract(const Duration(minutes: 1)))) {
      _showErrorDialog(
          'Hora Inválida', 'A data e hora selecionadas não podem ser no passado.');
      return;
    }

    final newOption = DateTime(pickedDate.year, pickedDate.month,
        pickedDate.day, pickedTime.hour, pickedTime.minute);

    setState(() {
      _pollOptions.add(newOption);
      _pollOptions.sort();
    });
  }

  Future<void> _selectDateTime(BuildContext context, _DatePickerType type,
      Function(DateTime, TimeOfDay) onConfirm) async {
    DateTime initialDate = DateTime.now();
    DateTime firstDate = DateTime.now();
    DateTime lastDate = DateTime(2101);

    DateTime? eventDateTime = _combine(_eventDate, _eventTime);
    DateTime? confirmationDateTime =
        _combine(_confirmationDeadlineDate, _confirmationDeadlineTime);
    DateTime? votingDateTime =
        _combine(_votingDeadlineDate, _votingDeadlineTime);

    // --- LÓGICA DE VALIDAÇÃO PROATIVA (CORRIGIDA) ---
    switch (type) {
      case _DatePickerType.eventDate:
        // A data do evento é livre (apenas não pode ser no passado)
        break;
      case _DatePickerType.confirmationDeadline:
        // A data de confirmação começa na data de votação (se houver)
        // e termina na data do evento (se houver)
        if (votingDateTime != null) firstDate = votingDateTime;
        if (eventDateTime != null) lastDate = eventDateTime;
        break;
      case _DatePickerType.votingDeadline:
        // A data de votação termina na data de confirmação (se houver)
        if (confirmationDateTime != null) lastDate = confirmationDateTime;
        break;
    }

    if (initialDate.isBefore(firstDate)) initialDate = firstDate;
    if (initialDate.isAfter(lastDate)) initialDate = lastDate;
    // --- FIM DA LÓGICA ---

    final DateTime? pickedDate = await showDatePicker(
        context: context,
        initialDate: initialDate,
        firstDate: firstDate,
        lastDate: lastDate);

    if (pickedDate == null || !mounted) return;

    TimeOfDay initialTime = TimeOfDay.now();

    final now = DateTime.now();
    if (pickedDate.year == now.year &&
        pickedDate.month == now.month &&
        pickedDate.day == now.day) {
      if (now.hour > initialTime.hour ||
          (now.hour == initialTime.hour && now.minute > initialTime.minute)) {
        initialTime = TimeOfDay.fromDateTime(now.add(const Duration(minutes: 1)));
      }
    }

    if (type == _DatePickerType.eventDate &&
        confirmationDateTime != null &&
        pickedDate.isAtSameMomentAs(confirmationDateTime)) {
      if (confirmationDateTime.hour > initialTime.hour ||
          (confirmationDateTime.hour == initialTime.hour &&
              confirmationDateTime.minute > initialTime.minute)) {
        initialTime = TimeOfDay.fromDateTime(
            confirmationDateTime.add(const Duration(minutes: 1)));
      }
    }
    if (type == _DatePickerType.confirmationDeadline &&
        votingDateTime != null &&
        pickedDate.isAtSameMomentAs(votingDateTime)) {
      if (votingDateTime.hour > initialTime.hour ||
          (votingDateTime.hour == initialTime.hour &&
              votingDateTime.minute > initialTime.minute)) {
        initialTime = TimeOfDay.fromDateTime(
            votingDateTime.add(const Duration(minutes: 1)));
      }
    }

    final TimeOfDay? pickedTime =
        await showTimePicker(context: context, initialTime: initialTime);
    if (pickedTime == null || !mounted) return;

    final selectedDateTime = DateTime(pickedDate.year, pickedDate.month,
        pickedDate.day, pickedTime.hour, pickedTime.minute);

    if (selectedDateTime.isBefore(now.subtract(const Duration(minutes: 1)))) {
      _showErrorDialog(
          'Hora Inválida', 'A data e hora selecionadas não podem ser no passado.');
      return;
    }

    // Validação de hora reativa (sem pop-up de erro)
    if (type == _DatePickerType.confirmationDeadline &&
        eventDateTime != null &&
        selectedDateTime.isAfter(eventDateTime)) {
      _showErrorDialog(
          'Data Inválida', 'A hora de confirmação deve ser anterior à hora do evento.');
      return;
    }

    if (type == _DatePickerType.votingDeadline &&
        confirmationDateTime != null &&
        selectedDateTime.isAfter(confirmationDateTime)) {
      _showErrorDialog(
          'Data Inválida', 'A hora de votação deve ser anterior à hora de confirmação.');
      return;
    }

    setState(() => onConfirm(pickedDate, pickedTime));
  }

  Future<void> _createEvent() async {
    final bool isDateValid =
        _isPoll ? _pollOptions.isNotEmpty : (_eventDate != null && _eventTime != null);
    final bool areDeadlinesValid = _isPoll
        ? (_votingDeadlineDate != null && _confirmationDeadlineDate != null)
        : (_confirmationDeadlineDate != null);

    if (!_formKey.currentState!.validate() ||
        !isDateValid ||
        !areDeadlinesValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, preencha todos os campos obrigatórios.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      DateTime? eventDateTime;
      if (!_isPoll) {
        eventDateTime = DateTime(_eventDate!.year, _eventDate!.month,
            _eventDate!.day, _eventTime!.hour, _eventTime!.minute);
      }

      await _eventService.createEvent(
        groupId: widget.groupId,
        eventName: _nameController.text.trim(),
        location: _locationController.text.trim(),
        invitedMemberIds: _selectedMemberIds,
        eventDateTime: eventDateTime,
        pollOptions: _isPoll ? _pollOptions : null,
        votingDeadline: _isPoll
            ? DateTime(
                _votingDeadlineDate!.year,
                _votingDeadlineDate!.month,
                _votingDeadlineDate!.day,
                _votingDeadlineTime!.hour,
                _votingDeadlineTime!.minute)
            : null,
        confirmationDeadline: DateTime(
            _confirmationDeadlineDate!.year,
            _confirmationDeadlineDate!.month,
            _confirmationDeadlineDate!.day,
            _confirmationDeadlineTime!.hour,
            _confirmationDeadlineTime!.minute),
        playersPerTeam: _playersPerTeam,
        drawMethod: _drawMethod,
        eventDurationMinutes: _eventDurationMinutes,
        isRecurring: _isRecurring,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Evento criado com sucesso!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      debugPrint("Erro ao criar evento: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao criar evento: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                  child: Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(12)))),
              const SizedBox(height: 16),
              const Text(
                'Criar Novo Evento',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: corPrincipal),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTextField(
                        label: 'Nome do Evento',
                        controller: _nameController,
                        hint: 'Ex: Rachão de Sábado',
                        validator: (value) =>
                            (value == null || value.isEmpty)
                                ? 'Campo obrigatório'
                                : null,
                      ),
                      _buildTextField(
                          label: 'Localização',
                          controller: _locationController,
                          hint: 'Ex: Quadra do Parque'),
                      const SizedBox(height: 16),
                      CupertinoSlidingSegmentedControl<bool>(
                        children: const {
                          false: Text('Data Fixa'),
                          true: Text('Enquete'),
                        },
                        groupValue: _isPoll,
                        onValueChanged: (bool? value) {
                          if (value != null) {
                            setState(() {
                              _isPoll = value;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: const Text('Evento recorrente semanal'),
                        subtitle: const Text(
                          'Cria automaticamente uma nova cópia 7 dias após o término.',
                        ),
                        value: _isRecurring,
                        onChanged: (value) {
                          setState(() {
                            _isRecurring = value ?? false;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      if (_isPoll) _buildPollOptions(),
                      if (!_isPoll)
                        _buildDateTimePicker(
                            'Data e Hora do Evento', _eventDate, _eventTime,
                            () => _selectDateTime(
                                    context, _DatePickerType.eventDate,
                                    (date, time) {
                                  final newEventDateTime = _combine(date, time);
                                  final confirmationDateTime = _combine(
                                      _confirmationDeadlineDate,
                                      _confirmationDeadlineTime);
                                  if (confirmationDateTime != null &&
                                      newEventDateTime != null &&
                                      confirmationDateTime
                                          .isAfter(newEventDateTime)) {
                                    _confirmationDeadlineDate = null;
                                    _confirmationDeadlineTime = null;
                                  }
                                  _eventDate = date;
                                  _eventTime = time;
                                })),
                      if (_isPoll)
                        _buildDateTimePicker(
                            'Data Limite para Votação',
                            _votingDeadlineDate,
                            _votingDeadlineTime,
                            () => _selectDateTime(
                                    context, _DatePickerType.votingDeadline,
                                    (date, time) {
                                  final newVotingDateTime =
                                      _combine(date, time);
                                  final confirmationDateTime = _combine(
                                      _confirmationDeadlineDate,
                                      _confirmationDeadlineTime);
                                  if (confirmationDateTime != null &&
                                      newVotingDateTime != null &&
                                      newVotingDateTime
                                          .isAfter(confirmationDateTime)) {
                                    _confirmationDeadlineDate = null;
                                    _confirmationDeadlineTime = null;
                                  }
                                  _votingDeadlineDate = date;
                                  _votingDeadlineTime = time;
                                })),
                      _buildDateTimePicker(
                          'Data Limite para Confirmação',
                          _confirmationDeadlineDate,
                          _confirmationDeadlineTime,
                          () => _selectDateTime(context,
                                  _DatePickerType.confirmationDeadline,
                                  (date, time) {
                                _confirmationDeadlineDate = date;
                                _confirmationDeadlineTime = time;
                              })),
                        const SizedBox(height: 24),
                        const Center(
                        child: Text('Configuração da Partida',
                          style: TextStyle(
                            color: corPrincipal,
                            fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(height: 12),
                      _buildDropdown(
                          label: 'Jogadores por Time',
                          hint: 'Automático',
                          currentValue: _playersPerTeam,
                          items: [
                            'Automático',
                            '2',
                            '3',
                            '4',
                            '5',
                            '6',
                            '7',
                            '8'
                          ],
                          onChanged: (val) => _playersPerTeam = val),
                      _buildDropdown(
                          label: 'Método de Sorteio',
                          hint: 'Aleatório',
                          currentValue: _drawMethod,
                          items: [
                            'Aleatório',
                            'Balanceado Sequencial',
                            'Balanceado Inteligente'
                          ],
                          tooltipMessage:
                              'Aleatório: distribui sem critério de força.\n\nBalanceado Sequencial: monta os times tentando equilibrar a soma de habilidade.\n\nBalanceado Inteligente: mistura jogadores por faixas de habilidade antes de distribuir.',
                          onChanged: (val) => _drawMethod = val),
                      _buildDropdown(
                          label: 'Duração do Evento',
                          hint: '120 min',
                          currentValue: _eventDurationMinutes.toString(),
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
                              _eventDurationMinutes =
                                  int.tryParse(val ?? '') ?? 120;
                            });
                          }),
                      const SizedBox(height: 16),
                      const Text('Convidar Membros',
                          style: TextStyle(
                              color: corPrincipal,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      _buildSearchBar(),
                      const SizedBox(height: 8),
                      _buildGuestList(),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: corPrincipal,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12))),
                      onPressed: _isLoading ? null : _createEvent,
                      child: _isLoading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                  color: Colors.white))
                          : const Text('Criar Evento',
                              style: TextStyle(
                                  fontSize: 18, color: Colors.white)))),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPollOptions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Opções de Data para a Enquete',
            style:
                TextStyle(color: corPrincipal, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (_pollOptions.isNotEmpty)
          ..._pollOptions.map((dt) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                    DateFormat("EEEE, d 'de' MMMM 'às' HH:mm", 'pt_BR')
                        .format(dt)),
                trailing: IconButton(
                  icon:
                      const Icon(Icons.remove_circle_outline, color: Colors.red),
                  onPressed: () => setState(() => _pollOptions.remove(dt)),
                ),
              )),
        Center(
          child: TextButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Adicionar Data/Hora'),
            onPressed: _addPollOption,
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'Pesquisar membro...',
        prefixIcon: const Icon(Icons.search, size: 20),
        filled: true,
        fillColor: Colors.grey[100],
        contentPadding: const EdgeInsets.symmetric(vertical: 0),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide(color: Colors.grey[300]!)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide(color: Colors.grey[300]!)),
      ),
    );
  }

  Widget _buildGuestList() {
    return Container(
      height: 200,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: Colors.grey[300]!)),
      child: _isDataLoading
          ? const Center(child: CircularProgressIndicator())
          : _allMembers.isEmpty
              ? const Center(
                  child: Text('Nenhum membro encontrado neste grupo.'))
              : ListView.builder(
                  itemCount: _filteredMembers.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return CheckboxListTile(
                        title: const Text('Selecionar Todos',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        value: _selectAll,
                        onChanged: (bool? value) {
                          setState(() {
                            _selectAll = value!;
                            _selectedMemberIds.clear();
                            if (_selectAll) {
                              for (var member in _allMembers) {
                                _selectedMemberIds.add(member.uid);
                              }
                            }
                          });
                        },
                      );
                    }
                    final user = _filteredMembers[index - 1];
                    final isSelected = _selectedMemberIds.contains(user.uid);
                    return CheckboxListTile(
                      title: Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: corPrincipal.withOpacity(0.1),
                            child: Text(
                              user.name.isNotEmpty
                                  ? user.name.substring(0, 1)
                                  : '?',
                              style: const TextStyle(
                                  color: corPrincipal,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              user.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      value: isSelected,
                      onChanged: (bool? value) {
                        setState(() {
                          if (value == true) {
                            _selectedMemberIds.add(user.uid);
                          } else {
                            _selectedMemberIds.remove(user.uid);
                          }
                          _selectAll =
                              _selectedMemberIds.length == _allMembers.length;
                        });
                      },
                    );
                  },
                ),
    );
  }

  Widget _buildTextField(
      {required String label,
      required TextEditingController controller,
      required String hint,
      String? Function(String?)? validator}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: corPrincipal, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Colors.grey[100],
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.0),
                borderSide: BorderSide(color: Colors.grey[300]!)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.0),
                borderSide: BorderSide(color: Colors.grey[300]!)),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildDateTimePicker(
      String label, DateTime? date, TimeOfDay? time, VoidCallback onTap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: corPrincipal, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
            decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(date != null && time != null
                      ? DateFormat("EEEE, d 'de' MMMM 'às' HH:mm", 'pt_BR')
                          .format(DateTime(date.year, date.month, date.day,
                              time.hour, time.minute))
                      : 'Definir Data/Hora'),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.calendar_today),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildDropdown(
      {required String label,
      required String hint,
      required String? currentValue,
      required List<String> items,
      String? tooltipMessage,
      required void Function(String?) onChanged}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label,
                style: const TextStyle(
                    color: corPrincipal, fontWeight: FontWeight.bold)),
            if (tooltipMessage != null) ...[
              const SizedBox(width: 6),
              Tooltip(
                message: tooltipMessage,
                triggerMode: TooltipTriggerMode.tap,
                waitDuration: const Duration(milliseconds: 150),
                showDuration: const Duration(seconds: 6),
                preferBelow: false,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: corPrincipal.withOpacity(0.12),
                    shape: BoxShape.circle,
                    border: Border.all(color: corPrincipal.withOpacity(0.35)),
                  ),
                  child: const Icon(
                    Icons.help_outline,
                    size: 12,
                    color: corPrincipal,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.grey[100],
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.0),
                borderSide: BorderSide(color: Colors.grey[300]!)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.0),
                borderSide: BorderSide(color: Colors.grey[300]!)),
          ),
          hint: Text(hint),
          value: items.contains(currentValue) ? currentValue : null,
          items: items.map((String value) {
            return DropdownMenuItem<String>(
              value: value == 'Automático' ? null : value,
              child: Text(value),
            );
          }).toList(),
          onChanged: onChanged,
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}