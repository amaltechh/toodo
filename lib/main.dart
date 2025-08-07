import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'dart:convert';
import 'dart:async';
import 'dart:math';

// =======================================================================
// THEME PROVIDER
// =======================================================================
class ThemeProvider with ChangeNotifier {
  bool _isDarkMode;
  Color _accentColor;

  static final List<Color> accentColors = [
    const Color(0xff00D4E4), Colors.deepPurple, Colors.teal, Colors.amber, Colors.pink
  ];

  ThemeProvider({required bool isDarkMode, required Color accentColor})
      : _isDarkMode = isDarkMode,
        _accentColor = accentColor;

  ThemeData getTheme() => _isDarkMode ? _buildDarkTheme() : _buildLightTheme();
  bool get isDarkMode => _isDarkMode;
  Color get accentColor => _accentColor;

  ThemeData _buildLightTheme() => ThemeData(
    brightness: Brightness.light,
    primaryColor: _accentColor,
    scaffoldBackgroundColor: const Color(0xffF0F7F4),
    fontFamily: 'Poppins',
    useMaterial3: true,
    cardTheme: CardTheme(elevation: 2, color: Colors.white, shadowColor: Colors.black.withOpacity(0.1), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
    colorScheme: ColorScheme.fromSeed(seedColor: _accentColor, brightness: Brightness.light, background: const Color(0xffF0F7F4)),
  );

  ThemeData _buildDarkTheme() => ThemeData(
    brightness: Brightness.dark,
    primaryColor: _accentColor,
    scaffoldBackgroundColor: const Color(0xff161A25),
    fontFamily: 'Poppins',
    useMaterial3: true,
    cardTheme: CardTheme(elevation: 0, color: const Color(0xff1E2333), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(backgroundColor: const Color(0xff1E2333)),
    colorScheme: ColorScheme.fromSeed(seedColor: _accentColor, brightness: Brightness.dark, background: const Color(0xff161A25)),
  );

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', _isDarkMode);
    notifyListeners();
  }

  Future<void> setAccentColor(Color color) async {
    _accentColor = color;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('accentColor', color.value);
    notifyListeners();
  }
}

// =======================================================================
// SETTINGS PROVIDER
// =======================================================================
class SettingsProvider with ChangeNotifier {
  bool _taskReminders = true;
  bool _dailySummary = false;

  bool get taskReminders => _taskReminders;
  bool get dailySummary => _dailySummary;

  SettingsProvider() { _loadSettings(); }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _taskReminders = prefs.getBool('taskReminders') ?? true;
    _dailySummary = prefs.getBool('dailySummary') ?? false;
    notifyListeners();
  }

  Future<void> toggleTaskReminders(bool value) async {
    _taskReminders = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('taskReminders', value);
    notifyListeners();
  }

  Future<void> toggleDailySummary(bool value) async {
    _dailySummary = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dailySummary', value);
    notifyListeners();
  }
}

// =======================================================================
// TODO PROVIDER
// =======================================================================
class TodoProvider with ChangeNotifier {
  List<Todo> _todos = [];
  List<String> _recentActivities = [];

  List<Todo> get todos => _todos;
  List<Todo> get pendingTodos => _todos.where((t) => !t.isDone).toList();
  List<Todo> get completedTodos => _todos.where((t) => t.isDone).toList();
  List<String> get recentActivities => _recentActivities;

