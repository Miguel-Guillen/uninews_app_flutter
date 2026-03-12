import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uninews/views/user/news.details.dart';
// import 'views/user/home.dart';
import 'views/user/news.dart';
import 'views/user/config.dart';
import 'views/widgets/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

const supabaseUrl = 'https://btzjcbwqpzaqxjgpmhkv.supabase.co';
const supabaseKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJ0empjYndxcHphcXhqZ3BtaGt2Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjI0ODQxODgsImV4cCI6MjA3ODA2MDE4OH0.ALytYG8bOGFz4spaItSXrXGngfhv3h_lxR4jopfs9Yo';
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
  await DarkTheme.init();
  await Firebase.initializeApp();

  if (!kIsWeb) {
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    final token = await messaging.getToken();
    if (token != null) {
      await saveTokenToSupabase(token);
    }

    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
      saveTokenToSupabase(newToken);
    });

    FirebaseMessaging.onBackgroundMessage(_firebaseMsgBgHandler);

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;

      if (notification != null && android != null) {
        flutterLocalNotificationsPlugin.show(
          notification.hashCode,
          notification.title,
          notification.body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              'news_channel',
              'Noticias TecNM',
              channelDescription: 'Notificaciones app TecNM',
              importance: Importance.high,
              priority: Priority.high,
              icon: 'logo',
              color: const Color(0xFF003366),
              playSound: true
            ),
          ),
          payload: 'notificacion_click',
        );
      }
    });

  }

  RemoteMessage? initialMessage = await FirebaseMessaging.instance.getInitialMessage();
  if (initialMessage != null) {
    _handleNotificationClick(initialMessage);
  }

  FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationClick);

  await createChannel();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const MyApp());
}

@pragma('vm:entry-point')
Future<void> _firebaseMsgBgHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

Future<void> saveTokenToSupabase(String token) async {
  final supabase = Supabase.instance.client;
  await supabase.from('device_token').upsert(
    { 'token': token },
    onConflict: 'token',
  );
}

Future<void> createChannel() async {
  if (!Platform.isAndroid) return;

  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'news_channel',
    'Noticias TecNM',
    description: 'Notificaciones app TecNM',
    importance: Importance.high,
    playSound: true
  );

  await flutterLocalNotificationsPlugin
    .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
    ?.createNotificationChannel(channel);
}

void _handleNotificationClick(RemoteMessage message) {
  final String? newsIdStr = message.data['news_id'];
  if (newsIdStr == null || newsIdStr.isEmpty) return;

  final int newsId = int.tryParse(newsIdStr) ?? 0;
  if (newsId == 0) return;

  WidgetsBinding.instance.addPostFrameCallback((_) {
    navigatorKey.currentState?.push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => NewsDetailView(newsId: newsId),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOut;
          var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          return SlideTransition(position: animation.drive(tween), child: child);
        },
      ),
    );
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: DarkTheme.isDark,
      builder: (context, isDark, child) {
        return MaterialApp(
          title: 'TecNM',
          debugShowCheckedModeBanner: false,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,

          theme: ThemeData(
            brightness: Brightness.light,
            primarySwatch: Colors.blue,
            scaffoldBackgroundColor: Colors.grey[100],
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
            ),
          ),

          darkTheme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF121212),

            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF1A1A1A),
              foregroundColor: Colors.grey,
            ),

            colorScheme: const ColorScheme.dark(
              primary: Colors.grey,
              secondary: Color(0xFF334A7C),
            ),

            iconTheme: IconThemeData(
              color: Colors.grey[300],
            ),

            textTheme: TextTheme(
              bodyLarge: TextStyle(color: Colors.grey[300]),
              bodyMedium: TextStyle(color: Colors.grey[400]),
              bodySmall: TextStyle(color: Colors.grey[500]),
            )
          ),
          home: const MainScreen()
        );
      }
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> listCategory = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 0, vsync: this);
    _loadCategory();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openConfig() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ConfigurationView(),
        fullscreenDialog: false,
      )
    );

    _loadCategory();
  }
  
  Future<void> _loadCategory() async {
    setState(() {
      _isLoading = true;
    });

    final resCategory = await supabase.from('category').select('*');
    setState(() {
      listCategory = List<Map<String, dynamic>>.from(resCategory);
      if (listCategory.isNotEmpty) {
        _tabController.dispose();
        _tabController = TabController(length: listCategory.length, vsync: this);
      }
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(100),
        child: Container(
          color: const Color.fromARGB(255, 77, 101, 151),
          child: SafeArea(
            child: Column(
              children: [
                Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Image.asset(
                      'assets/logo.png',
                      width: 32,
                      height: 32,
                    ),
                    IconButton(
                      onPressed: _openConfig,
                      icon: const Icon(
                        Icons.settings,
                        color: Color.fromARGB(255, 221, 221, 221),
                        size: 22,
                      )
                    )
                  ]
                )),
                
                TabBar(
                  controller: _tabController,
                  indicatorColor: const Color.fromARGB(255, 50, 50, 53),
                  unselectedLabelColor: Colors.grey,
                  labelColor: const Color.fromARGB(255, 221, 221, 221),
                  isScrollable: true,
                  dividerColor: Colors.transparent,
                  labelPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
                  labelStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                  ),
                  tabs: [
                    // const Tab(text: "Inicio"),
                    ...listCategory.map((cat) => Tab(text: cat['name'])),
                  ]
                )
              ]
            )
          )
        )
      ),

      body: TabBarView(
        controller: _tabController,
        children: [
          // const HomeView(),
          ...listCategory.map((cat) =>
              NewsView(catId: cat['id'], catName: cat['name'])),
        ],
      ),
    );
  }
}