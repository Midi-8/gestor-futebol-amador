import 'package:flutter/material.dart';
import '../models/jogador.dart';
import '../models/convocatoria.dart';

class ConvocatoriasScreen extends StatefulWidget {
  final List<Convocatoria> convocatorias;
  final List<Jogador> plantel;
  final Function(Convocatoria convocatoria) onConvocatoriaCreated;

  const ConvocatoriasScreen({
    super.key,
    required this.convocatorias,
    required this.plantel,
    required this.onConvocatoriaCreated,
  });

  @override
  State<ConvocatoriasScreen> createState() => _ConvocatoriasScreenState();
}

class _ConvocatoriasScreenState extends State<ConvocatoriasScreen> {
  // Formatar Data (DD/MM/YYYY)
  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  // Abrir detalhes de uma convocatória
  void _showConvocatoriaDetails(Convocatoria convocatoria) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          minChildSize: 0.5,
          expand: false,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'vs. ${convocatoria.adversario}',
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Jogo em: ${_formatDate(convocatoria.data)}',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      Chip(
                        label: Text('${convocatoria.jogadores.length} Convocados'),
                        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  Text(
                    'Jogadores Selecionados',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      itemCount: convocatoria.jogadores.length,
                      itemBuilder: (context, index) {
                        final jogador = convocatoria.jogadores[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                            child: Text(
                              '#${jogador.numero}',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          title: Text(
                            jogador.nome,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(jogador.posicao),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // Abrir diálogo de criação de convocatória
  void _showCreateConvocatoriaDialog() {
    String adversario = '';
    DateTime? dataSelecionada;
    List<Jogador> jogadoresSelecionados = [];

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Nova Convocatória'),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Adversário
                      TextField(
                        decoration: const InputDecoration(
                          labelText: 'Adversário',
                          hintText: 'Ex: Estrela da Amadora',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (val) {
                          adversario = val;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Escolher Data
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            dataSelecionada == null
                                ? 'Nenhuma data selecionada'
                                : 'Data: ${_formatDate(dataSelecionada!)}',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          ElevatedButton.icon(
                            onPressed: () async {
                              final data = await showDatePicker(
                                context: context,
                                initialDate: DateTime.now(),
                                firstDate: DateTime.now().subtract(const Duration(days: 365)),
                                lastDate: DateTime.now().add(const Duration(days: 365)),
                              );
                              if (data != null) {
                                setDialogState(() {
                                  dataSelecionada = data;
                                });
                              }
                            },
                            icon: const Icon(Icons.calendar_today, size: 16),
                            label: const Text('Escolher'),
                          ),
                        ],
                      ),
                      const Divider(height: 32),

                      // Selecionar Jogadores
                      Text(
                        'Selecionar Jogadores (${jogadoresSelecionados.length})',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      if (widget.plantel.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16.0),
                          child: Center(
                            child: Text(
                              'Nenhum jogador no plantel',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                        )
                      else
                        Container(
                          height: 250,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: widget.plantel.length,
                            separatorBuilder: (c, i) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final jogador = widget.plantel[index];
                              final isSelected = jogadoresSelecionados.contains(jogador);

                              return CheckboxListTile(
                                activeColor: Theme.of(context).colorScheme.primary,
                                title: Text(
                                  jogador.nome,
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text('#${jogador.numero} - ${jogador.posicao}'),
                                value: isSelected,
                                onChanged: (bool? checked) {
                                  setDialogState(() {
                                    if (checked == true) {
                                      jogadoresSelecionados.add(jogador);
                                    } else {
                                      jogadoresSelecionados.remove(jogador);
                                    }
                                  });
                                },
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () {
                    // Validações básicas
                    if (adversario.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Por favor, indique o adversário')),
                      );
                      return;
                    }
                    if (dataSelecionada == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Por favor, selecione uma data')),
                      );
                      return;
                    }
                    if (jogadoresSelecionados.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Por favor, selecione pelo menos 1 jogador')),
                      );
                      return;
                    }

                    // Criar
                    final novaConvocatoria = Convocatoria(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      adversario: adversario.trim(),
                      data: dataSelecionada!,
                      jogadores: List.from(jogadoresSelecionados),
                    );

                    widget.onConvocatoriaCreated(novaConvocatoria);
                    Navigator.of(context).pop();
                  },
                  child: const Text('Gravar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Convocatórias'),
        centerTitle: true,
      ),
      body: widget.convocatorias.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.assignment_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'Nenhuma convocatória registada',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16.0),
              itemCount: widget.convocatorias.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final convocatoria = widget.convocatorias[index];

                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                    borderRadius: const BorderRadius.all(Radius.circular(16)),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: Icon(
                        Icons.assignment,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                    title: Text(
                      'vs. ${convocatoria.adversario}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text('Data: ${_formatDate(convocatoria.data)}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Chip(
                          label: Text(
                            '${convocatoria.jogadores.length} conv.',
                            style: const TextStyle(fontSize: 12),
                          ),
                          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.chevron_right, size: 20, color: Colors.grey),
                      ],
                    ),
                    onTap: () => _showConvocatoriaDetails(convocatoria),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateConvocatoriaDialog,
        tooltip: 'Criar Convocatória',
        child: const Icon(Icons.add),
      ),
    );
  }
}