  TodoProvider() { _loadData(); }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final todosString = prefs.getString('todos') ?? '[]';
    _todos = List<Todo>.from(jsonDecode(todosString).map((item) => Todo.fromMap(item)));
    _recentActivities = prefs.getStringList('recentActivities') ?? [];
    notifyListeners();
  }

  Future<void> _saveAndNotify() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('todos', jsonEncode(_todos.map((todo) => todo.toMap()).toList()));
    await prefs.setStringList('recentActivities', _recentActivities);
    notifyListeners();
  }

  void _logActivity(String activity) {
    _recentActivities.insert(0, activity);
    if (_recentActivities.length > 5) _recentActivities = _recentActivities.sublist(0, 5);
  }

  void addTodo(String text, Priority priority) {
    if (text.isNotEmpty) {
      final newTodo = Todo(id: DateTime.now().toString(), text: text, priority: priority);
      _todos.insert(0, newTodo);
      _logActivity("Added: ${text.substring(0, min(text.length, 25))}");
      _saveAndNotify();
    }
  }

  void toggleTodoStatus(Todo todo) {
    todo.isDone = !todo.isDone;
    if (todo.isDone) _logActivity("Completed: ${todo.text.substring(0, min(todo.text.length, 25))}");
    _saveAndNotify();
  }

  void removeTodo(Todo todo) {
    final index = _todos.indexOf(todo);
    if (index != -1) {
      _todos.removeAt(index);
      _saveAndNotify();
    }
  }

   Future<void> clearAllData() async {
    _todos.clear();
    _recentActivities.clear();
    await _saveAndNotify();
  }
}

// =======================================================================
// MODELS AND MAIN FUNCTION
// =======================================================================
enum Priority { low, medium, high }

class Todo {
  String id;
  String text;
  bool isDone;
  Priority priority;

  Todo({required this.id, required this.text, this.isDone = false, this.priority = Priority.medium});
  
  factory Todo.fromMap(Map<String, dynamic> map) => Todo(
    id: map['id'],
    text: map['text'],
    isDone: map['isDone'],
    priority: Priority.values[map['priority'] ?? 1],
  );

