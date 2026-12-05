import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ShinguQuickFinderApp());
}

class ShinguQuickFinderApp extends StatelessWidget {
  const ShinguQuickFinderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '신구대 빠른 강의실 조회기',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E40AF)),
        useMaterial3: true,
      ),
      builder: (context, child) {
        return Container(
          color: Colors.grey.shade200,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: child!,
            ),
          ),
        );
      },
      home: const HomeScreen(),
    );
  }
}

class ClassInfo {
  final String id;
  final String subjectName;
  final String dayOfWeek;
  final String startTime;
  final String location;
  final String professorName;
  final String professorEmail;

  ClassInfo({
    required this.id,
    required this.subjectName,
    required this.dayOfWeek,
    required this.startTime,
    required this.location,
    required this.professorName,
    required this.professorEmail,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'subjectName': subjectName,
        'dayOfWeek': dayOfWeek,
        'startTime': startTime,
        'location': location,
        'professorName': professorName,
        'professorEmail': professorEmail,
      };

  factory ClassInfo.fromJson(Map<String, dynamic> json) => ClassInfo(
        id: json['id'] as String,
        subjectName: json['subjectName'] as String,
        dayOfWeek: json['dayOfWeek'] as String,
        startTime: json['startTime'] as String,
        location: json['location'] as String,
        professorName: json['professorName'] as String,
        professorEmail: json['professorEmail'] as String,
      );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  static String getTodayDayOfWeek() {
    final weekday = DateTime.now().weekday;
    const dayMap = {1: '월', 2: '화', 3: '수', 4: '목', 5: '금'};
    return dayMap[weekday] ?? '월';
  }

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const String _storageKey = 'shingu_saved_classes';
  final List<ClassInfo> _classes = [];
  final TextEditingController _searchController = TextEditingController();
  late String _selectedDay;
  final List<String> _days = ['월', '화', '수', '목', '금'];
  String _searchQuery = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _selectedDay = HomeScreen.getTodayDayOfWeek();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim();
      });
    });
    _loadClasses();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadClasses() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_storageKey);
    if (jsonString != null && jsonString.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(jsonString) as List<dynamic>;
        _classes.clear();
        for (final item in decoded) {
          _classes.add(ClassInfo.fromJson(item as Map<String, dynamic>));
        }
      } catch (e) {
        debugPrint('수업 목록 로드 오류: $e');
      }
    }
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveClasses() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(_classes.map((c) => c.toJson()).toList());
    await prefs.setString(_storageKey, jsonString);
  }

  void _copyEmail(String email) {
    Clipboard.setData(ClipboardData(text: email));
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$email 복사되었습니다.'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _navigateToAddScreen() async {
    final newClass = await Navigator.push<ClassInfo>(
      context,
      MaterialPageRoute(
        builder: (context) => ClassFormScreen(initialDay: _selectedDay),
      ),
    );

    if (newClass != null) {
      setState(() {
        _classes.add(newClass);
        _selectedDay = newClass.dayOfWeek;
      });
      await _saveClasses();
    }
  }

  Future<void> _navigateToEditScreen(ClassInfo item) async {
    final updatedClass = await Navigator.push<ClassInfo>(
      context,
      MaterialPageRoute(
        builder: (context) => ClassFormScreen(
          initialDay: item.dayOfWeek,
          classToEdit: item,
        ),
      ),
    );

    if (updatedClass != null) {
      setState(() {
        final index = _classes.indexWhere((c) => c.id == updatedClass.id);
        if (index != -1) {
          _classes[index] = updatedClass;
          _selectedDay = updatedClass.dayOfWeek;
        }
      });
      await _saveClasses();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${updatedClass.subjectName} 수업이 수정되었습니다.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _confirmDelete(ClassInfo item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('수업 삭제'),
        content: Text('\'${item.subjectName}\' 수업을 삭제하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('삭제'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() {
        _classes.removeWhere((c) => c.id == item.id);
      });
      await _saveClasses();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${item.subjectName} 수업이 삭제되었습니다.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  ClassInfo? _determineNextClass(List<ClassInfo> todayClasses) {
    if (todayClasses.isEmpty) return null;

    final todayDay = HomeScreen.getTodayDayOfWeek();
    if (_selectedDay == todayDay) {
      final now = DateTime.now();
      final nowMinutes = now.hour * 60 + now.minute;

      final upcoming = todayClasses.where((c) {
        final parts = c.startTime.split(':');
        if (parts.length != 2) return false;
        final minutes = int.parse(parts[0]) * 60 + int.parse(parts[1]);
        return minutes >= nowMinutes;
      }).toList();

      if (upcoming.isNotEmpty) {
        return upcoming.first;
      }
    }

    return todayClasses.first;
  }

  @override
  Widget build(BuildContext context) {
    final todayClasses = _classes
        .where((c) => c.dayOfWeek == _selectedDay)
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    final isSearching = _searchQuery.isNotEmpty;
    final displayedClasses = todayClasses.where((c) {
      if (!isSearching) return true;
      final q = _searchQuery.toLowerCase();
      return c.subjectName.toLowerCase().contains(q) ||
          c.professorName.toLowerCase().contains(q);
    }).toList();

    final nextClass = _determineNextClass(todayClasses);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '신구대 강의실 · 교수 연락처',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _navigateToAddScreen,
            icon: const Icon(Icons.add),
            tooltip: '수업 추가',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 상단 검색창 (과목명 및 교수명 실시간 검색)
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: '과목명 또는 교수명 검색',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: isSearching
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              tooltip: '검색어 지우기',
                              onPressed: () => _searchController.clear(),
                            )
                          : null,
                      isDense: true,
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFF1E40AF), width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 상단 요일 선택 탭 (420px에서도 글자 잘림 없도록 여백 및 패딩 최적화)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: _days.map((day) {
                      final isSelected = day == _selectedDay;
                      final isActualToday = day == HomeScreen.getTodayDayOfWeek();
                      return ChoiceChip(
                        label: Text(
                          '$day요일',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            color: isSelected
                                ? Theme.of(context).colorScheme.onPrimary
                                : (isActualToday ? const Color(0xFF1E40AF) : Colors.black87),
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: const Color(0xFF1E40AF),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        labelPadding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _selectedDay = day),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // 빈 상태 안내 (수업 없음 또는 검색 결과 없음)
                  if (todayClasses.isEmpty)
                    Expanded(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.school_outlined, size: 64, color: Colors.grey),
                            const SizedBox(height: 12),
                            Text(
                              '$_selectedDay요일에 등록된 수업이 없습니다.\n상단 [+] 버튼을 눌러 새 수업을 등록해 주세요.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.grey, fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (isSearching && displayedClasses.isEmpty)
                    Expanded(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.search_off, size: 64, color: Colors.grey),
                            const SizedBox(height: 12),
                            Text(
                              '\'$_searchQuery\' 검색 결과가 없습니다.\n과목명 또는 교수명을 확인해 주세요.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.grey, fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    // 바로 다음 수업 강조 카드 (검색 중이 아닐 때만 노출)
                    if (!isSearching && nextClass != null) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '★ 바로 다음 수업',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Color(0xFF1E40AF),
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, size: 18, color: Colors.blueGrey),
                                tooltip: '수정',
                                constraints: const BoxConstraints(),
                                padding: const EdgeInsets.all(4),
                                onPressed: () => _navigateToEditScreen(nextClass),
                              ),
                              const SizedBox(width: 4),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                                tooltip: '삭제',
                                constraints: const BoxConstraints(),
                                padding: const EdgeInsets.all(4),
                                onPressed: () => _confirmDelete(nextClass),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Card(
                        elevation: 2,
                        color: const Color(0xFFEFF6FF),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      nextClass.subjectName,
                                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Chip(
                                    label: Text(
                                      nextClass.startTime,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(Icons.location_on, color: Colors.redAccent, size: 22),
                                  const SizedBox(width: 6),
                                  Text(
                                    nextClass.location,
                                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                                  ),
                                ],
                              ),
                              const Divider(height: 20),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${nextClass.professorName} 교수님',
                                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                        ),
                                        Text(
                                          nextClass.professorEmail,
                                          style: const TextStyle(color: Colors.black54, fontSize: 13),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  ElevatedButton.icon(
                                    onPressed: () => _copyEmail(nextClass.professorEmail),
                                    icon: const Icon(Icons.copy, size: 16),
                                    label: const Text('복사', style: TextStyle(fontSize: 13)),
                                    style: ElevatedButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // 오늘 전체 수업 목록 또는 검색 결과 목록
                    Text(
                      isSearching
                          ? '검색 결과 (${displayedClasses.length}개)'
                          : '$_selectedDay요일 전체 수업 (${displayedClasses.length}개)',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.separated(
                        itemCount: displayedClasses.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = displayedClasses[index];
                          return Card(
                            elevation: 0,
                            color: Colors.grey.shade100,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.shade50,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      item.startTime,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                        color: Colors.blue.shade900,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.subjectName,
                                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${item.location} · ${item.professorName} 교수님',
                                          style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.copy, size: 18),
                                    tooltip: '이메일 복사',
                                    padding: const EdgeInsets.all(4),
                                    constraints: const BoxConstraints(),
                                    onPressed: () => _copyEmail(item.professorEmail),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    icon: const Icon(Icons.edit, size: 18, color: Colors.blueGrey),
                                    tooltip: '수정',
                                    padding: const EdgeInsets.all(4),
                                    constraints: const BoxConstraints(),
                                    onPressed: () => _navigateToEditScreen(item),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                                    tooltip: '삭제',
                                    padding: const EdgeInsets.all(4),
                                    constraints: const BoxConstraints(),
                                    onPressed: () => _confirmDelete(item),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class ClassFormScreen extends StatefulWidget {
  final String initialDay;
  final ClassInfo? classToEdit;

  const ClassFormScreen({
    super.key,
    required this.initialDay,
    this.classToEdit,
  });

  @override
  State<ClassFormScreen> createState() => _ClassFormScreenState();
}

class _ClassFormScreenState extends State<ClassFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _subjectController;
  late final TextEditingController _locationController;
  late final TextEditingController _profNameController;
  late final TextEditingController _profEmailController;
  late String _selectedDay;
  late String _selectedTime;

  final List<String> _days = ['월', '화', '수', '목', '금'];
  final List<String> _times = [
    '09:00',
    '10:00',
    '11:00',
    '12:00',
    '13:00',
    '14:00',
    '15:00',
    '16:00',
    '17:00',
    '18:00',
  ];

  @override
  void initState() {
    super.initState();
    final edit = widget.classToEdit;
    _subjectController = TextEditingController(text: edit?.subjectName ?? '');
    _locationController = TextEditingController(text: edit?.location ?? '');
    _profNameController = TextEditingController(text: edit?.professorName ?? '');
    _profEmailController = TextEditingController(text: edit?.professorEmail ?? '');
    _selectedDay = edit?.dayOfWeek ?? widget.initialDay;
    _selectedTime = edit?.startTime ?? '09:00';
    if (!_times.contains(_selectedTime)) {
      _times.add(_selectedTime);
      _times.sort();
    }
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _locationController.dispose();
    _profNameController.dispose();
    _profEmailController.dispose();
    super.dispose();
  }

  void _save() {
    if (_formKey.currentState!.validate()) {
      final result = ClassInfo(
        id: widget.classToEdit?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        subjectName: _subjectController.text.trim(),
        dayOfWeek: _selectedDay,
        startTime: _selectedTime,
        location: _locationController.text.trim(),
        professorName: _profNameController.text.trim(),
        professorEmail: _profEmailController.text.trim(),
      );
      Navigator.pop(context, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.classToEdit != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? '수업 정보 수정' : '새 수업 등록'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            TextFormField(
              controller: _subjectController,
              decoration: const InputDecoration(
                labelText: '과목명 (예: 앱프로그래밍기초)',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? '과목명을 입력해 주세요.' : null,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedDay,
                    decoration: const InputDecoration(labelText: '요일', border: OutlineInputBorder()),
                    items: _days.map((d) => DropdownMenuItem(value: d, child: Text('$d요일'))).toList(),
                    onChanged: (v) => setState(() => _selectedDay = v!),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedTime,
                    decoration: const InputDecoration(labelText: '시작 시간', border: OutlineInputBorder()),
                    items: _times.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                    onChanged: (v) => setState(() => _selectedTime = v!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _locationController,
              decoration: const InputDecoration(
                labelText: '강의실 위치 (예: 창의관 402호)',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? '건물과 호수를 입력해 주세요.' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _profNameController,
              decoration: const InputDecoration(
                labelText: '교수님 성함 (예: 홍길동)',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? '교수님 성함을 입력해 주세요.' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _profEmailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: '교수님 이메일 (예: prof@shingu.ac.kr)',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return '이메일을 입력해 주세요.';
                if (!v.contains('@')) return '올바른 이메일 형식(@ 포함)을 입력해 주세요.';
                return null;
              },
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _save,
                child: Text(
                  isEditing ? '수정 내용 저장하기' : '수업 저장하기',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
