
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const NearbyApp());
}

// ==================== FIREBASE PROFILE ====================

Future<void> saveUserProfile(User user) async {
  final userRef =
      FirebaseFirestore.instance.collection('users').doc(user.uid);

  await FirebaseFirestore.instance.runTransaction((transaction) async {
    final snapshot = await transaction.get(userRef);

    final existingData = snapshot.data();

    transaction.set(
      userRef,
      {
        'uid': user.uid,
        'email': user.email,
        'isAnonymous': user.isAnonymous,
        'createdAt': snapshot.exists &&
                existingData != null &&
                existingData['createdAt'] != null
            ? existingData['createdAt']
            : FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  });
}

// ==================== APP ====================

class NearbyApp extends StatelessWidget {
  const NearbyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NEARBY',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF10131C),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF19C7B5),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const LanguagePage(),
    );
  }
}

// ==================== LANGUAGES ====================

const Map<String, Map<String, String>> translations = {
  'fr': {
    'choose': 'Choisissez votre langue',
    'login': 'Se connecter avec votre email',
    'email': 'Votre adresse email',
    'send': 'Recevoir le lien de connexion',
    'sent': 'Un lien de connexion a été envoyé à votre adresse email.',
    'guest': 'Continuer comme invité',
    'welcome': 'Bienvenue sur NEARBY',
    'description': 'Découvrez les personnes autour de vous.',
    'location': 'Activer ma visibilité',
    'privacy': 'Vous contrôlez votre visibilité. Vous pouvez la désactiver à tout moment.',
    'register': 'Inscrivez-vous gratuitement',
    'create': 'Créer un compte',
    'finish': 'Entrez votre email pour terminer la connexion.',
    'error': 'Une erreur est survenue. Vérifiez votre email et réessayez.',
    'visible': 'Vous êtes maintenant visible.',
    'hidden': 'Vous n’êtes pas visible.',
  },
  'en': {
    'choose': 'Choose your language',
    'login': 'Sign in with your email',
    'email': 'Your email address',
    'send': 'Send sign-in link',
    'sent': 'A sign-in link has been sent to your email.',
    'guest': 'Continue as guest',
    'welcome': 'Welcome to NEARBY',
    'description': 'Discover people around you.',
    'location': 'Enable my visibility',
    'privacy': 'You control your visibility. You can turn it off at any time.',
    'register': 'Sign up for free',
    'create': 'Create an account',
    'finish': 'Enter your email to finish signing in.',
    'error': 'An error occurred. Check your email and try again.',
    'visible': 'You are now visible.',
    'hidden': 'You are not visible.',
  },
  'ar': {
    'choose': 'اختر لغتك',
    'login': 'تسجيل الدخول بالبريد الإلكتروني',
    'email': 'عنوان بريدك الإلكتروني',
    'send': 'إرسال رابط تسجيل الدخول',
    'sent': 'تم إرسال رابط تسجيل الدخول إلى بريدك الإلكتروني.',
    'guest': 'المتابعة كضيف',
    'welcome': 'مرحبا بك في NEARBY',
    'description': 'اكتشف الأشخاص القريبين منك.',
    'location': 'تفعيل ظهوري للآخرين',
    'privacy': 'أنت تتحكم في ظهورك ويمكنك إيقافه في أي وقت.',
    'register': 'سجّل مجاناً',
    'create': 'إنشاء حساب',
    'finish': 'أدخل بريدك الإلكتروني لإكمال تسجيل الدخول.',
    'error': 'حدث خطأ. تحقق من بريدك الإلكتروني وحاول مجدداً.',
    'visible': 'أصبحت ظاهراً الآن.',
    'hidden': 'أنت غير ظاهر.',
  },
  'tn': {
    'choose': 'اختار اللغة متاعك',
    'login': 'ادخل بالإيميل متاعك',
    'email': 'الإيميل متاعك',
    'send': 'ابعثلي رابط الدخول',
    'sent': 'بعثنالك رابط الدخول على الإيميل.',
    'guest': 'واصل كضيف',
    'welcome': 'مرحبا بيك في NEARBY',
    'description': 'اكتشف شكون قريب منك.',
    'location': 'فعّل ظهوري للناس',
    'privacy': 'إنت تتحكّم في ظهورك وتنجم توقفو وقت ما تحب.',
    'register': 'سجّل مجاناً',
    'create': 'اعمل حساب',
    'finish': 'اكتب الإيميل متاعك باش تكمل الدخول.',
    'error': 'صار مشكل. تثبّت من الإيميل وعاود.',
    'visible': 'ولّيت ظاهر للناس.',
    'hidden': 'إنت موش ظاهر للناس.',
  },
};

String tr(String language, String key) {
  return translations[language]?[key] ??
      translations['fr']![key] ??
      key;
}

// ==================== LANGUAGE PAGE ====================

class LanguagePage extends StatelessWidget {
  const LanguagePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF10131C),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'NEARBY',
                style: TextStyle(
                  fontSize: 42,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                  color: Color(0xFF19C7B5),
                ),
              ),
              const SizedBox(height: 15),
              Text(
                tr('fr', 'choose'),
                style: const TextStyle(
                  fontSize: 18,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 35),
              languageButton(context, '🇫🇷  Français', 'fr'),
              languageButton(context, '🇬🇧  English', 'en'),
              languageButton(context, '🇸🇦  العربية', 'ar'),
              languageButton(context, '🇹🇳  تونسي', 'tn'),
            ],
          ),
        ),
      ),
    );
  }

  Widget languageButton(
    BuildContext context,
    String label,
    String language,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: SizedBox(
        width: double.infinity,
        height: 55,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: const BorderSide(
              color: Color(0xFF19C7B5),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AuthGate(language: language),
              ),
            );
          },
          child: Text(
            label,
            style: const TextStyle(fontSize: 17),
          ),
        ),
      ),
    );
  }
}

