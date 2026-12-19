
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:app_links/app_links.dart';

import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // On web, preserve the browser URL so Firebase email-link parameters
  // remain available after the language screen.
  final browserUrl = Uri.base.toString();
  final String? initialEmailLink = kIsWeb
      ? (FirebaseAuth.instance.isSignInWithEmailLink(browserUrl)
          ? browserUrl
          : null)
      : (await AppLinks().getInitialLink())?.toString();
  runApp(NearbyApp(initialEmailLink: initialEmailLink));
}

// ==================== FIREBASE PROFILE ====================

Future<void> saveUserProfile(User user, {bool? visibilityConsent}) async {
  final userRef =
      FirebaseFirestore.instance.collection('users').doc(user.uid);

  await FirebaseFirestore.instance.runTransaction((transaction) async {
    final snapshot = await transaction.get(userRef);

    final existingData = snapshot.data();
    final consent = visibilityConsent ??
        (existingData?['visibilityConsent'] as bool? ?? false);

    transaction.set(
      userRef,
      {
        'uid': user.uid,
        'email': user.email,
        'isAnonymous': user.isAnonymous,
        'visibilityConsent': consent,
        'createdAt': snapshot.exists &&
                existingData != null &&
                existingData['createdAt'] != null
            ? existingData['createdAt']
            : FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    // Public discovery data is kept separate from private account data.
    final publicRef = FirebaseFirestore.instance
        .collection('publicProfiles')
        .doc(user.uid);
    if (consent) {
      transaction.set(
        publicRef,
        {
          'uid': user.uid,
          'displayName': existingData?['displayName'] ?? '',
          'bio': existingData?['bio'] ?? '',
          'photoUrl': existingData?['photoUrl'],
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } else {
      transaction.delete(publicRef);
    }
  });
}

// ==================== APP ====================

class NearbyApp extends StatelessWidget {
  final String? initialEmailLink;

  const NearbyApp({super.key, this.initialEmailLink});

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
      home: LanguagePage(initialEmailLink: initialEmailLink),
    );
  }
}

// ==================== LANGUAGES ====================

const Map<String, Map<String, String>> translations = {
  'fr': {
    'code': 'Lien de connexion par email',
    'verify': 'Ouvrir le lien reçu',
    'resend': 'Modifier l’email / renvoyer le lien',
    'choose': 'Choisissez votre langue',
    'login': 'Se connecter avec votre email',
    'email': 'Votre adresse email',
    'password': 'Mot de passe',
    'registerAction': 'Créer mon compte',
    'signInAction': 'Se connecter',
    'switchRegister': 'Pas encore de compte ? Créer un compte',
    'switchLogin': 'Déjà un compte ? Se connecter',
    'emailUsed': 'Cette adresse email est déjà utilisée. Vous pouvez vous connecter à ce compte.',
    'useExisting': 'Utiliser ce compte existant',
    'guestNotTransferred': 'La session invité est terminée. Les données invitées ne sont pas transférées vers ce compte.',
    'send': 'Recevoir un lien par email',
    'sent': 'Un lien de connexion a été envoyé à votre adresse email.',
    'linkInstruction': 'Ouvrez le lien reçu dans cet email pour terminer la connexion.',
    'enterEmailAgain': 'Saisissez à nouveau la même adresse email pour terminer la connexion.',
    'finishLink': 'Terminer la connexion',
    'guest': 'Continuer comme invité',
    'welcome': 'Bienvenue sur NEARBY',
    'description': 'Découvrez les personnes autour de vous.',
    'visibilityConsent': 'J’accepte l’affichage de mes comptes sur NEARBY.',
    'visibilityConsentDetails': 'Vos pseudos Instagram, Facebook et TikTok seront visibles par les utilisateurs à proximité. Aucun mot de passe ni donnée privée ne sera demandé.',
    'profile': 'Mon profil',
    'displayName': 'Nom affiché',
    'bio': 'À propos de moi',
    'saveProfile': 'Enregistrer',
    'profileSaved': 'Profil enregistré.',
    'changePhoto': 'Changer la photo',
    'photoUploadFailed': 'Impossible de téléverser la photo. Vérifiez Firebase Storage.',
    'nameRequired': 'Veuillez saisir un nom.',
    'discoveryComingSoon': 'La découverte des personnes à proximité sera bientôt disponible.',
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
    'code': 'Email sign-in link',
    'verify': 'Open the email link',
    'resend': 'Change email / resend link',
    'choose': 'Choose your language',
    'login': 'Sign in with your email',
    'email': 'Your email address',
    'password': 'Password',
    'registerAction': 'Create my account',
    'signInAction': 'Sign in',
    'switchRegister': 'No account yet? Create one',
    'switchLogin': 'Already have an account? Sign in',
    'emailUsed': 'This email is already in use. You can sign in to that account.',
    'useExisting': 'Use this existing account',
    'guestNotTransferred': 'The guest session has ended. Guest data is not transferred to this account.',
    'send': 'Send sign-in link',
    'sent': 'A sign-in link has been sent to your email.',
    'linkInstruction': 'Open the link in that email to finish signing in.',
    'enterEmailAgain': 'Enter the same email address again to finish signing in.',
    'finishLink': 'Finish signing in',
    'guest': 'Continue as guest',
    'welcome': 'Welcome to NEARBY',
    'description': 'Discover people around you.',
    'visibilityConsent': 'I agree to display my accounts on NEARBY.',
    'visibilityConsentDetails': 'Your Instagram, Facebook and TikTok usernames will be visible to nearby users. No password or private data will be requested.',
    'profile': 'My profile',
    'displayName': 'Display name',
    'bio': 'About me',
    'saveProfile': 'Save',
    'profileSaved': 'Profile saved.',
    'changePhoto': 'Change photo',
    'photoUploadFailed': 'Could not upload photo. Check Firebase Storage.',
    'nameRequired': 'Please enter a name.',
    'discoveryComingSoon': 'Nearby people discovery will be available soon.',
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
    'code': 'رابط تسجيل الدخول عبر البريد',
    'verify': 'فتح رابط البريد',
    'resend': 'تغيير البريد / إعادة إرسال الرابط',
    'choose': 'اختر لغتك',
    'login': 'تسجيل الدخول بالبريد الإلكتروني',
    'email': 'عنوان بريدك الإلكتروني',
    'password': 'كلمة المرور',
    'registerAction': 'إنشاء حسابي',
    'signInAction': 'تسجيل الدخول',
    'switchRegister': 'ليس لديك حساب؟ أنشئ حساباً',
    'switchLogin': 'لديك حساب؟ سجّل الدخول',
    'emailUsed': 'هذا البريد الإلكتروني مستعمل من قبل. يمكنك تسجيل الدخول إلى ذلك الحساب.',
    'useExisting': 'استعمال هذا الحساب الموجود',
    'guestNotTransferred': 'انتهت جلسة الضيف. لن يتم نقل بيانات الضيف إلى هذا الحساب.',
    'send': 'إرسال رابط الدخول إلى البريد',
    'sent': 'تم إرسال رابط الدخول إلى بريدك الإلكتروني.',
    'linkInstruction': 'افتح الرابط الموجود في الرسالة لإكمال تسجيل الدخول.',
    'enterEmailAgain': 'أدخل نفس البريد الإلكتروني مرة أخرى لإكمال الدخول.',
    'finishLink': 'إكمال تسجيل الدخول',
    'guest': 'المتابعة كضيف',
    'welcome': 'مرحبا بك في NEARBY',
    'description': 'اكتشف الأشخاص القريبين منك.',
    'visibilityConsent': 'أوافق على عرض حساباتي على NEARBY.',
    'visibilityConsentDetails': 'ستكون أسماء حساباتك على Instagram وFacebook وTikTok مرئية للمستخدمين القريبين. لن يُطلب منك أي كلمة مرور أو بيانات خاصة.',
    'profile': 'ملفي الشخصي',
    'displayName': 'الاسم الظاهر',
    'bio': 'نبذة عني',
    'saveProfile': 'حفظ',
    'profileSaved': 'تم حفظ الملف الشخصي.',
    'changePhoto': 'تغيير الصورة',
    'photoUploadFailed': 'تعذّر رفع الصورة. تحقق من إعدادات Firebase Storage.',
    'nameRequired': 'يرجى إدخال الاسم.',
    'discoveryComingSoon': 'ميزة اكتشاف الأشخاص القريبين منك ستكون متاحة قريباً.',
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
    'code': 'رابط الدخول في الإيميل',
    'verify': 'افتح الرابط اللي وصلك',
    'resend': 'بدّل الإيميل / عاود ابعث الرابط',
    'choose': 'اختار اللغة متاعك',
    'login': 'ادخل بالإيميل متاعك',
    'email': 'الإيميل متاعك',
    'password': 'كلمة السر',
    'registerAction': 'اعمل حسابي',
    'signInAction': 'ادخل لحسابك',
    'switchRegister': 'ما عندكش حساب؟ اعمل حساب',
    'switchLogin': 'عندك حساب؟ ادخل',
    'emailUsed': 'الإيميل هذا مستعمل قبل. تنجم تدخل للحساب الموجود.',
    'useExisting': 'استعمل الحساب الموجود',
    'guestNotTransferred': 'وفات جلسة الضيف. المعلومات متاع الضيف ما تتنقلش للحساب هذا.',
    'send': 'ابعثلي رابط الدخول في الإيميل',
    'sent': 'بعثنالك رابط الدخول على الإيميل.',
    'linkInstruction': 'افتح الرابط اللي وصلك في الإيميل باش تكمل الدخول.',
    'enterEmailAgain': 'عاود اكتب نفس الإيميل باش تكمل الدخول.',
    'finishLink': 'كمّل الدخول',
    'guest': 'واصل كضيف',
    'welcome': 'مرحبا بيك في NEARBY',
    'description': 'اكتشف شكون قريب منك.',
    'visibilityConsent': 'نوافق تظهر حساباتي على NEARBY.',
    'visibilityConsentDetails': 'أسماء حساباتي على Instagram وFacebook وTikTok باش يراوهم المستخدمين القريبين. ما باش نطلبوا حتى كلمة سر ولا معلومة خاصة.',
    'profile': 'البروفيل متاعي',
    'displayName': 'الاسم اللي يظهر',
    'bio': 'نبذة عليّا',
    'saveProfile': 'احفظ',
    'profileSaved': 'البروفيل تسجّل.',
    'changePhoto': 'بدّل التصويرة',
    'photoUploadFailed': 'ما نجّمش نرفع التصويرة. تثبّت من Firebase Storage.',
    'nameRequired': 'اكتب اسمك من فضلك.',
    'discoveryComingSoon': 'خاصية اكتشاف الناس القريبين منك باش تتوفّر قريب.',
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
  final String? initialEmailLink;

  const LanguagePage({super.key, this.initialEmailLink});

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
          onPressed: () async {
            // Returning to language selection starts a fresh session for guests.
            final currentUser = FirebaseAuth.instance.currentUser;
            if (currentUser != null && currentUser.isAnonymous) {
              await FirebaseAuth.instance.signOut();
            }
            if (!context.mounted) return;
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AuthGate(
                  language: language,
                  initialEmailLink: initialEmailLink,
                ),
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
  final String? initialEmailLink;

  const AuthGate({
    super.key,
    required this.language,
    this.initialEmailLink,
  });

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

        if (snapshot.data != null && initialEmailLink == null) {
          return NearbyHome(language: language);
        }

        return AuthPage(
          language: language,
          isRegistering: snapshot.data?.isAnonymous ?? false,
          initialEmailLink: initialEmailLink,
        );
      },
    );
  }
}

// ==================== AUTH PAGE ====================

class AuthPage extends StatefulWidget {
  final String language;
  final bool isRegistering;
  final String? initialEmailLink;
  const AuthPage({
    super.key,
    required this.language,
    this.isRegistering = false,
    this.initialEmailLink,
  });
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final emailController = TextEditingController();
  final FocusNode emailFocusNode = FocusNode();
  final ValueNotifier<bool> hasEmail = ValueNotifier(false);
  late bool isRegistering;
  bool loading = false;
  bool linkSent = false;
  bool visibilityConsent = false;
  bool completingLink = false;
  String message = '';
  String? pendingEmailLink;
  StreamSubscription<Uri>? linkSubscription;
  final AppLinks appLinks = AppLinks();

  @override
  void initState() {
    super.initState();
    isRegistering = widget.isRegistering;
    _restoreEmailAndHandleIncomingLink();
  }

  Future<void> _restoreEmailAndHandleIncomingLink() async {
    String? incomingLink = widget.initialEmailLink;

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedEmail = prefs.getString('nearby_pending_email');
      final savedRegistering = prefs.getBool('nearby_pending_registering');
      final savedConsent = prefs.getBool('nearby_pending_visibility_consent');

      if (mounted) {
        setState(() {
          if (savedEmail != null && savedEmail.trim().isNotEmpty) {
            emailController.text = savedEmail;
            hasEmail.value = true;
            linkSent = true;
          }
          if (savedRegistering != null) isRegistering = savedRegistering;
          if (savedConsent != null) visibilityConsent = savedConsent;
        });
      }
    } catch (error) {
      debugPrint('NEARBY pending sign-in restore error: $error');
    }

    if (!mounted) return;

    // AppLinks is for native app links. Flutter web uses the browser URL.
    if (!kIsWeb) {
      linkSubscription = appLinks.uriLinkStream.listen(
        (uri) => handleIncomingEmailLink(uri.toString()),
        onError: (error) => debugPrint('NEARBY app link error: $error'),
      );
      if (incomingLink == null) {
        try {
          incomingLink = (await appLinks.getInitialLink())?.toString();
        } catch (error) {
          debugPrint('NEARBY initial app link error: $error');
        }
      }
    } else {
      incomingLink ??= Uri.base.toString();
    }

    if (incomingLink != null) {
      await handleIncomingEmailLink(incomingLink);
    }
  }

  Future<void> _clearPendingEmailData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('nearby_pending_email');
      await prefs.remove('nearby_pending_registering');
      await prefs.remove('nearby_pending_visibility_consent');
    } catch (error) {
      debugPrint('NEARBY pending sign-in cleanup error: $error');
    }
  }

  Future<void> sendEmailLink() async {
    final email = emailController.text.trim();
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => message = tr(widget.language, 'error'));
      return;
    }
    setState(() { loading = true; message = ''; });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('nearby_pending_email', email);
      await prefs.setBool('nearby_pending_registering', isRegistering);
      await prefs.setBool(
        'nearby_pending_visibility_consent',
        isRegistering && visibilityConsent,
      );
      final settings = ActionCodeSettings(
        url: 'https://nearby-8b798.web.app/finishSignIn',
        handleCodeInApp: true,
        androidPackageName: 'com.nearby.app',
        androidInstallApp: true,
        androidMinimumVersion: '1',
        iOSBundleId: 'com.nearby.app',
      );
      await FirebaseAuth.instance.sendSignInLinkToEmail(
        email: email,
        actionCodeSettings: settings,
      );
      if (!mounted) return;
      setState(() {
        linkSent = true;
        message = tr(widget.language, 'sent');
      });
    } on FirebaseAuthException catch (error) {
      debugPrint('NEARBY send email link error: ${error.code}');
      if (mounted) setState(() => message = tr(widget.language, 'error'));
    } catch (error) {
      debugPrint('NEARBY send email link error: $error');
      if (mounted) setState(() => message = tr(widget.language, 'error'));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> handleIncomingEmailLink(String emailLink) async {
    if (!FirebaseAuth.instance.isSignInWithEmailLink(emailLink)) return;
    pendingEmailLink = emailLink;
    if (emailController.text.trim().isEmpty) {
      if (mounted) {
        setState(() => message = tr(widget.language, 'enterEmailAgain'));
      }
      return;
    }
    await completeEmailLink();
  }

  Future<void> completeEmailLink() async {
    final email = emailController.text.trim();
    final emailLink = pendingEmailLink;
    if (emailLink == null || email.isEmpty || completingLink) return;
    completingLink = true;
    if (mounted) setState(() { loading = true; message = ''; });
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      UserCredential credential;
      if (currentUser != null && currentUser.isAnonymous && isRegistering) {
        final emailCredential = EmailAuthProvider.credentialWithLink(
          email: email,
          emailLink: emailLink,
        );
        credential = await currentUser.linkWithCredential(emailCredential);
      } else {
        credential = await FirebaseAuth.instance.signInWithEmailLink(
          email: email,
          emailLink: emailLink,
        );
      }
      final user = credential.user;
      if (user != null) {
        try {
          await saveUserProfile(
            user,
            visibilityConsent: isRegistering ? visibilityConsent : null,
          );
        } catch (error) {
          debugPrint('NEARBY profile save error after email link: $error');
        }
      }
      pendingEmailLink = null;
      await _clearPendingEmailData();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => NearbyHome(language: widget.language),
        ),
        (route) => false,
      );
    } on FirebaseAuthException catch (error) {
      debugPrint('NEARBY email link sign-in error: ${error.code}');
      if (!mounted) return;
      setState(() {
        message = error.code == 'email-already-in-use'
            ? tr(widget.language, 'emailUsed')
            : tr(widget.language, 'error');
      });
    } catch (error) {
      debugPrint('NEARBY email link completion error: $error');
      if (mounted) setState(() => message = tr(widget.language, 'error'));
    } finally {
      completingLink = false;
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> switchGuestToExistingAccount() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    setState(() {
      isRegistering = false;
      linkSent = false;
      pendingEmailLink = null;
      message = tr(widget.language, 'guestNotTransferred');
    });
  }

  Future<void> continueAsGuest() async {
    setState(() { loading = true; message = ''; });
    try {
      await FirebaseAuth.instance.signInAnonymously();
    } on FirebaseAuthException {
      if (mounted) setState(() => message = tr(widget.language, 'error'));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    linkSubscription?.cancel();
    emailController.dispose();
    emailFocusNode.dispose();
    hasEmail.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isGuest = FirebaseAuth.instance.currentUser?.isAnonymous ?? false;
    return PopScope<bool>(
      canPop: !isGuest,
      child: Scaffold(
        backgroundColor: const Color(0xFF10131C),
        appBar: AppBar(
          automaticallyImplyLeading: !isGuest,
          backgroundColor: const Color(0xFF10131C),
          leading: isGuest
              ? const SizedBox.shrink()
              : IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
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
                const SizedBox(height: 30),
                Text(
                  isGuest
                      ? tr(widget.language, 'register')
                      : tr(widget.language, 'login'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 19),
                ),
                const SizedBox(height: 22),
                TextField(
                  controller: emailController,
                  focusNode: emailFocusNode,
                  enabled: !loading,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    hintText: tr(widget.language, 'email'),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.email_outlined),
                  ),
                  onChanged: (value) {
                    hasEmail.value = value.trim().isNotEmpty;
                  },
                ),
                ValueListenableBuilder<bool>(
                  valueListenable: hasEmail,
                  builder: (context, enteredEmail, child) {
                    if (!isRegistering || !enteredEmail) {
                      return const SizedBox.shrink();
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 12, bottom: 4),
                          child: Text(
                            tr(widget.language, 'visibilityConsentDetails'),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                            ),
                          ),
                        ),
                        CheckboxListTile(
                      value: visibilityConsent,
                      onChanged: loading
                          ? null
                          : (value) {
                              final accepted = value ?? false;
                              setState(() => visibilityConsent = accepted);
                              SharedPreferences.getInstance().then((prefs) {
                                prefs.setBool(
                                  'nearby_pending_visibility_consent',
                                  accepted,
                                );
                                prefs.setBool(
                                  'nearby_pending_registering',
                                  isRegistering,
                                );
                              }).catchError((error) {
                                debugPrint('NEARBY consent save error: $error');
                              });
                            },
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        tr(widget.language, 'visibilityConsent'),
                        style: const TextStyle(fontSize: 14),
                      ),
                        ),
                      ],
                    );
                  },
                ),
                if (linkSent) ...[
                  const SizedBox(height: 16),
                  Text(
                    tr(widget.language, 'linkInstruction'),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: loading
                        ? null
                        : (pendingEmailLink != null
                            ? completeEmailLink
                            : sendEmailLink),
                    child: Padding(
                      padding: const EdgeInsets.all(13),
                      child: loading
                          ? const CircularProgressIndicator()
                          : Text(pendingEmailLink != null
                              ? tr(widget.language, 'finishLink')
                              : tr(widget.language, 'send')),
                    ),
                  ),
                ),
                if (linkSent)
                  TextButton(
                    onPressed: loading
                        ? null
                        : () => setState(() {
                              linkSent = false;
                              pendingEmailLink = null;
                              message = '';
                            }),
                    child: Text(tr(widget.language, 'resend')),
                  ),
                if (!isGuest) ...[
                  TextButton(
                    onPressed: loading
                        ? null
                        : () => setState(() {
                              isRegistering = !isRegistering;
                              visibilityConsent = false;
                              linkSent = false;
                              _clearPendingEmailData();
                              pendingEmailLink = null;
                              message = '';
                            }),
                    child: Text(tr(
                      widget.language,
                      isRegistering ? 'switchLogin' : 'switchRegister',
                    )),
                  ),
                  OutlinedButton(
                    onPressed: loading ? null : continueAsGuest,
                    child: Text(tr(widget.language, 'guest')),
                  ),
                ],
                if (isGuest && message == tr(widget.language, 'emailUsed'))
                  TextButton(
                    onPressed: loading ? null : switchGuestToExistingAccount,
                    child: Text(tr(widget.language, 'useExisting')),
                  ),
                const SizedBox(height: 15),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF19C7B5)),
                ),
              ],
            ),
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

  Future<void> createAccount() async {
    guestTimer?.cancel();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => AuthPage(
          language: widget.language,
          isRegistering: true,
        ),
      ),
    );
  }

  Future<void> createNewAccountFromExistingSession() async {
    guestTimer?.cancel();
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => AuthPage(
          language: widget.language,
          isRegistering: true,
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
            tooltip: tr(language, 'profile'),
            icon: const Icon(Icons.person_outline),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(
                builder: (_) => ProfilePage(language: language),
              ));
            },
          ),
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

              Card(
                color: const Color(0xFF1B2231),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.radar,
                        size: 42,
                        color: Color(0xFF19C7B5),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        tr(language, 'discoveryComingSoon'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: createNewAccountFromExistingSession,
                icon: const Icon(Icons.person_add_alt_1),
                label: Text(tr(language, 'create')),
              ),
            ],
          ),
        ),
      ),
    );
  }

}

