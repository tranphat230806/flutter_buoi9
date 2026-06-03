import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Thực Hành SQLite',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      home: const MainMenuScreen(),
    );
  }
}

// MÀN HÌNH MENU CHÍNH ĐỂ CHỌN BÀI TẬP
class MainMenuScreen extends StatelessWidget {
  const MainMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu Thực Hành SQLite'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            ElevatedButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TaskScreen())),
              child: const Text('Bài mẫu + Bài tập 1: Quản lý công việc & Chi tiết'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SinhVienScreen())),
              child: const Text('Bài tập 2: Quản lý sinh viên'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChiTieuScreen())),
              child: const Text('Bài tập về nhà 1: Quản lý chi tiêu cá nhân'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginRegisterScreen())),
              child: const Text('Bài tập về nhà 2: Đăng nhập & Đăng ký'),
            ),
          ],
        ),
      ),
    );
  }
}


// ==========================================
// THÀNH PHẦN CHUNG: DATABASE HELPER
// ==========================================
class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._int();
  static Database? _database;

  DatabaseHelper._int();
  factory DatabaseHelper() => _instance;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = p.join(await getDatabasesPath(), 'app_database.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        // Bảng công việc (Bài mẫu + BT1)
        await db.execute('''
          CREATE TABLE tasks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT,
            description TEXT,
            isCompleted INTEGER
          )
        ''');
        // Bảng sinh viên (BT2)
        await db.execute('''
          CREATE TABLE sinhvien (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT,
            email TEXT
          )
        ''');
        // Bảng chi tiêu (BT Về nhà 1)
        await db.execute('''
          CREATE TABLE chitieu (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            content TEXT,
            amount REAL,
            note TEXT
          )
        ''');
        // Bảng tài khoản (BT Về nhà 2)
        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            email TEXT UNIQUE,
            password TEXT
          )
        ''');
      },
    );
  }
}


// ==========================================
// PHẦN 1: BÀI MẪU + BÀI TẬP 1 (QUẢN LÝ CÔNG VIỆC)
// ==========================================

// Model Task
class Task {
  int id;
  String title;
  String description;
  bool isCompleted;

  Task({required this.id, required this.title, required this.description, this.isCompleted = false});

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'isCompleted': isCompleted ? 1 : 0,
    };
  }

  factory Task.fromMap(Map<String, dynamic> map) {
    return Task(
      id: map['id'],
      title: map['title'],
      description: map['description'],
      isCompleted: map['isCompleted'] == 1,
    );
  }
}

// Controller Task
class TaskController {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  Future<void> insertTask(Task task) async {
    final db = await _dbHelper.database;
    await db.insert('tasks', task.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateTask(Task task) async {
    final db = await _dbHelper.database;
    await db.update('tasks', task.toMap(), where: 'id = ?', whereArgs: [task.id]);
  }

  Future<void> deleteTask(int id) async {
    final db = await _dbHelper.database;
    await db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Task>> fetchTasks() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('tasks');
    return maps.map((obj) => Task.fromMap(obj)).toList();
  }
}

// UI TaskScreen (Danh sách công việc)
class TaskScreen extends StatefulWidget {
  const TaskScreen({super.key});

  @override
  State<TaskScreen> createState() => _TaskScreenState();
}

class _TaskScreenState extends State<TaskScreen> {
  List<Task> _tasks = [];
  final TaskController _taskController = TaskController();
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchTasks();
  }

  Future<void> _fetchTasks() async {
    final tasks = await _taskController.fetchTasks();
    setState(() {
      _tasks = tasks;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Task List'), backgroundColor: Colors.blue, foregroundColor: Colors.white),
      body: Padding(
        padding: const EdgeInsets.all(15.0),
        child: Column(
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: descriptionController,
              decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      if (titleController.text.isEmpty) return;
                      Task newTask = Task(
                        id: _tasks.isNotEmpty ? _tasks.last.id + 1 : 1,
                        title: titleController.text,
                        description: descriptionController.text,
                      );
                      _taskController.insertTask(newTask).then((_) {
                        _fetchTasks();
                        titleController.clear();
                        descriptionController.clear();
                      });
                    },
                    child: const Text('Add Task'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      if (_tasks.isNotEmpty) {
                        _taskController.deleteTask(_tasks.last.id).then((_) => _fetchTasks());
                      }
                    },
                    child: const Text("Delete Task"),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Expanded(
              child: ListView.builder(
                itemCount: _tasks.length,
                itemBuilder: (context, index) {
                  final task = _tasks[index];
                  return Card(
                    color: task.isCompleted ? Colors.green[100] : Colors.white,
                    child: ListTile(
                      title: Text(task.title),
                      subtitle: Text(task.description),
                      trailing: const Icon(Icons.edit),
                      onTap: () async {
                        // Chuyển sang màn hình Chi tiết (Bài tập 1)
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => TaskDetailScreen(task: task)),
                        );
                        if (result == true) {
                          _fetchTasks(); // Reload lại dữ liệu khi quay về
                        }
                      },
                    ),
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

// UI TaskDetailScreen (Bài tập 1 tại lớp)
class TaskDetailScreen extends StatefulWidget {
  final Task task;
  const TaskDetailScreen({super.key, required this.task});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  late bool _isCompleted;
  final TaskController _taskController = TaskController();

  @override
  void initState() {
    super.initState();
    _isCompleted = widget.task.isCompleted;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Details'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context, true),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Title', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Text(widget.task.title, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 20),
            const Text('Description', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Text(widget.task.description, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 20),
            Row(
              children: [
                Checkbox(
                  value: _isCompleted,
                  onChanged: (value) {
                    setState(() {
                      _isCompleted = value ?? false;
                    });
                    widget.task.isCompleted = _isCompleted;
                    // Cập nhật ngay vào DB khi tích chọn
                    _taskController.updateTask(widget.task);
                  },
                ),
                const Text('Completed', style: TextStyle(fontSize: 16)),
              ],
            )
          ],
        ),
      ),
    );
  }
}


// ==========================================
// PHẦN 2: BÀI TẬP 2 TẠI LỚP (QUẢN LÝ SINH VIÊN)
// ==========================================

// Model SinhVien
class SinhVien {
  final int? id;
  final String name;
  String email;

  SinhVien({this.id, required this.name, required this.email});

  Map<String, dynamic> toMap() {
    return {'id': id, 'name': name, 'email': email};
  }

  factory SinhVien.fromMap(Map<String, dynamic> map) {
    return SinhVien(id: map['id'], name: map['name'], email: map['email']);
  }
}

// UI Chính Quản Lý Sinh Viên
class SinhVienScreen extends StatefulWidget {
  const SinhVienScreen({super.key});

  @override
  State<SinhVienScreen> createState() => _SinhVienScreenState();
}

class _SinhVienScreenState extends State<SinhVienScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<SinhVien> _allSinhVien = [];
  List<SinhVien> _filteredSinhVien = [];
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSinhVien();
  }

  Future<void> _loadSinhVien() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('sinhvien');
    setState(() {
      _allSinhVien = maps.map((e) => SinhVien.fromMap(e)).toList();
      _filteredSinhVien = _allSinhVien;
    });
  }

  void _filterStudents(String query) {
    setState(() {
      _filteredSinhVien = _allSinhVien
          .where((sv) => sv.name.toLowerCase().contains(query.toLowerCase()) || sv.email.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  // Hộp thoại thêm sinh viên (Bottom Sheet hoặc Dialog)
  void _showAddStudentDialog() {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Thêm Sinh Viên'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Tên Sinh Viên')),
            TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.isEmpty || emailCtrl.text.isEmpty) return;
              final db = await _dbHelper.database;
              await db.insert('sinhvien', {'name': nameCtrl.text, 'email': emailCtrl.text});
              _loadSinhVien();
              Navigator.pop(context);
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  // Hộp thoại/Màn hình cập nhật thông tin chi tiết
  void _showDetailDialog(SinhVien sv) {
    final nameCtrl = TextEditingController(text: sv.name);
    final emailCtrl = TextEditingController(text: sv.email);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Thông tin chi tiết của sinh viên'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dữ liệu: ${sv.id} ${sv.name}', style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 10),
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Tên Sinh Viên')),
            TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () async {
              final db = await _dbHelper.database;
              await db.update('sinhvien', {'name': nameCtrl.text, 'email': emailCtrl.text}, where: 'id = ?', whereArgs: [sv.id]);
              _loadSinhVien();
              Navigator.pop(context);
            },
            child: const Text('Cập nhật'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý Sinh Viên'), backgroundColor: Colors.amber),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Tìm kiếm sinh viên...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: _filterStudents,
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.builder(
                itemCount: _filteredSinhVien.length,
                itemBuilder: (context, index) {
                  final sv = _filteredSinhVien[index];
                  return ListTile(
                    title: Text(sv.name),
                    subtitle: Text(sv.email),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () async {
                        final db = await _dbHelper.database;
                        await db.delete('sinhvien', where: 'id = ?', whereArgs: [sv.id]);
                        _loadSinhVien();
                      },
                    ),
                    onTap: () => _showDetailDialog(sv),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddStudentDialog,
        backgroundColor: Colors.amber,
        child: const Icon(Icons.add),
      ),
    );
  }
}


// ==========================================
// PHẦN 3: BÀI TẬP VỀ NHÀ 1 (QUẢN LÝ CHI TIÊU CÁ NHÂN)
// ==========================================
class ChiTieuScreen extends StatefulWidget {
  const ChiTieuScreen({super.key});

  @override
  State<ChiTieuScreen> createState() => _ChiTieuScreenState();
}

class _ChiTieuScreenState extends State<ChiTieuScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<Map<String, dynamic>> _listChiTieu = [];
  final _contentCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadChiTieu();
  }

  Future<void> _loadChiTieu() async {
    final db = await _dbHelper.database;
    final data = await db.query('chitieu', orderBy: 'id DESC');
    setState(() {
      _listChiTieu = data;
    });
  }

  Future<void> _addChiTieu() async {
    if (_contentCtrl.text.isEmpty || _amountCtrl.text.isEmpty) return;
    final db = await _dbHelper.database;
    await db.insert('chitieu', {
      'content': _contentCtrl.text,
      'amount': double.tryParse(_amountCtrl.text) ?? 0.0,
      'note': _noteCtrl.text,
    });
    _contentCtrl.clear();
    _amountCtrl.clear();
    _noteCtrl.clear();
    _loadChiTieu();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý chi tiêu'), backgroundColor: Colors.green, foregroundColor: Colors.white),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            TextField(controller: _contentCtrl, decoration: const InputDecoration(labelText: 'Nội dung chi tiêu')),
            TextField(controller: _amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Số tiền')),
            TextField(controller: _noteCtrl, decoration: const InputDecoration(labelText: 'Ghi chú')),
            const SizedBox(height: 10),
            ElevatedButton(onPressed: _addChiTieu, style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white), child: const Text('Thêm chi tiêu')),
            const Divider(height: 30),
            Expanded(
              child: ListView.builder(
                itemCount: _listChiTieu.length,
                itemBuilder: (context, index) {
                  final item = _listChiTieu[index];
                  return Card(
                    child: ListTile(
                      title: Text('${item['content']} - ${item['amount']}đ'),
                      subtitle: Text('Ghi chú: ${item['note']}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () async {
                          final db = await _dbHelper.database;
                          await db.delete('chitieu', where: 'id = ?', whereArgs: [item['id']]);
                          _loadChiTieu();
                        },
                      ),
                    ),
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


// ==========================================
// PHẦN 4: BÀI TẬP VỀ NHÀ 2 (ĐĂNG NHẬP & ĐĂNG KÝ)
// ==========================================
class LoginRegisterScreen extends StatefulWidget {
  const LoginRegisterScreen({super.key});

  @override
  State<LoginRegisterScreen> createState() => _LoginRegisterScreenState();
}

class _LoginRegisterScreenState extends State<LoginRegisterScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  // Hàm Đăng ký tài khoản
  Future<void> _register() async {
    if (_emailCtrl.text.isEmpty || _passwordCtrl.text.isEmpty) {
      _showMessage('Vui lòng nhập đầy đủ thông tin');
      return;
    }
    try {
      final db = await _dbHelper.database;
      await db.insert('users', {
        'email': _emailCtrl.text,
        'password': _passwordCtrl.text,
      });
      _showMessage('Đăng ký tài khoản thành công!');
    } catch (e) {
      _showMessage('Email này đã tồn tại hoặc có lỗi xảy ra!');
    }
  }

  // Hàm Đăng nhập người dùng
  Future<void> _signIn() async {
    if (_emailCtrl.text.isEmpty || _passwordCtrl.text.isEmpty) {
      _showMessage('Vui lòng nhập đầy đủ thông tin');
      return;
    }
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> res = await db.query(
      'users',
      where: 'email = ? AND password = ?',
      whereArgs: [_emailCtrl.text, _passwordCtrl.text],
    );

    if (res.isNotEmpty) {
      _showMessage('Đăng nhập thành công!');
    } else {
      _showMessage('Đăng nhập thất bại: Sai email hoặc mật khẩu!');
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sign In / Register'), backgroundColor: Colors.purple, foregroundColor: Colors.white),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextField(
                  controller: _emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email', hintText: 'Value', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: _passwordCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password', hintText: 'Value', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 25),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _signIn,
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white),
                        child: const Text('Sign in'),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _register,
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.grey[300], foregroundColor: Colors.black),
                        child: const Text('Register'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}