import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../repositories/catalogoMaterias.dart';

class CamposPerfilTutor extends StatelessWidget {
  const CamposPerfilTutor({
    super.key,
    required this.materias,
    required this.horarios,
    required this.onMaterias,
    required this.onHorarios,
    required this.habilitado,
    this.conservarMateriasAnteriores = false,
  });

  final List<String> materias;
  final List<String> horarios;
  final ValueChanged<List<String>> onMaterias;
  final ValueChanged<List<String>> onHorarios;
  final bool habilitado;
  final bool conservarMateriasAnteriores;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _SelectorMaterias(
        seleccionadas: materias,
        habilitado: habilitado,
        conservarAnteriores: conservarMateriasAnteriores,
        onChanged: onMaterias,
      ),
      const SizedBox(height: 16),
      _SelectorHorarios(
        horarios: horarios,
        habilitado: habilitado,
        onChanged: onHorarios,
      ),
    ],
  );
}

class _SelectorMaterias extends StatefulWidget {
  const _SelectorMaterias({
    required this.seleccionadas,
    required this.habilitado,
    required this.conservarAnteriores,
    required this.onChanged,
  });

  final List<String> seleccionadas;
  final bool habilitado;
  final bool conservarAnteriores;
  final ValueChanged<List<String>> onChanged;

  @override
  State<_SelectorMaterias> createState() => _SelectorMateriasState();
}

class _SelectorMateriasState extends State<_SelectorMaterias> {
  late Stream<List<String>> _materias;

  @override
  void initState() {
    super.initState();
    _materias = context.read<CatalogoMaterias>().observar();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Materias', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      StreamBuilder<List<String>>(
        stream: _materias,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const LinearProgressIndicator();
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return TextButton(
              onPressed: () => setState(() {
                _materias = context.read<CatalogoMaterias>().observar();
              }),
              child: const Text(
                'No se pudieron cargar las materias. Reintentar',
              ),
            );
          }
          final opciones = {
            ...snapshot.data!,
            if (widget.conservarAnteriores) ...widget.seleccionadas,
          };
          if (opciones.isEmpty) {
            return const Text('El administrador aún no ha agregado materias.');
          }
          return Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final materia in opciones)
                FilterChip(
                  label: Text(materia),
                  selected: widget.seleccionadas.contains(materia),
                  onSelected: !widget.habilitado
                      ? null
                      : (seleccionada) {
                          final nuevas = [...widget.seleccionadas];
                          if (seleccionada) {
                            nuevas.add(materia);
                          } else {
                            nuevas.remove(materia);
                          }
                          widget.onChanged(nuevas);
                        },
                ),
            ],
          );
        },
      ),
    ],
  );
}

class _SelectorHorarios extends StatefulWidget {
  const _SelectorHorarios({
    required this.horarios,
    required this.habilitado,
    required this.onChanged,
  });

  final List<String> horarios;
  final bool habilitado;
  final ValueChanged<List<String>> onChanged;

  @override
  State<_SelectorHorarios> createState() => _SelectorHorariosState();
}

class _SelectorHorariosState extends State<_SelectorHorarios> {
  static const _dias = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];
  String? _error;

  Future<void> _agregar() async {
    final hoy = DateUtils.dateOnly(DateTime.now());
    final dia = await showDatePicker(
      context: context,
      initialDate: hoy,
      firstDate: hoy,
      lastDate: hoy.add(const Duration(days: 365)),
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      helpText: 'Elige un día para tu horario semanal',
      confirmText: 'Elegir día',
      cancelText: 'Cancelar',
    );
    if (dia == null || !mounted) return;
    final inicio = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
      initialEntryMode: TimePickerEntryMode.dialOnly,
      helpText: 'Hora de inicio',
      confirmText: 'Confirmar hora',
      cancelText: 'Cancelar',
    );
    if (inicio == null || !mounted) return;
    final fin = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: (inicio.hour + 1).clamp(0, 23),
        minute: inicio.minute,
      ),
      initialEntryMode: TimePickerEntryMode.dialOnly,
      helpText: 'Hora de fin',
      confirmText: 'Confirmar hora',
      cancelText: 'Cancelar',
    );
    if (fin == null || !mounted) return;
    if (fin.hour * 60 + fin.minute <= inicio.hour * 60 + inicio.minute) {
      setState(
        () => _error = 'La hora de fin debe ser posterior a la de inicio.',
      );
      return;
    }

    final horario =
        '${_dias[dia.weekday - 1]} ${_textoHora(inicio)} - ${_textoHora(fin)}';
    if (widget.horarios.contains(horario)) {
      setState(() => _error = 'Ese horario ya está agregado.');
      return;
    }
    setState(() => _error = null);
    widget.onChanged([...widget.horarios, horario]);
  }

  String _textoHora(TimeOfDay hora) =>
      "${hora.hour.toString().padLeft(2, '0')}:${hora.minute.toString().padLeft(2, '0')}";

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Horarios de trabajo',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const Text('La disponibilidad se repite cada semana.'),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: [
          for (final horario in widget.horarios)
            InputChip(
              label: Text(horario),
              onDeleted: !widget.habilitado
                  ? null
                  : () {
                      setState(() => _error = null);
                      widget.onChanged(
                        widget.horarios
                            .where((actual) => actual != horario)
                            .toList(),
                      );
                    },
            ),
        ],
      ),
      OutlinedButton.icon(
        onPressed: widget.habilitado ? _agregar : null,
        icon: const Icon(Icons.calendar_month),
        label: const Text('Agregar horario'),
      ),
      if (_error != null)
        Text(
          _error!,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
    ],
  );
}