// ==================== USER PROFILE ====================

class ProfilePage extends StatefulWidget {
  final String language;

  const ProfilePage({super.key, required this.language});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final nameController = TextEditingController();
  final bioController = TextEditingController();
  bool loading = true;
  bool saving = false;
  String message = '';
  String? photoUrl;
  XFile? selectedImage;
  final ImagePicker imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users').doc(user.uid).get();
      final data = snapshot.data() ?? {};
      nameController.text = (data['displayName'] as String?) ?? '';
      bioController.text = (data['bio'] as String?) ?? '';
      photoUrl = data['photoUrl'] as String?;
    } catch (error) {
      debugPrint('NEARBY profile load error: $error');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }


  Future<void> choosePhoto() async {
    try {
      final image = await imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 82,
        maxWidth: 1200,
        maxHeight: 1200,
      );
      if (image != null && mounted) {
        setState(() { selectedImage = image; message = ''; });
      }
    } catch (error) {
      debugPrint('NEARBY photo selection error: $error');
      if (mounted) setState(() => message = tr(widget.language, 'photoUploadFailed'));
    }
  }

  Future<void> saveProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    final name = nameController.text.trim();
    if (user == null) return;
    if (name.isEmpty) {
      setState(() => message = tr(widget.language, 'nameRequired'));
      return;
    }
    setState(() { saving = true; message = ''; });
    try {
      var savedPhotoUrl = photoUrl;
      if (selectedImage != null) {
        final photoRef = FirebaseStorage.instance
            .ref()
            .child('profile_photos/${user.uid}/profile.jpg');
        await photoRef.putFile(
          File(selectedImage!.path),
          SettableMetadata(contentType: 'image/jpeg'),
        );
        savedPhotoUrl = await photoRef.getDownloadURL();
      }
      final userRef =
          FirebaseFirestore.instance.collection('users').doc(user.uid);
      final privateSnapshot = await userRef.get();
      final consent =
          (privateSnapshot.data()?['visibilityConsent'] as bool?) ?? false;

      final batch = FirebaseFirestore.instance.batch();
      batch.set(
        userRef,
        {
          'uid': user.uid,
          'displayName': name,
          'bio': bioController.text.trim(),
          'photoUrl': savedPhotoUrl,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      final publicRef = FirebaseFirestore.instance
          .collection('publicProfiles')
          .doc(user.uid);
      if (consent) {
        batch.set(
          publicRef,
          {
            'uid': user.uid,
            'displayName': name,
            'bio': bioController.text.trim(),
            'photoUrl': savedPhotoUrl,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      } else {
        batch.delete(publicRef);
      }
      await batch.commit();
      if (mounted) {
        setState(() {
          photoUrl = savedPhotoUrl;
          selectedImage = null;
          message = tr(widget.language, 'profileSaved');
        });
      }
    } catch (error) {
      debugPrint('NEARBY profile save error: $error');
      if (mounted) setState(() => message = tr(widget.language, 'error'));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(title: Text(tr(widget.language, 'profile'))),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Builder(builder: (context) {
                    final ImageProvider? avatarImage = selectedImage != null
                        ? FileImage(File(selectedImage!.path))
                        : (photoUrl != null ? NetworkImage(photoUrl!) : null);
                    return Column(
                      children: [
                        CircleAvatar(
                          radius: 52,
                          backgroundColor: const Color(0xFF1B2231),
                          backgroundImage: avatarImage,
                          child: avatarImage == null
                              ? const Icon(Icons.person, size: 52, color: Color(0xFF19C7B5))
                              : null,
                        ),
                        TextButton.icon(
                          onPressed: saving ? null : choosePhoto,
                          icon: const Icon(Icons.camera_alt_outlined),
                          label: Text(tr(widget.language, 'changePhoto')),
                        ),
                      ],
                    );
                  }),
                  const SizedBox(height: 12),
                  Text(user?.email ?? '', style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 28),
                  TextField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: tr(widget.language, 'displayName'),
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: bioController,
                    maxLines: 3,
                    maxLength: 160,
                    decoration: InputDecoration(
                      labelText: tr(widget.language, 'bio'),
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.notes),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: saving ? null : saveProfile,
                      child: saving
                          ? const CircularProgressIndicator()
                          : Text(tr(widget.language, 'saveProfile')),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(message, textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFF19C7B5))),
                ],
              ),
            ),
    );
  }
}

