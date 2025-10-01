// import 'dart:ffi';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized(); //garante que tudo esteja pronto ao carregar
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

// Define o tema do aplicativo e diz que a página inicial será ListPage.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lista',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const ListPage(),
    );
  }
}

// ListPage é um StatefulWidget porque a lista vai mudar (quando tarefas forem adicionadas).
class ListPage extends StatefulWidget {
  const ListPage({super.key});

  @override
  State<ListPage> createState() => _ListPageState();
}

// _listControl: Controla o texto digitado no campo de nova tarefa.

// _list: Referência à coleção tarefas no Firestore.
class _ListPageState extends State<ListPage> {
  final TextEditingController _listControl = TextEditingController();
  final CollectionReference _list = FirebaseFirestore.instance.collection(
    'tarefas',
  );

  //   "titulo": texto digitado.

  // "times": timestamp atual (para ordenação).
  Future<void> _addList() async {
    if (_listControl.text.isNotEmpty) {
      await _list.add({"titulo": _listControl.text, "times": Timestamp.now()});
      _listControl.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Scaffold: Estrutura básica da tela.

    // AppBar: Barra superior com título "Tarefas".
    return Scaffold(
      appBar: AppBar(title: const Text('Tarefas')),
      body: Column(
        children: [
          // TextField: Campo de texto para digitar a tarefa.
          // IconButton: Botão com ícone de "+" que chama _addList.
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _listControl,
                    decoration: const InputDecoration(labelText: 'Nova Tarefa'),
                  ),
                ),
                IconButton(icon: const Icon(Icons.add), onPressed: _addList),
              ],
            ),
          ),
          // StreamBuilder: Escuta em tempo real os dados do Firestore.

          // orderBy('times', descending: true): Ordena os dados do mais novo para o mais antigo.

          // Quando os dados mudam no Firestore, a lista se atualiza automaticamente.

          // Cada item é exibido como um ListTile dentro de um Card.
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
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        child: ListTile(
                          title: Text(documentSnapshot['titulo']),
                          subtitle: Text(documentSnapshot['status']),
                          trailing: IconButton(
                            icon: Icon(Icons.delete, color: Colors.red),
                            onPressed: () async {
                              await FirebaseFirestore.instance
                                  .collection('tarefas')
                                  .doc(
                                    'tarefas.id',
                                  ) // task.id é o ID do documento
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
