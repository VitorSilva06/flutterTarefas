import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lista de Tarefas',
      theme: ThemeData(primarySwatch: Colors.indigo, useMaterial3: true),
      home: const ListPage(),
    );
  }
}

class ListPage extends StatefulWidget {
  const ListPage({super.key});

  @override
  State<ListPage> createState() => _ListPageState();
}

class _ListPageState extends State<ListPage> {
  final TextEditingController _listControl = TextEditingController();
  final CollectionReference _list = FirebaseFirestore.instance.collection(
    'tarefas',
  );

  // Valores fixos para o status
  final List<String> statusOptions = ['pendente', 'em andamento', 'concluída'];
  // Status inicial para o campo de nova tarefa
  String _statusSelecionado = 'pendente';

  // Adiciona a tarefa ao Firestore
  Future<void> _addList() async {
    if (_listControl.text.isNotEmpty) {
      await _list.add({
        "titulo": _listControl.text,
        "times": Timestamp.now(),
        'status': _statusSelecionado,
      });
      _listControl.clear();
    }
  }

  // Atualiza o campo 'status' da tarefa no Firestore
  Future<void> _updateList(String docId, String newStatus) async {
    await _list.doc(docId).update({'status': newStatus});
  }

  // Abre um modal para atualizar a tarefa
  void _showUpdateModal(DocumentSnapshot documentSnapshot) {
    // Pega o valor atual do título e status de forma segura
    final currentTitle = _safeGet(documentSnapshot, 'titulo', 'Sem Título');
    String currentStatus = _safeGet(documentSnapshot, 'status', 'pendente');

    // Controlador para o título no modal (permite edição do título também, opcional)
    final titleController = TextEditingController(text: currentTitle);

    // Variável temporária para armazenar o status selecionado no modal
    String tempSelectedStatus = currentStatus;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Permite que o modal ocupe mais espaço
      builder: (BuildContext context) {
        // Usa StateBuilder para que o Dropdown mude dentro do Modal
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setStateModal) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                top: 20,
                left: 20,
                right: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Atualizar Tarefa',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),

                  // Campo para editar o Título
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Título da Tarefa',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Dropdown para escolher e atualizar o Status
                  DropdownButtonFormField<String>(
                    value: tempSelectedStatus,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                      border: OutlineInputBorder(),
                    ),
                    items: statusOptions
                        .map(
                          (status) => DropdownMenuItem(
                            value: status,
                            child: Text(status),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      setStateModal(() {
                        tempSelectedStatus = value!;
                      });
                    },
                  ),
                  const SizedBox(height: 20),

                  // Botão Salvar
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(
                        50,
                      ), // Botão de largura total
                      backgroundColor: Colors.indigo,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () async {
                      // 1. Atualiza o status
                      await _updateList(
                        documentSnapshot.id,
                        tempSelectedStatus,
                      );

                      // 2. Atualiza o título (se tiver mudado)
                      if (titleController.text != currentTitle) {
                        await _list.doc(documentSnapshot.id).update({
                          'titulo': titleController.text,
                        });
                      }

                      Navigator.pop(context); // Fecha o modal
                    },
                    child: const Text('Salvar Alterações'),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // Acesso seguro aos campos usando try-catch
  String _safeGet(DocumentSnapshot document, String field, String fallback) {
    try {
      final value = document.get(field);
      return value?.toString() ?? fallback;
    } catch (e) {
      return fallback;
    }
  }

  // Função para obter a cor do status
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'concluída':
        return Colors.green;
      case 'em andamento':
        return Colors.blue;
      default: // 'pendente' ou não encontrado
        return Colors.red;
    }
  }

  // Estilo de Borda Comum para os campos de entrada
  final OutlineInputBorder _borderStyle = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: Colors.indigo, width: 1.5),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lista de Tarefas'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                // Campo para nova tarefa
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _listControl,
                    decoration: InputDecoration(
                      labelText: 'Nova Tarefa',
                      border: _borderStyle,
                      enabledBorder: _borderStyle.copyWith(
                        borderSide: const BorderSide(color: Colors.grey),
                      ),
                      focusedBorder: _borderStyle,
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                // Dropdown para o status da nova tarefa
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    value: _statusSelecionado,
                    decoration: InputDecoration(
                      labelText: 'Status',
                      border: _borderStyle,
                      enabledBorder: _borderStyle.copyWith(
                        borderSide: const BorderSide(color: Colors.grey),
                      ),
                      focusedBorder: _borderStyle,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 15,
                      ),
                    ),
                    items: statusOptions
                        .map(
                          (status) => DropdownMenuItem(
                            value: status,
                            child: Text(status),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      setState(() {
                        _statusSelecionado = value!;
                      });
                    },
                  ),
                ),

                const SizedBox(width: 8),

                // Botão adicionar
                Container(
                  decoration: BoxDecoration(
                    color: Colors.indigo,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.add, color: Colors.white),
                    onPressed: _addList,
                  ),
                ),
              ],
            ),
          ),

          // Lista de Tarefas
          Expanded(
            child: StreamBuilder(
              stream: _list.orderBy('times', descending: true).snapshots(),
              builder: (context, AsyncSnapshot<QuerySnapshot> streamSnapshot) {
                if (streamSnapshot.hasData) {
                  return ListView.builder(
                    itemCount: streamSnapshot.data!.docs.length,
                    itemBuilder: (context, index) {
                      final DocumentSnapshot documentSnapshot =
                          streamSnapshot.data!.docs[index];

                      final titulo = _safeGet(
                        documentSnapshot,
                        'titulo',
                        'Sem Título',
                      );
                      final status = _safeGet(
                        documentSnapshot,
                        'status',
                        'pendente',
                      );

                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          // Ação ao clicar: abre o modal de atualização
                          onTap: () => _showUpdateModal(documentSnapshot),
                          title: Text(
                            titulo,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            status,
                            style: TextStyle(
                              color: _getStatusColor(status),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () async {
                              await FirebaseFirestore.instance
                                  .collection('tarefas')
                                  .doc(documentSnapshot.id)
                                  .delete();
                            },
                          ),
                        ),
                      );
                    },
                  );
                }
                return const Center(child: CircularProgressIndicator());
              },
            ),
          ),
        ],
      ),
    );
  }
}