// ==================== AUTH GATE ====================

class AuthGate extends StatelessWidget {
  final String language;

  const AuthGate({super.key, required this.language});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.data != null) {
          return NearbyHome(language: language);
        }

        return AuthPage(language: language);
      },
    );
  }
}

// ==================== AUTH PAGE ====================

class AuthPage extends StatefulWidget {
  final String language;

  const AuthPage({super.key, required this.language});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final TextEditingController emailController =
      TextEditingController();

  bool loading = false;
  bool isFinishingLink = false;
  String message = '';

  @override
  void initState() {
    super.initState();
    checkEmailLink();
  }

  void checkEmailLink() {
    final link = Uri.base.toString();

    if (FirebaseAuth.instance.isSignInWithEmailLink(link)) {
      setState(() {
        isFinishingLink = true;
        message = tr(widget.language, 'finish');
      });
    }
  }

  Future<void> sendEmailLink() async {
    final email = emailController.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        message = tr(widget.language, 'error');
      });
      return;
    }

    setState(() {
      loading = true;
      message = '';
    });

    try {
      if (isFinishingLink) {
        await FirebaseAuth.instance.signInWithEmailLink(
          email: email,
          emailLink: Uri.base.toString(),
        );
      } else {
        final settings = ActionCodeSettings(
          url: 'http://localhost',
          handleCodeInApp: true,
        );

        await FirebaseAuth.instance.sendSignInLinkToEmail(
          email: email,
          actionCodeSettings: settings,
        );

        if (mounted) {
          setState(() {
            message = tr(widget.language, 'sent');
          });
        }
      }
    } on FirebaseAuthException {
      if (mounted) {
        setState(() {
          message = tr(widget.language, 'error');
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          message = tr(widget.language, 'error');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  Future<void> continueAsGuest() async {
    setState(() {
      loading = true;
      message = '';
    });

    try {
      await FirebaseAuth.instance.signInAnonymously();
    } on FirebaseAuthException {
      if (mounted) {
        setState(() {
          message = tr(widget.language, 'error');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF10131C),
      appBar: AppBar(
        backgroundColor: const Color(0xFF10131C),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'NEARBY',
                style: TextStyle(
                  fontSize: 46,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                  color: Color(0xFF19C7B5),
                ),
              ),
              const SizedBox(height: 35),
              Text(
                tr(widget.language, 'login'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 19),
              ),
              const SizedBox(height: 22),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  hintText: tr(widget.language, 'email'),
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: loading ? null : sendEmailLink,
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: loading
                        ? const CircularProgressIndicator()
                        : Text(
                            isFinishingLink
                                ? tr(widget.language, 'create')
                                : tr(widget.language, 'send'),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 15),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: loading ? null : continueAsGuest,
                  child: Text(
                    tr(widget.language, 'guest'),
                  ),
                ),
              ),
              const SizedBox(height: 15),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF19C7B5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==================== NEARBY HOME ====================

class NearbyHome extends StatefulWidget {
  final String language;

  const NearbyHome({super.key, required this.language});

  @override
  State<NearbyHome> createState() => _NearbyHomeState();
}

class _NearbyHomeState extends State<NearbyHome> {
  Timer? guestTimer;

  bool showRegistration = false;
  bool visibleToOthers = false;

  @override
  void initState() {
    super.initState();

    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      saveUserProfile(user).catchError((error) {
        debugPrint('NEARBY profile save error: $error');
      });
    }

    if (user != null && user.isAnonymous) {
      guestTimer = Timer(
        const Duration(minutes: 2),
        () {
          if (mounted) {
            setState(() {
              showRegistration = true;
            });
          }
        },
      );
    }
  }

  @override
  void dispose() {
    guestTimer?.cancel();
    super.dispose();
  }

  void toggleVisibility() {
    setState(() {
      visibleToOthers = !visibleToOthers;
    });

    // الظهور الحقيقي يتطلب ربط الموقع وFirestore.
  }

  Future<void> createAccount() async {
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => AuthPage(
          language: widget.language,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final language = widget.language;

    if (showRegistration) {
      return Scaffold(
        backgroundColor: const Color(0xFF10131C),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                tr(language, 'register'),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: createAccount,
                child: Text(tr(language, 'create')),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF10131C),
      appBar: AppBar(
        backgroundColor: const Color(0xFF10131C),
        title: const Text(
          'NEARBY',
          style: TextStyle(
            color: Color(0xFF19C7B5),
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                tr(language, 'welcome'),
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF19C7B5),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                tr(language, 'description'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 17),
              ),
              const SizedBox(height: 30),

              personCard('Alex', '@alex'),
              personCard('Sarah', '@sarah'),
              personCard('Adam', '@adam'),

              const SizedBox(height: 25),
              ElevatedButton.icon(
                onPressed: toggleVisibility,
                icon: Icon(
                  visibleToOthers
                      ? Icons.visibility_off
                      : Icons.visibility,
                ),
                label: Text(
                  visibleToOthers
                      ? tr(language, 'hidden')
                      : tr(language, 'location'),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                tr(language, 'privacy'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget personCard(String name, String username) {
    return Card(
      color: const Color(0xFF1B2231),
      margin: const EdgeInsets.symmetric(vertical: 7),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Color(0xFF19C7B5),
          child: Icon(
            Icons.person,
            color: Colors.white,
          ),
        ),
        title: Text(name),
        subtitle: Text(username),
        trailing: const Icon(
          Icons.circle,
          color: Colors.green,
          size: 10,
        ),
      ),
    );
  }
}
