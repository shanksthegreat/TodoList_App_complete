import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart'; // Para sa date
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'To Do List',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal).copyWith(
          secondary: Colors.orange, // Accent color using secondary
        ),
        useMaterial3: true,
        primaryColor: Colors.teal, // Primary color
        textTheme: const TextTheme(
          displayLarge: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Colors.black), // Title text style
          displayMedium: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black), // Subtitle text style
          bodyLarge: TextStyle(fontSize: 18, color: Colors.black), // Default text style
        ),
        inputDecorationTheme: const InputDecorationTheme(
          labelStyle: TextStyle(color: Colors.teal, fontSize: 18), // Label color and size
          border: OutlineInputBorder(borderSide: BorderSide(color: Colors.teal)), // Input border color
        ),
        buttonTheme: const ButtonThemeData(
          buttonColor: Colors.teal, // Button color
          textTheme: ButtonTextTheme.primary, // Button text color
        ),
      ),
      home: const TodoListScreen(),
    );
  }
}

class TodoListScreen extends StatefulWidget {
  const TodoListScreen({super.key});

  @override
  State<TodoListScreen> createState() => _TodoListScreenState();
}

class _TodoListScreenState extends State<TodoListScreen> {
  final TextEditingController _taskController = TextEditingController();
  final CollectionReference _todosCollection = FirebaseFirestore.instance.collection('todos');

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }

  // This is the method to add the task to Firebase
  Future<void> _addTask() async {
    if (_taskController.text.trim().isEmpty) return;

    var now = DateTime.now();
    var formatter = DateFormat('MM-dd-yyyy'); // format the date
    String formattedDate = formatter.format(now);

    try {
      await _todosCollection.add({
        'task': _taskController.text.trim(),
        'completed': false,
        'createdAt': FieldValue.serverTimestamp(),
        'dateAdded': formattedDate,
      });
      _taskController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Task Added Successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  // Method to toggle task completion
  Future<void> _toggleTaskCompletion(String docId, bool currentStatus) async {
    try {
      await _todosCollection.doc(docId).update({
        'completed': !currentStatus,
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  // Method to delete a task
  Future<void> _deleteTask(String docId) async {
    try {
      await _todosCollection.doc(docId).delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Task Deleted')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Padding(
          padding: EdgeInsets.only(left: 16.0),
          child: Text('My To-Do List App'),
        ),
        backgroundColor: Theme.of(context).primaryColor, // Background color of the AppBar
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            // Task Input Field
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: TextField(
                controller: _taskController,
                decoration: const InputDecoration(
                  labelText: 'Enter task',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            // Add Task Button
            ElevatedButton(
              onPressed: _addTask, // Correctly referenced _addTask here
              child: const Text('Add Task'),
            ),
            // Task List
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _todosCollection.snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  final tasks = snapshot.data?.docs ?? [];

                  return ListView.builder(
                    itemCount: tasks.length,
                    itemBuilder: (context, index) {
                      final task = tasks[index];
                      final taskName = task['task'];
                      final completed = task['completed'] ?? false;
                      final docId = task.id;

                      return ListTile(
                        title: Text(taskName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w500)),
                        leading: Checkbox(
                          value: completed,
                          onChanged: (value) {
                            _toggleTaskCompletion(docId, completed);
                          },
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => _deleteTask(docId),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