  Map<String, dynamic> toMap() => {'id': id, 'text': text, 'isDone': isDone, 'priority': priority.index};
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final isDarkMode = prefs.getBool('isDarkMode') ?? true;
  final accentColorValue = prefs.getInt('accentColor') ?? const Color(0xff00D4E4).value;

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider(isDarkMode: isDarkMode, accentColor: Color(accentColorValue))),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => TodoProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    return MaterialApp(
      title: 'TaskMaster',
      theme: themeProvider.getTheme(),
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
// =======================================================================
// SPLASH & MAIN NAVIGATION
// =======================================================================
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(vsync: this, duration: const Duration(seconds: 2));
    _fadeAnimation = CurvedAnimation(parent: _animationController, curve: Curves.easeIn);
    _animationController.forward();
    Timer(const Duration(seconds: 3), () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (context) => const MainScreen())));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff161A25),
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.rocket_launch_rounded, size: 100, color: Color(0xff00D4E4)),
              const SizedBox(height: 20),
              Text('TaskMaster', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white.withOpacity(0.9))),
            ],
          ),
        ),
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  final PageController _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onTabChange(int index) {
    if (_selectedIndex == index) return;
    setState(() => _selectedIndex = index);
    _pageController.jumpToPage(index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        controller: _pageController,
        onPageChanged: (index) => setState(() => _selectedIndex = index),
        children: const <Widget>[MenuScreen(), TodoListScreen(), SettingsScreen()],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).bottomNavigationBarTheme.backgroundColor ?? Theme.of(context).cardColor,
          boxShadow: [BoxShadow(blurRadius: 20, color: Colors.black.withOpacity(.1))]
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 8.0),
            child: GNav(
              gap: 8,
              activeColor: Theme.of(context).colorScheme.primary,
              iconSize: 24,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              duration: const Duration(milliseconds: 400),
              tabBackgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
              color: Colors.grey,
              tabs: const [
                GButton(icon: Icons.home_rounded, text: 'Home'),
                GButton(icon: Icons.list_alt_rounded, text: 'Tasks'),
                GButton(icon: Icons.settings_rounded, text: 'Settings'),
              ],
              selectedIndex: _selectedIndex,
              onTabChange: _onTabChange,
            ),
          ),
        ),
      ),
    );
  }
}
// =======================================================================
// MENU SCREEN
// =======================================================================
class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final todoProvider = context.watch<TodoProvider>();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => context.read<TodoProvider>()._loadData(),
          child: CustomScrollView(
            slivers: [
              SliverAppBar(
                backgroundColor: Colors.transparent,
                expandedHeight: 100.0,
                flexibleSpace: FlexibleSpaceBar(
                  titlePadding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                  title: Text(_getGreeting(), style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
                ),
              ),
              SliverList(
                delegate: SliverChildListDelegate([
                  _buildProgressCard(context, todoProvider),
                  const SizedBox(height: 30),
                  _buildDailyGoalCard(context, todoProvider),
                  const SizedBox(height: 30),
                  _buildCategorizedTasks(context, todoProvider),
                  const SizedBox(height: 30),
                  _buildRecentActivity(context, todoProvider),
                  const SizedBox(height: 30),
                  _buildInspirationHub(context),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  String _getGreeting() {
    final hour = TimeOfDay.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  Widget _buildProgressCard(BuildContext context, TodoProvider provider) {
    final double percent = provider.todos.isNotEmpty ? provider.completedTodos.length / provider.todos.length : 0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              SizedBox(
                width: 100, height: 100,
                child: CustomPaint(
                  painter: ProgressPainter(percentage: percent, backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1), progressColor: Theme.of(context).colorScheme.primary),
                  child: Center(child: Text("${(percent * 100).toStringAsFixed(0)}%", style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold))),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("${provider.completedTodos.length}/${provider.todos.length} Tasks Done", style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text("You're on the right track. Keep it up!"),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildDailyGoalCard(BuildContext context, TodoProvider provider) {
    const int dailyGoal = 5;
    final double progress = provider.completedTodos.length >= dailyGoal ? 1.0 : provider.completedTodos.length / dailyGoal;
    return _buildSection(
      title: "Daily Goal",
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.flag_circle_rounded, color: Theme.of(context).colorScheme.primary, size: 32),
              const SizedBox(width: 12),
              Text("Complete $dailyGoal tasks", style: const TextStyle(fontWeight: FontWeight.bold)),
              const Spacer(),
              Text("${provider.completedTodos.length}/$dailyGoal", style: const TextStyle(color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(value: progress, minHeight: 12, valueColor: const AlwaysStoppedAnimation<Color>(Colors.green), backgroundColor: Colors.green.withOpacity(0.2)),
          ),
        ],
      )
    );
  }

  Widget _buildCategorizedTasks(BuildContext context, TodoProvider provider) {
    final categories = { "Work": provider.todos.where((t) => t.priority == Priority.high).length, "Personal": provider.todos.where((t) => t.priority == Priority.medium).length, "Shopping": provider.todos.where((t) => t.priority == Priority.low).length };
    return _buildSection(
      title: "Task Categories",
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildCategoryIcon(context, Icons.work_outline_rounded, "Work", categories["Work"]!),
          _buildCategoryIcon(context, Icons.person_outline_rounded, "Personal", categories["Personal"]!),
          _buildCategoryIcon(context, Icons.shopping_bag_outlined, "Shopping", categories["Shopping"]!),
        ],
      ),
    );
  }

  Widget _buildCategoryIcon(BuildContext context, IconData icon, String label, int count) {
    return Column(
      children: [
        CircleAvatar(radius: 28, backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1), child: Icon(icon, color: Theme.of(context).colorScheme.primary)),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text("$count tasks", style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }

  Widget _buildRecentActivity(BuildContext context, TodoProvider provider) {
    return _buildSection(
      title: "Recent Activity",
      child: provider.recentActivities.isEmpty 
          ? const Padding(padding: EdgeInsets.all(16.0), child: Text("No recent activity to show."))
          : Column(
              children: provider.recentActivities.map((activity) => ListTile(
                leading: Icon(
                  activity.startsWith("Completed") ? Icons.check_circle_outline_rounded : Icons.add_circle_outline_rounded,
                  color: activity.startsWith("Completed") ? Colors.green : Theme.of(context).colorScheme.primary
                ),
                title: Text(activity, style: Theme.of(context).textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
              )).toList(),
            ),
    );
  }

  Widget _buildInspirationHub(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.0),
          child: Text("Inspiration Hub", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 150,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            children: [
              _buildQuoteCard("The only way to do great work is to love what you do.", "Steve Jobs", Colors.deepOrange),
              _buildQuoteCard("Success is not final, failure is not fatal: it is the courage to continue that counts.", "Winston Churchill", Colors.indigo),
              _buildQuoteCard("Believe you can and you're halfway there.", "Theodore Roosevelt", Colors.green),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuoteCard(String quote, String author, Color color) {
    return Container(
      width: 250, margin: const EdgeInsets.only(right: 16), padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.format_quote_rounded, color: Colors.white, size: 32),
          const Spacer(),
          Text(quote, style: const TextStyle(color: Colors.white, fontSize: 16, fontStyle: FontStyle.italic)),
          const Spacer(),
          Align(alignment: Alignment.bottomRight, child: Text("- $author", style: TextStyle(color: Colors.white.withOpacity(0.8), fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }
  
  Widget _buildSection({required String title, required Widget child}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: child)),
        ],
      ),
    );
  }
}
// =======================================================================
// SETTINGS SCREEN
// =======================================================================
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _showClearDataDialog(BuildContext context, TodoProvider todoProvider) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: Theme.of(dialogContext).scaffoldBackgroundColor,
          title: const Text("Confirm Deletion"),
          content: const Text("Are you sure you want to delete all tasks and activity? This action cannot be undone."),
          actions: <Widget>[
            TextButton(child: const Text("Cancel"), onPressed: () => Navigator.of(dialogContext).pop()),
            TextButton(
              child: const Text("DELETE", style: TextStyle(color: Colors.redAccent)),
              onPressed: () {
                todoProvider.clearAllData();
                Navigator.of(dialogContext).pop();
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('All data has been deleted.'), backgroundColor: Colors.redAccent));
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final todoProvider = context.read<TodoProvider>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24.0),
          children: [
            Text('Settings', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 30),
            _buildSectionHeader("Appearance"),
            Card(
              child: Column(
                children: [
                  SwitchListTile(title: const Text('Dark Mode'), value: themeProvider.isDarkMode, onChanged: (value) => themeProvider.toggleTheme(), secondary: const Icon(Icons.palette_outlined)),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  _buildAccentColorPicker(context, themeProvider),
                ],
              ),
            ),
            const SizedBox(height: 30),
            _buildSectionHeader("Notifications"),
            Card(child: Column(
              children: [
                SwitchListTile(title: const Text('Task Reminders'), value: settingsProvider.taskReminders, onChanged: (value) => settingsProvider.toggleTaskReminders(value), secondary: const Icon(Icons.notifications_active_outlined)),
                SwitchListTile(title: const Text('Daily Summary'), value: settingsProvider.dailySummary, onChanged: (value) => settingsProvider.toggleDailySummary(value), secondary: const Icon(Icons.summarize_outlined)),
              ],
            )),
            const SizedBox(height: 30),
            _buildSectionHeader("Data & Support"),
             Card(
              child: Column(
                children: [
                  ListTile(leading: const Icon(Icons.delete_forever_outlined, color: Colors.redAccent), title: const Text('Clear All Data', style: TextStyle(color: Colors.redAccent)), onTap: () => _showClearDataDialog(context, todoProvider)),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(leading: const Icon(Icons.privacy_tip_outlined), title: const Text('Privacy Policy'), trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16), onTap: () {}),
                  ListTile(leading: const Icon(Icons.support_agent_outlined), title: const Text('Contact Support'), trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16), onTap: () {}),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildAccentColorPicker(BuildContext context, ThemeProvider themeProvider) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Accent Color", style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: ThemeProvider.accentColors.map((color) => _buildColorCircle(context, color, themeProvider)).toList(),
          )
        ],
      ),
    );
  }

  Widget _buildColorCircle(BuildContext context, Color color, ThemeProvider themeProvider) {
    bool isSelected = themeProvider.accentColor == color;
    return GestureDetector(
      onTap: () => themeProvider.setAccentColor(color),
      child: CircleAvatar(
        radius: 18,
        backgroundColor: color,
        child: isSelected ? const Icon(Icons.check, color: Colors.white) : null,
      ),
    );
  }

  Widget _buildSectionHeader(String title) => Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 4.0),
      child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey)),
    );
}
// =======================================================================
// TODO LIST SCREEN
// =======================================================================
class TodoListScreen extends StatefulWidget {
  const TodoListScreen({super.key});
  @override
  State<TodoListScreen> createState() => _TodoListScreenState();
}

class _TodoListScreenState extends State<TodoListScreen> {
  final TextEditingController _textFieldController = TextEditingController();
  Priority _selectedPriority = Priority.medium;

  void _showTodoBottomSheet({Todo? existingTodo}) {
     _textFieldController.text = existingTodo?.text ?? '';
     _selectedPriority = existingTodo?.priority ?? Priority.medium;
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setModalState) {
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor, borderRadius: const BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20))),
              child: Column(
                mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(existingTodo == null ? 'Add New Task' : 'Edit Task', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  TextField(controller: _textFieldController, autofocus: true, decoration: InputDecoration(hintText: 'What needs to be done?', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))), onSubmitted: (_) => _submit(existingTodo: existingTodo)),
                  const SizedBox(height: 20),
                  Text("Priority", style: Theme.of(context).textTheme.titleSmall),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: Priority.values.map((priority) => ChoiceChip(
                      label: Text(priority.name[0].toUpperCase() + priority.name.substring(1)),
                      selected: _selectedPriority == priority,
                      onSelected: (selected) {
                        setModalState(() => _selectedPriority = priority);
                      },
                      selectedColor: Theme.of(context).colorScheme.primary.withOpacity(0.8),
                      labelStyle: TextStyle(color: _selectedPriority == priority ? Colors.white : null),
                    )).toList(),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.add_task),
                      label: Text(existingTodo == null ? 'ADD TASK' : 'SAVE CHANGES'),
                      style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      onPressed: () => _submit(existingTodo: existingTodo),
                    ),
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _submit({Todo? existingTodo}) {
     if (existingTodo != null) {
        existingTodo.text = _textFieldController.text;
        existingTodo.priority = _selectedPriority;
        context.read<TodoProvider>()._saveAndNotify();
      } else {
        context.read<TodoProvider>().addTodo(_textFieldController.text, _selectedPriority);
      }
      _textFieldController.clear();
      Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final todoProvider = context.watch<TodoProvider>();
    final pending = todoProvider.pendingTodos;
    final completed = todoProvider.completedTodos;
    final total = todoProvider.todos.length;
    final percent = total > 0 ? todoProvider.completedTodos.length / total : 0.0;
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showTodoBottomSheet(),
        tooltip: 'Add task',
        backgroundColor: Theme.of(context).colorScheme.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Add Task", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => todoProvider._loadData(),
          child: CustomScrollView(
            slivers: [
              SliverAppBar(
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                pinned: true,
                expandedHeight: 120.0,
                flexibleSpace: FlexibleSpaceBar(
                  titlePadding: const EdgeInsets.all(24),
                  title: Text("My Tasks", style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
                  background: Padding(
                    padding: const EdgeInsets.only(left: 24, right: 24, bottom: 50),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("${todoProvider.completedTodos.length} of $total tasks completed", style: const TextStyle(color: Colors.grey)),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(value: percent, minHeight: 6, borderRadius: BorderRadius.circular(3)),
                      ],
                    ),
                  ),
                ),
              ),
              if (pending.isEmpty && completed.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.checklist_rtl_rounded, size: 100, color: Colors.grey.shade400),
                        const SizedBox(height: 16),
                        const Text('Add a task to get started.', style: TextStyle(fontSize: 18, color: Colors.grey)),
                      ],
                    ),
                  ),
                ),
              
              ..._buildTaskList("Pending", pending, todoProvider),
              ..._buildTaskList("Completed", completed, todoProvider),
              
              const SliverToBoxAdapter(child: SizedBox(height: 80)),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildTaskList(String title, List<Todo> tasks, TodoProvider provider) {
    if (tasks.isEmpty) return [];
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
          child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey)),
        ),
      ),
      SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final todo = tasks[index];
            return Dismissible(
              key: ValueKey(todo.id),
              onDismissed: (direction) {
                if (direction == DismissDirection.startToEnd) {
                  provider.toggleTodoStatus(todo);
                } else {
                  provider.removeTodo(todo);
                  ScaffoldMessenger.of(context)..removeCurrentSnackBar()..showSnackBar(SnackBar(content: Text("Task '${todo.text}' deleted."), backgroundColor: Colors.redAccent));
                }
              },
              background: _buildDismissibleBackground(isComplete: true),
              secondaryBackground: _buildDismissibleBackground(isComplete: false),
              child: TodoTile(todo: todo, onEdit: () => _showTodoBottomSheet(existingTodo: todo)),
            );
          },
          childCount: tasks.length,
        ),
      ),
    ];
  }

  Widget _buildDismissibleBackground({required bool isComplete}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: isComplete ? Colors.green : Colors.redAccent,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Align(
        alignment: isComplete ? Alignment.centerLeft : Alignment.centerRight,
        child: Icon(isComplete ? Icons.check_circle_outline : Icons.delete_outline, color: Colors.white),
      ),
    );
  }
}
// =======================================================================
// HELPER & CUSTOM WIDGETS
// =======================================================================
class TodoTile extends StatelessWidget {
  final Todo todo;
  final VoidCallback onEdit;
  const TodoTile({super.key, required this.todo, required this.onEdit});

  Color _getPriorityColor(Priority priority) {
    switch (priority) {
      case Priority.high: return Colors.red.shade300;
      case Priority.medium: return Colors.orange.shade300;
      case Priority.low: return Colors.blue.shade300;
    }
  }

  @override
  Widget build(BuildContext context) {
    final todoProvider = context.read<TodoProvider>();
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 5,
            height: 60,
            decoration: BoxDecoration(
              color: _getPriorityColor(todo.priority),
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(15), bottomLeft: Radius.circular(15))
            ),
          ),
          const SizedBox(width: 10),
          CustomCheckbox(
            isChecked: todo.isDone,
            onTap: () => todoProvider.toggleTodoStatus(todo),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(todo.text, style: TextStyle(
              decoration: todo.isDone ? TextDecoration.lineThrough : null,
              color: todo.isDone ? Colors.grey : null,
              fontSize: 16
            )),
          ),
          IconButton(icon: const Icon(Icons.edit_outlined, size: 20, color: Colors.grey), onPressed: onEdit),
        ],
      ),
    );
  }
}

class CustomCheckbox extends StatelessWidget {
  final bool isChecked;
  final VoidCallback onTap;
  const CustomCheckbox({super.key, required this.isChecked, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: isChecked ? Theme.of(context).colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: isChecked ? null : Border.all(color: Colors.grey, width: 2),
        ),
        child: isChecked
            ? const Icon(Icons.check, color: Colors.white, size: 18)
            : null,
      ),
    );
  }
}

class ProgressPainter extends CustomPainter {
  final double percentage;
  final Color backgroundColor;
  final Color progressColor;

  ProgressPainter({required this.percentage, required this.backgroundColor, required this.progressColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paintBackground = Paint()..color = backgroundColor..strokeWidth = 12..style = PaintingStyle.stroke;
    final paintProgress = Paint()..color = progressColor..strokeWidth = 12..strokeCap = StrokeCap.round..style = PaintingStyle.stroke;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width / 2, size.height / 2);

    canvas.drawCircle(center, radius, paintBackground);
    
    double sweepAngle = 2 * pi * percentage;
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), -pi / 2, sweepAngle, false, paintProgress);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class FadeInUp extends StatelessWidget {
  final int delay;
  final Widget child;
  final AnimationController controller;

  const FadeInUp({super.key, required this.delay, required this.child, required this.controller});

  @override
  Widget build(BuildContext context) {
    final animation = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: controller,
        curve: Interval((0.1 * delay), min(1.0, 0.1 * delay + 0.4), curve: Curves.easeOutCubic),
      ),
    );

    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (BuildContext context, Widget? child) {
        return Opacity(
          opacity: animation.value,
          child: Transform.translate(
            offset: Offset(0.0, (1 - animation.value) * 50),
            child: child,
          ),
        );
      },
    );
  }
}