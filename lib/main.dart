import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'firebase_options.dart';
// Helper: display base64 or network image
Widget petImage(String? url, {BoxFit fit = BoxFit.cover}) {
  if (url == null || url.isEmpty) {
    return const Icon(Icons.pets, size: 40, color: Colors.grey);
  }
  if (url.startsWith('data:image')) {
    final base64Str = url.split(',').last;
    return Image.memory(base64Decode(base64Str), fit: fit);
  }
  return Image.network(url, fit: fit,
      errorBuilder: (_, __, ___) =>
          const Icon(Icons.pets, size: 40, color: Colors.grey));
}
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const PetConnectApp());
}
class PetConnectApp extends StatelessWidget {
  const PetConnectApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PetConnect',
      theme: ThemeData(
        useMaterial3: true,
        textTheme: GoogleFonts.poppinsTextTheme(),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF6B35),
        ),
      ),
      home: const LoginPage(),
    );
  }
}
///////////////////////////////////////////////////////////////
/// LOGIN PAGE
///////////////////////////////////////////////////////////////
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}
class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  Future<void> loginUser() async {
    try {
      UserCredential userCredential =
          await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );
      String uid = userCredential.user!.uid;
      DocumentSnapshot userData = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      String role = userData['role'];
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => HomeRouter(role: role)),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? "Login Failed")),
        );
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F5),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: Column(
            children: [
              Text('🐾 PetConnect',
                  style: GoogleFonts.poppins(
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFFF6B35))),
              const SizedBox(height: 10),
              Text('Login to your account',
                  style: GoogleFonts.poppins(fontSize: 16)),
              const SizedBox(height: 40),
              TextField(
                controller: emailController,
                decoration: InputDecoration(
                  labelText: 'Email',
                  prefixIcon: const Icon(Icons.email),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15)),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: passwordController,
                obscureText: !_isPasswordVisible,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15)),
                  suffixIcon: IconButton(
                    icon: Icon(_isPasswordVisible
                        ? Icons.visibility
                        : Icons.visibility_off),
                    onPressed: () => setState(
                        () => _isPasswordVisible = !_isPasswordVisible),
                  ),
                ),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: loginUser,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF6B35),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15)),
                  ),
                  child: Text('Login',
                      style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("No account yet?"),
                  TextButton(
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const RegisterPage())),
                    child: const Text("Register"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
///////////////////////////////////////////////////////////////
/// REGISTER PAGE
///////////////////////////////////////////////////////////////
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}
class _RegisterPageState extends State<RegisterPage> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  String selectedRole = 'Adopter';
  Future<void> registerUser() async {
    try {
      UserCredential userCredential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );
      String uid = userCredential.user!.uid;
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'name': nameController.text.trim(),
        'email': emailController.text.trim(),
        'role': selectedRole,
        'createdAt': Timestamp.now(),
      });
      // Sign out so user must log in manually
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('🎉 Registration Successful!'),
            content: const Text(
                'Your account has been created. Please login to continue.'),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF6B35)),
                onPressed: () => Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                  (route) => false,
                ),
                child: const Text('Go to Login',
                    style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? "Registration Failed")),
        );
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B35),
        title: Text('Register',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(25),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Text('Create Account',
                style: GoogleFonts.poppins(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFFF6B35))),
            const SizedBox(height: 40),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: 'Full Name',
                prefixIcon: const Icon(Icons.person),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15)),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: emailController,
              decoration: InputDecoration(
                labelText: 'Email',
                prefixIcon: const Icon(Icons.email),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15)),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: passwordController,
              obscureText: !_isPasswordVisible,
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15)),
                suffixIcon: IconButton(
                  icon: Icon(_isPasswordVisible
                      ? Icons.visibility
                      : Icons.visibility_off),
                  onPressed: () => setState(
                      () => _isPasswordVisible = !_isPasswordVisible),
                ),
              ),
            ),
            const SizedBox(height: 25),
            DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: selectedRole,
              decoration: InputDecoration(
                labelText: 'Select Role',
                prefixIcon: const Icon(Icons.people),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15)),
              ),
              items: const [
                DropdownMenuItem(value: 'Adopter', child: Text('Adopter')),
                DropdownMenuItem(
                    value: 'Shelter Staff', child: Text('Shelter Staff')),
              ],
              onChanged: (value) => setState(() => selectedRole = value!),
            ),
            const SizedBox(height: 35),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: registerUser,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF6B35),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                ),
                child: Text('Register',
                    style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
///////////////////////////////////////////////////////////////
/// HOME ROUTER
///////////////////////////////////////////////////////////////
class HomeRouter extends StatelessWidget {
  final String role;
  const HomeRouter({super.key, required this.role});
  @override
  Widget build(BuildContext context) {
    if (role == 'Shelter Staff') {
      return const AdminDashboard();
    } else {
      return const UserDashboard();
    }
  }
}
///////////////////////////////////////////////////////////////
/// USER DASHBOARD
///////////////////////////////////////////////////////////////
class UserDashboard extends StatelessWidget {
  const UserDashboard({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B35),
        title: Text('🐾 PetConnect',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      drawer: Drawer(
        child: ListView(
          children: [
            FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance
                  .collection('users')
                  .doc(FirebaseAuth.instance.currentUser?.uid ?? '')
                  .get(),
              builder: (context, snapshot) {
                final data =
                    snapshot.data?.data() as Map<String, dynamic>? ?? {};
                final name = data['name'] ?? 'User';
                final email = data['email'] ?? '';
                return DrawerHeader(
                  decoration: const BoxDecoration(color: Color(0xFFFF6B35)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const UserProfilePage())),
                        child: CircleAvatar(
                          radius: 35,
                          backgroundColor: Colors.white,
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : '?',
                            style: const TextStyle(
                                fontSize: 30,
                                color: Color(0xFFFF6B35),
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(name,
                          style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold)),
                      Text(email,
                          style: GoogleFonts.poppins(
                              color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Home'),
              onTap: () => Navigator.pushReplacement(context,
                  MaterialPageRoute(builder: (_) => const UserDashboard())),
            ),
            ListTile(
              leading: const Icon(Icons.pets),
              title: const Text('Browse Pets'),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const BrowsePetsPage())),
            ),
            ListTile(
              leading: const Icon(Icons.favorite),
              title: const Text('Favorites'),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const FavoritesPage())),
            ),
            ListTile(
              leading: const Icon(Icons.people_alt_outlined),
              title: const Text('Community Feed'),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const CommunityFeedPage())),
            ),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('My Profile'),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const UserProfilePage())),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.assignment),
              title: const Text('My Applications'),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const MyApplicationsPage())),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () async {
                await FirebaseAuth.instance.signOut();
                if (context.mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                    (route) => false,
                  );
                }
              },
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Find Your Perfect Pet ❤️',
                style: GoogleFonts.poppins(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFFF6B35))),
            const SizedBox(height: 25),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const BrowsePetsPage())),
                    child: _categoryCard('Dogs', Icons.pets, Colors.orange),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const BrowsePetsPage())),
                    child: _categoryCard('Cats', Icons.pets, Colors.teal),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const CommunityFeedPage())),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF6B35), Color(0xFFFF9A6C)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.people_alt, color: Colors.white, size: 36),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Community Feed',
                              style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16)),
                          Text('See pets posted by other users for adoption',
                              style: GoogleFonts.poppins(
                                  color: Colors.white70, fontSize: 12)),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios,
                        color: Colors.white, size: 16),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 25),
            Text('Available Pets',
                style: GoogleFonts.poppins(
                    fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('pets')
                  .where('status', isEqualTo: 'Available')
                  .snapshots(), // orderBy removed - sorted in-memory
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'No pets available right now.',
                        style: GoogleFonts.poppins(color: Colors.grey),
                      ),
                    ),
                  );
                }
                final pets = List<QueryDocumentSnapshot>.from(snapshot.data!.docs);
                pets.sort((a, b) {
                  final aTs = (a.data() as Map)['addedAt'] as Timestamp?;
                  final bTs = (b.data() as Map)['addedAt'] as Timestamp?;
                  if (aTs == null) return 1;
                  if (bTs == null) return -1;
                  return bTs.compareTo(aTs);
                });
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: pets.length,
                  itemBuilder: (context, index) {
                    final pet = pets[index].data() as Map<String, dynamic>;
                    final petId = pets[index].id;
                    return _petCard(
                      context: context,
                      petId: petId,
                      petName: pet['name'] ?? '',
                      breed: pet['breed'] ?? '',
                      age: pet['age'] ?? '',
                      image: pet['imageUrl'] ?? '',
                      postedBy: pet['postedByName'] ?? '',
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
  Widget _categoryCard(String title, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: color, borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 40),
          const SizedBox(height: 10),
          Text(title,
              style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18)),
        ],
      ),
    );
  }
  Widget _petCard({
    required BuildContext context,
    String petId = '',
    required String petName,
    required String breed,
    required String age,
    required String image,
    String postedBy = '',
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      margin: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(20)),
            child: image.isNotEmpty
                ? Image.network(image,
                    height: 200, width: double.infinity, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 200,
                      color: Colors.grey[100],
                      child: const Center(
                          child: Icon(Icons.pets, size: 60, color: Colors.grey)),
                    ))
                : Container(
                    height: 200,
                    color: const Color(0xFFFFEDE5),
                    child: const Center(
                        child: Text('🐾', style: TextStyle(fontSize: 60))),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(petName,
                    style: GoogleFonts.poppins(
                        fontSize: 22, fontWeight: FontWeight.bold)),
                Text(breed, style: GoogleFonts.poppins(color: Colors.grey.shade700)),
                Text(age, style: GoogleFonts.poppins(color: Colors.grey.shade600)),
                if (postedBy.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('Posted by $postedBy',
                      style: GoogleFonts.poppins(
                          fontSize: 12, color: Colors.grey)),
                ],
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF6B35),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12))),
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => AdoptionApplicationPage(
                                petName: petName, petId: petId))),
                    child: const Text('Apply for Adoption',
                        style: TextStyle(color: Colors.white)),
                  ),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final uid = FirebaseAuth.instance.currentUser!.uid;
                    await FirebaseFirestore.instance
                        .collection('favorites')
                        .add({
                      'userId': uid,
                      'petName': petName,
                      'breed': breed,
                      'species': 'Unknown',
                      'imageUrl': image,
                      'addedAt': Timestamp.now(),
                    });
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text('$petName added to favorites! ❤️')),
                      );
                    }
                  },
                  icon: const Icon(Icons.favorite_border, color: Colors.red),
                  label: const Text('Add to Favorites',
                      style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
///////////////////////////////////////////////////////////////
/// COMMUNITY FEED PAGE
///////////////////////////////////////////////////////////////
class CommunityFeedPage extends StatefulWidget {
  const CommunityFeedPage({super.key});
  @override
  State<CommunityFeedPage> createState() => _CommunityFeedPageState();
}
class _CommunityFeedPageState extends State<CommunityFeedPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B35),
        title: Text('🐾 Community Feed',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('community_posts')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.pets, size: 64, color: Color(0xFFFF6B35)),
                  const SizedBox(height: 16),
                  Text('No posts yet!',
                      style: GoogleFonts.poppins(
                          fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Be the first to post a pet for adoption.',
                      style: GoogleFonts.poppins(color: Colors.grey)),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF6B35),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12))),
                    icon: const Icon(Icons.add, color: Colors.white),
                    label: Text('Post a Pet',
                        style: GoogleFonts.poppins(color: Colors.white)),
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(
                            builder: (_) => const CreatePostPage())),
                  ),
                ],
              ),
            );
          }
          final posts = snapshot.data!.docs;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: posts.length,
            itemBuilder: (context, index) {
              final post = posts[index].data() as Map<String, dynamic>;
              final postId = posts[index].id;
              final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
              final isOwner = post['userId'] == currentUid;
              return _PostCard(
                post: post,
                postId: postId,
                isOwner: isOwner,
              );
            },
          );
        },
      ),
    );
  }
}
class _PostCard extends StatelessWidget {
  final Map<String, dynamic> post;
  final String postId;
  final bool isOwner;
  const _PostCard({
    required this.post,
    required this.postId,
    required this.isOwner,
  });
  @override
  Widget build(BuildContext context) {
    final createdAt = post['createdAt'] as Timestamp?;
    final timeAgo = createdAt != null
        ? _formatTimeAgo(createdAt.toDate())
        : '';
    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: poster info
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 0),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFFFF6B35).withValues(alpha: 0.15),
                  child: Text(
                    (post['posterName'] ?? '?')[0].toUpperCase(),
                    style: const TextStyle(
                        color: Color(0xFFFF6B35), fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(post['posterName'] ?? 'Anonymous',
                          style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold, fontSize: 14)),
                      Text(timeAgo,
                          style: GoogleFonts.poppins(
                              fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ),
                if (isOwner)
                  PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'delete') {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('Delete Post'),
                            content: const Text(
                                'Are you sure you want to delete this post?'),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.pop(context, false),
                                child: const Text('Cancel'),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red),
                                onPressed: () =>
                                    Navigator.pop(context, true),
                                child: const Text('Delete',
                                    style: TextStyle(color: Colors.white)),
                              ),
                            ],
                          ),
                        );
                        if (confirm == true) {
                          await FirebaseFirestore.instance
                              .collection('community_posts')
                              .doc(postId)
                              .delete();
                        }
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, color: Colors.red, size: 18),
                            SizedBox(width: 8),
                            Text('Delete', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          // Pet image
          if (post['imageUrl'] != null && post['imageUrl'].toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  post['imageUrl'],
                  height: 220,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 120,
                    color: Colors.grey[100],
                    child: const Icon(Icons.broken_image, color: Colors.grey),
                  ),
                ),
              ),
            ),
          // Pet details
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(post['petName'] ?? 'Unknown Pet',
                      style: GoogleFonts.poppins(
                          fontSize: 20, fontWeight: FontWeight.bold)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF6B35).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(post['species'] ?? '',
                      style: GoogleFonts.poppins(
                          color: const Color(0xFFFF6B35),
                          fontWeight: FontWeight.bold,
                          fontSize: 13)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 6,
              children: [
                if (post['breed'] != null && post['breed'].toString().isNotEmpty)
                  _InfoChip(Icons.info_outline, post['breed']),
                if (post['age'] != null && post['age'].toString().isNotEmpty)
                  _InfoChip(Icons.cake_outlined, post['age']),
                if (post['location'] != null &&
                    post['location'].toString().isNotEmpty)
                  _InfoChip(Icons.place_outlined, post['location']),
              ],
            ),
          ),
          if (post['description'] != null &&
              post['description'].toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Text(post['description'],
                  style: GoogleFonts.poppins(
                      fontSize: 14, color: Colors.black87)),
            ),
          // Mini map if lat/lng available
          if (post['latitude'] != null && post['longitude'] != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pickup Location',
                      style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[700])),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FullMapPage(
                          lat: (post['latitude'] as num).toDouble(),
                          lng: (post['longitude'] as num).toDouble(),
                          label: post['petName'] ?? 'Pet Location',
                          posterName: post['posterName'] ?? '',
                        ),
                      ),
                    ),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF6B35).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFF6B35).withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.location_pin, color: Color(0xFFFF6B35), size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(post['location'] ?? 'Location pinned',
                                    style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600)),
                                Text(
                                  'Lat: ${(post['latitude'] as num).toStringAsFixed(4)}, Lng: ${(post['longitude'] as num).toStringAsFixed(4)}',
                                  style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          // Contact button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF6B35),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.message_outlined, color: Colors.white),
                label: Text('Contact Owner',
                    style: GoogleFonts.poppins(
                        color: Colors.white, fontWeight: FontWeight.bold)),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => AlertDialog(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                      title: Text('Contact Info',
                          style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold)),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Posted by: ${post['posterName'] ?? 'N/A'}',
                              style: GoogleFonts.poppins()),
                          const SizedBox(height: 6),
                          Text('Contact: ${post['contact'] ?? 'Not provided'}',
                              style: GoogleFonts.poppins()),
                        ],
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
  String _formatTimeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${date.day}/${date.month}/${date.year}';
  }
}
class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip(this.icon, this.label);
  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 14, color: Colors.grey[700]),
      label: Text(label,
          style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[800])),
      backgroundColor: Colors.grey[100],
      padding: EdgeInsets.zero,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}
///////////////////////////////////////////////////////////////
/// CREATE POST PAGE
///////////////////////////////////////////////////////////////
class CreatePostPage extends StatefulWidget {
  const CreatePostPage({super.key});
  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}
class _CreatePostPageState extends State<CreatePostPage> {
  final petNameController = TextEditingController();
  final breedController = TextEditingController();
  final ageController = TextEditingController();
  final descriptionController = TextEditingController();
  final contactController = TextEditingController();
  final locationController = TextEditingController();
  String selectedSpecies = 'Dogs';
  bool isLoading = false;
  XFile? _pickedImage;
  final latController = TextEditingController();
  final lngController = TextEditingController();
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (image != null) {
      setState(() => _pickedImage = image);
    }
  }
  Future<String?> _uploadImage(String uid) async {
    if (_pickedImage == null) return null;
    final ref = FirebaseStorage.instance
        .ref()
        .child('community_posts/$uid/${DateTime.now().millisecondsSinceEpoch}');
    UploadTask task;
    if (kIsWeb) {
      final bytes = await _pickedImage!.readAsBytes();
      task = ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    } else {
      task = ref.putFile(File(_pickedImage!.path));
    }
    final snapshot = await task;
    return await snapshot.ref.getDownloadURL();
  }
  Future<void> _submitPost() async {
    if (petNameController.text.trim().isEmpty ||
        contactController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pet name and contact are required.')),
      );
      return;
    }
    setState(() => isLoading = true);
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      final posterName = userDoc['name'] ?? 'Anonymous';
      String? uploadedImageUrl;
      uploadedImageUrl = await _uploadImage(uid);
      await FirebaseFirestore.instance.collection('community_posts').add({
        'userId': uid,
        'posterName': posterName,
        'petName': petNameController.text.trim(),
        'species': selectedSpecies,
        'breed': breedController.text.trim(),
        'age': ageController.text.trim(),
        'description': descriptionController.text.trim(),
        'imageUrl': uploadedImageUrl ?? '',
        'contact': contactController.text.trim(),
        'location': locationController.text.trim(),
        'latitude': double.tryParse(latController.text.trim()),
        'longitude': double.tryParse(lngController.text.trim()),
        'createdAt': Timestamp.now(),
      });
      setState(() => isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Post published! 🐾')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => isLoading = false);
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
      backgroundColor: const Color(0xFFFFF8F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B35),
        title: Text('Post a Pet for Adoption',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pet Details',
                style: GoogleFonts.poppins(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _buildField(petNameController, 'Pet Name *', Icons.pets),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: selectedSpecies,
              decoration: InputDecoration(
                labelText: 'Species *',
                prefixIcon: const Icon(Icons.category_outlined),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none),
              ),
              items: ['Dogs', 'Cats']
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (v) => setState(() => selectedSpecies = v!),
            ),
            const SizedBox(height: 14),
            _buildField(breedController, 'Breed', Icons.info_outline),
            const SizedBox(height: 14),
            _buildField(ageController, 'Age (e.g. 2 years)', Icons.cake_outlined),
            const SizedBox(height: 14),
            _buildField(locationController, 'Location Label (e.g. Cebu City)', Icons.place_outlined),
            const SizedBox(height: 14),
            // Map picker
            Text('Location Coordinates (Optional)',
                style: GoogleFonts.poppins(
                    fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text('Enter latitude and longitude manually',
                style: GoogleFonts.poppins(
                    fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _buildField(latController, 'Latitude', Icons.my_location),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildField(lngController, 'Longitude', Icons.my_location),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _buildField(contactController, 'Contact (phone/email) *', Icons.contact_phone_outlined),
            const SizedBox(height: 20),
            // Image picker
            Text('Pet Photo',
                style: GoogleFonts.poppins(
                    fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                width: double.infinity,
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _pickedImage != null
                        ? const Color(0xFFFF6B35)
                        : Colors.grey.shade300,
                    width: 2,
                  ),
                ),
                child: _pickedImage != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: kIsWeb
                            ? Image.network(_pickedImage!.path,
                                fit: BoxFit.cover,
                                width: double.infinity)
                            : Image.file(File(_pickedImage!.path),
                                fit: BoxFit.cover,
                                width: double.infinity),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate_outlined,
                              size: 52, color: Colors.grey.shade400),
                          const SizedBox(height: 10),
                          Text('Tap to choose a photo',
                              style: GoogleFonts.poppins(
                                  color: Colors.grey.shade500)),
                          const SizedBox(height: 4),
                          Text('From your gallery',
                              style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: Colors.grey.shade400)),
                        ],
                      ),
              ),
            ),
            if (_pickedImage != null) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => setState(() => _pickedImage = null),
                icon: const Icon(Icons.close, size: 16, color: Colors.red),
                label: Text('Remove photo',
                    style: GoogleFonts.poppins(
                        color: Colors.red, fontSize: 13)),
              ),
            ],
            const SizedBox(height: 14),
            TextFormField(
              controller: descriptionController,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: 'Description',
                hintText: 'Tell people about this pet...',
                alignLabelWithHint: true,
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(bottom: 64),
                  child: Icon(Icons.notes),
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF6B35),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: isLoading ? null : _submitPost,
                child: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text('Publish Post',
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildField(
      TextEditingController controller, String label, IconData icon) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none),
      ),
    );
  }
}
///////////////////////////////////////////////////////////////
/// USER PROFILE PAGE
///////////////////////////////////////////////////////////////
class UserProfilePage extends StatelessWidget {
  const UserProfilePage({super.key});
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B35),
        title: Text('My Profile',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection('users').doc(uid).get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final userData =
              snapshot.data?.data() as Map<String, dynamic>? ?? {};
          final name = userData['name'] ?? 'User';
          final email = userData['email'] ?? '';
          final role = userData['role'] ?? 'Adopter';
          return SingleChildScrollView(
            child: Column(
              children: [
                // Profile header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 36),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFF6B35),
                    borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(32)),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 48,
                        backgroundColor: Colors.white,
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: const TextStyle(
                              fontSize: 40,
                              color: Color(0xFFFF6B35),
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(name,
                          style: GoogleFonts.poppins(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                      const SizedBox(height: 4),
                      Text(email,
                          style: GoogleFonts.poppins(
                              fontSize: 14, color: Colors.white70)),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(role,
                            style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                // Stats row
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('community_posts')
                      .where('userId', isEqualTo: uid)
                      .snapshots(),
                  builder: (context, postSnap) {
                    final communityCount = postSnap.data?.docs.length ?? 0;
                    return StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('pets')
                          .where('postedBy', isEqualTo: uid)
                          .snapshots(),
                      builder: (context, petSnap) {
                        final petCount = petSnap.data?.docs.length ?? 0;
                        final totalPosts = communityCount + petCount;
                        return StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('applications')
                              .where('applicantId', isEqualTo: uid)
                              .snapshots(),
                          builder: (context, appSnap) {
                            final appCount = appSnap.data?.docs.length ?? 0;
                            return Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _StatBox('Posts', totalPosts.toString(), Icons.pets),
                                _StatBox('Applications', appCount.toString(),
                                    Icons.assignment),
                              ],
                            );
                          },
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 28),
                // ── MY PET LISTINGS (from pets collection) ──
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('My Pet Listings',
                        style: GoogleFonts.poppins(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 12),
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('pets')
                      .where('postedBy', isEqualTo: uid)
                      .snapshots(), // orderBy removed - sorted in-memory
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 8),
                        child: Text('No pet listings yet.',
                            style: GoogleFonts.poppins(color: Colors.grey)),
                      );
                    }
                    final pets = snapshot.data!.docs;
                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: pets.length,
                      itemBuilder: (context, index) {
                        final pet = pets[index].data() as Map<String, dynamic>;
                        final petId = pets[index].id;
                        final status = pet['status'] ?? 'Available';
                        return Card(
                          margin: const EdgeInsets.only(bottom: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                          elevation: 2,
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                // Pet image/emoji
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: pet['imageUrl'] != null &&
                                          pet['imageUrl'].toString().isNotEmpty
                                      ? Image.network(
                                          pet['imageUrl'],
                                          width: 70,
                                          height: 70,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              Container(
                                            width: 70,
                                            height: 70,
                                            color: const Color(0xFFFFEDE5),
                                            child: const Center(
                                                child: Text('🐾',
                                                    style: TextStyle(
                                                        fontSize: 30))),
                                          ),
                                        )
                                      : Container(
                                          width: 70,
                                          height: 70,
                                          color: const Color(0xFFFFEDE5),
                                          child: const Center(
                                              child: Text('🐾',
                                                  style: TextStyle(
                                                      fontSize: 30))),
                                        ),
                                ),
                                const SizedBox(width: 14),
                                // Pet details
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(pet['name'] ?? '',
                                          style: GoogleFonts.poppins(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15)),
                                      Text(
                                          '${pet['breed'] ?? ''} · ${pet['age'] ?? ''}',
                                          style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              color: Colors.grey.shade600)),
                                      const SizedBox(height: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: status == 'Available'
                                              ? Colors.green.shade50
                                              : status == 'Adopted'
                                                  ? Colors.blue.shade50
                                                  : Colors.orange.shade50,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          border: Border.all(
                                            color: status == 'Available'
                                                ? Colors.green
                                                : status == 'Adopted'
                                                    ? Colors.blue
                                                    : Colors.orange,
                                          ),
                                        ),
                                        child: Text(
                                          status,
                                          style: GoogleFonts.poppins(
                                            fontSize: 11,
                                            color: status == 'Available'
                                                ? Colors.green.shade700
                                                : status == 'Adopted'
                                                    ? Colors.blue.shade700
                                                    : Colors.orange.shade700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // Edit / Delete buttons
                                Column(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit,
                                          color: Color(0xFFFF6B35)),
                                      tooltip: 'Edit',
                                      onPressed: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => EditPetPage(
                                              petId: petId, petData: pet),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline,
                                          color: Colors.red),
                                      tooltip: 'Delete',
                                      onPressed: () async {
                                        final confirm =
                                            await showDialog<bool>(
                                          context: context,
                                          builder: (_) => AlertDialog(
                                            title:
                                                const Text('Delete Pet Listing'),
                                            content: Text(
                                                'Delete ${pet['name']}? This cannot be undone.'),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(
                                                        context, false),
                                                child:
                                                    const Text('Cancel'),
                                              ),
                                              ElevatedButton(
                                                style:
                                                    ElevatedButton.styleFrom(
                                                        backgroundColor:
                                                            Colors.red),
                                                onPressed: () =>
                                                    Navigator.pop(
                                                        context, true),
                                                child: const Text(
                                                    'Delete',
                                                    style: TextStyle(
                                                        color: Colors.white)),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (confirm == true) {
                                          await FirebaseFirestore.instance
                                              .collection('pets')
                                              .doc(petId)
                                              .delete();
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                    'Pet listing deleted.'),
                                                backgroundColor: Colors.red,
                                              ),
                                            );
                                          }
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 28),
                // ── MY COMMUNITY POSTS ──
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('My Pet Posts',
                        style: GoogleFonts.poppins(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 12),
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('community_posts')
                      .where('userId', isEqualTo: uid)
                      .orderBy('createdAt', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          children: [
                            Icon(Icons.pets, size: 48, color: Colors.grey[300]),
                            const SizedBox(height: 12),
                            Text("You haven't posted any pets yet.",
                                style: GoogleFonts.poppins(color: Colors.grey)),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFFF6B35),
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(12))),
                              icon: const Icon(Icons.add, color: Colors.white),
                              label: Text('Post a Pet',
                                  style: GoogleFonts.poppins(
                                      color: Colors.white)),
                              onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const CreatePostPage())),
                            ),
                          ],
                        ),
                      );
                    }
                    final posts = snapshot.data!.docs;
                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: posts.length,
                      itemBuilder: (context, index) {
                        final post =
                            posts[index].data() as Map<String, dynamic>;
                        final postId = posts[index].id;
                        return _PostCard(
                          post: post,
                          postId: postId,
                          isOwner: true,
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 30),
              ],
            ),
          );
        },
      ),
    );
  }
}
class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _StatBox(this.label, this.value, this.icon);
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 140,
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFFFF6B35), size: 28),
          const SizedBox(height: 6),
          Text(value,
              style: GoogleFonts.poppins(
                  fontSize: 24, fontWeight: FontWeight.bold)),
          Text(label,
              style: GoogleFonts.poppins(
                  fontSize: 13, color: Colors.grey)),
        ],
      ),
    );
  }
}
///////////////////////////////////////////////////////////////
/// FULL LOCATION PAGE (tap from post card)
///////////////////////////////////////////////////////////////
class FullMapPage extends StatelessWidget {
  final double lat;
  final double lng;
  final String label;
  final String posterName;
  const FullMapPage({
    super.key,
    required this.lat,
    required this.lng,
    required this.label,
    required this.posterName,
  });
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B35),
        title: Text(label,
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.location_pin, color: Color(0xFFFF6B35), size: 64),
              const SizedBox(height: 16),
              Text(label,
                  style: GoogleFonts.poppins(
                      fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('Posted by: $posterName',
                  style: GoogleFonts.poppins(color: Colors.grey)),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF6B35).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFF6B35).withValues(alpha: 0.3)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Latitude', style: GoogleFonts.poppins(color: Colors.grey)),
                        Text(lat.toStringAsFixed(6),
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Longitude', style: GoogleFonts.poppins(color: Colors.grey)),
                        Text(lng.toStringAsFixed(6),
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
///////////////////////////////////////////////////////////////
/// COMMUNITY MAP PAGE (Admin view of all post locations)
///////////////////////////////////////////////////////////////
class CommunityMapPage extends StatelessWidget {
  const CommunityMapPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B35),
        title: Text('Pet Post Locations',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('community_posts')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data?.docs ?? [];
          final postsWithLocation = docs
              .map((d) => d.data() as Map<String, dynamic>)
              .where((d) => d['latitude'] != null && d['longitude'] != null)
              .toList();
          if (postsWithLocation.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.location_off_outlined,
                      size: 64, color: Color(0xFFFF6B35)),
                  const SizedBox(height: 16),
                  Text('No pinned locations yet',
                      style: GoogleFonts.poppins(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text("Users haven't pinned locations on their posts yet.",
                      style: GoogleFonts.poppins(color: Colors.grey)),
                ],
              ),
            );
          }
          return Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                color: const Color(0xFFFF6B35).withValues(alpha: 0.08),
                child: Row(
                  children: [
                    const Icon(Icons.location_pin, color: Color(0xFFFF6B35), size: 18),
                    const SizedBox(width: 6),
                    Text('${postsWithLocation.length} pinned post${postsWithLocation.length == 1 ? '' : 's'}',
                        style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold, fontSize: 13)),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: postsWithLocation.length,
                  itemBuilder: (context, index) {
                    final data = postsWithLocation[index];
                    final lat = (data['latitude'] as num).toDouble();
                    final lng = (data['longitude'] as num).toDouble();
                    return Card(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.location_pin,
                                    color: Color(0xFFFF6B35), size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(data['petName'] ?? 'Unknown Pet',
                                      style: GoogleFonts.poppins(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text('${data['species'] ?? ''} • ${data['breed'] ?? ''}',
                                style: GoogleFonts.poppins(color: Colors.grey)),
                            const SizedBox(height: 4),
                            Text('Posted by: ${data['posterName'] ?? 'N/A'}',
                                style: GoogleFonts.poppins(fontSize: 13)),
                            Text('Location: ${data['location'] ?? 'No label'}',
                                style: GoogleFonts.poppins(
                                    fontSize: 13, color: const Color(0xFFFF6B35))),
                            Text('Contact: ${data['contact'] ?? 'N/A'}',
                                style: GoogleFonts.poppins(fontSize: 13)),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Lat: ${lat.toStringAsFixed(5)}, Lng: ${lng.toStringAsFixed(5)}',
                                style: GoogleFonts.poppins(
                                    fontSize: 11, color: Colors.grey[600]),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
///////////////////////////////////////////////////////////////
/// ADMIN DASHBOARD
///////////////////////////////////////////////////////////////
class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B35),
        title: Text('Shelter Dashboard',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      drawer: Drawer(
        child: ListView(
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: Color(0xFFFF6B35)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 35,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.admin_panel_settings, size: 40),
                  ),
                  const SizedBox(height: 10),
                  Text('Shelter Staff',
                      style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard),
              title: const Text('Dashboard'),
              onTap: () => Navigator.pushReplacement(context,
                  MaterialPageRoute(
                      builder: (_) => const AdminDashboard())),
            ),
            ListTile(
              leading: const Icon(Icons.pets),
              title: const Text('Manage Pets'),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(
                      builder: (_) => const ManagePetsPage())),
            ),
            ListTile(
              leading: const Icon(Icons.assignment),
              title: const Text('Applications'),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const ManageApplicationsPage())),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () async {
                await FirebaseAuth.instance.signOut();
                if (context.mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                    (route) => false,
                  );
                }
              },
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dashboard Overview',
                style: GoogleFonts.poppins(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFFF6B35))),
            const SizedBox(height: 25),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 15,
              mainAxisSpacing: 15,
              children: const [
                _LiveStatCard(
                  collection: 'pets',
                  label: 'Total Pets',
                  icon: Icons.pets,
                  color: Colors.orange,
                ),
                _LiveStatCard(
                  collection: 'applications',
                  label: 'Applications',
                  icon: Icons.assignment,
                  color: Colors.teal,
                ),
                _LiveStatCard(
                  collection: 'pets',
                  label: 'Adopted',
                  icon: Icons.favorite,
                  color: Colors.pink,
                  filterField: 'status',
                  filterValue: 'Adopted',
                ),
                _LiveStatCard(
                  collection: 'applications',
                  label: 'Pending',
                  icon: Icons.hourglass_empty,
                  color: Colors.blue,
                  filterField: 'status',
                  filterValue: 'Pending',
                ),
              ],
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFFFF6B35),
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const ManagePetsPage())),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
class _LiveStatCard extends StatelessWidget {
  final String collection;
  final String label;
  final IconData icon;
  final Color color;
  final String? filterField;
  final String? filterValue;
  const _LiveStatCard({
    required this.collection,
    required this.label,
    required this.icon,
    required this.color,
    this.filterField,
    this.filterValue,
  });
  @override
  Widget build(BuildContext context) {
    final Query query = (filterField != null && filterValue != null)
        ? FirebaseFirestore.instance
            .collection(collection)
            .where(filterField!, isEqualTo: filterValue)
        : FirebaseFirestore.instance.collection(collection);
    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        final count =
            snapshot.hasData ? snapshot.data!.docs.length : 0;
        return Container(
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white, size: 45),
                const SizedBox(height: 10),
                snapshot.connectionState == ConnectionState.waiting
                    ? const CircularProgressIndicator(
                        color: Colors.white)
                    : Text('$count',
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold)),
                Text(label,
                    style: GoogleFonts.poppins(
                        color: Colors.white, fontSize: 15)),
              ],
            ),
          ),
        );
      },
    );
  }
}
///////////////////////////////////////////////////////////////
/// BROWSE PETS PAGE
///////////////////////////////////////////////////////////////
class BrowsePetsPage extends StatefulWidget {
  const BrowsePetsPage({super.key});
  @override
  State<BrowsePetsPage> createState() => _BrowsePetsPageState();
}
class _BrowsePetsPageState extends State<BrowsePetsPage> {
  String selectedFilter = 'All';
  final List<String> filters = ['All', 'Dogs', 'Cats'];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B35),
        title: const Text('🐾 Browse Pets',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          Container(
            height: 60,
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 10),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: filters.length,
              itemBuilder: (context, index) {
                final filter = filters[index];
                final isSelected = selectedFilter == filter;
                return GestureDetector(
                  onTap: () =>
                      setState(() => selectedFilter = filter),
                  child: Container(
                    margin: const EdgeInsets.only(right: 10),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFFF6B35)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border:
                          Border.all(color: const Color(0xFFFF6B35)),
                    ),
                    child: Text(filter,
                        style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFFFF6B35),
                            fontWeight: FontWeight.bold)),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: selectedFilter == 'All'
                  ? FirebaseFirestore.instance
                      .collection('pets')
                      .where('status', isEqualTo: 'Available')
                      .snapshots()
                  : FirebaseFirestore.instance
                      .collection('pets')
                      .where('species', isEqualTo: selectedFilter)
                      .where('status', isEqualTo: 'Available')
                      .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator());
                }
                if (!snapshot.hasData ||
                    snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('🐾',
                            style: TextStyle(fontSize: 60)),
                        SizedBox(height: 16),
                        Text('No pets available yet.',
                            style: TextStyle(
                                fontSize: 18, color: Colors.grey)),
                      ],
                    ),
                  );
                }
                final pets = snapshot.data!.docs;
                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.75,
                  ),
                  itemCount: pets.length,
                  itemBuilder: (context, index) {
                    final pet = pets[index].data()
                        as Map<String, dynamic>;
                    return GestureDetector(
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  AdoptionApplicationPage(
                                      petName: pet['name'] ??
                                          'Unknown'))),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withValues(alpha: 0.15),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius:
                                  const BorderRadius.vertical(
                                      top: Radius.circular(16)),
                              child: SizedBox(
                                height: 150, width: double.infinity,
                                child: petImage(pet['imageUrl'])),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(pet['name'] ?? 'Unknown',
                                      style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight:
                                              FontWeight.bold)),
                                  Text(
                                      '${pet['species'] ?? ''} • ${pet['breed'] ?? ''}',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey)),
                                  Text(
                                      'Age: ${pet['age'] ?? 'Unknown'}',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey)),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding:
                                        const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.green
                                          .withValues(alpha: 0.1),
                                      borderRadius:
                                          BorderRadius.circular(8),
                                    ),
                                    child: const Text('Available',
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.green,
                                            fontWeight:
                                                FontWeight.bold)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
///////////////////////////////////////////////////////////////
/// FAVORITES PAGE
///////////////////////////////////////////////////////////////
class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});
  @override
  Widget build(BuildContext context) {
    String uid = FirebaseAuth.instance.currentUser!.uid;
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B35),
        title: const Text('❤️ My Favorites',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('favorites')
            .where('userId', isEqualTo: uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('❤️', style: TextStyle(fontSize: 60)),
                  SizedBox(height: 16),
                  Text('No favorites yet!',
                      style:
                          TextStyle(fontSize: 18, color: Colors.grey)),
                  SizedBox(height: 8),
                  Text('Browse pets and tap ❤️ to save them here.',
                      style:
                          TextStyle(fontSize: 14, color: Colors.grey)),
                ],
              ),
            );
          }
          final favorites = snapshot.data!.docs;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: favorites.length,
            itemBuilder: (context, index) {
              final fav =
                  favorites[index].data() as Map<String, dynamic>;
              final favDocId = favorites[index].id;
              return Card(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                margin: const EdgeInsets.only(bottom: 16),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: petImage(fav['imageUrl']),
                  ),
                  title: Text(fav['petName'] ?? 'Unknown',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  subtitle: Text(
                      '${fav['species'] ?? ''} • ${fav['breed'] ?? ''}',
                      style: const TextStyle(color: Colors.grey)),
                  trailing: IconButton(
                    icon:
                        const Icon(Icons.favorite, color: Colors.red),
                    onPressed: () async {
                      await FirebaseFirestore.instance
                          .collection('favorites')
                          .doc(favDocId)
                          .delete();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Removed from favorites')),
                        );
                      }
                    },
                  ),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => AdoptionApplicationPage(
                              petName:
                                  fav['petName'] ?? 'Unknown'))),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
///////////////////////////////////////////////////////////////
/// MY APPLICATIONS PAGE
///////////////////////////////////////////////////////////////
class MyApplicationsPage extends StatelessWidget {
  const MyApplicationsPage({super.key});
  @override
  Widget build(BuildContext context) {
    String uid = FirebaseAuth.instance.currentUser!.uid;
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B35),
        title: const Text('📋 My Applications',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('applications')
            .where('applicantId', isEqualTo: uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('📋', style: TextStyle(fontSize: 60)),
                  SizedBox(height: 16),
                  Text('No applications yet!',
                      style:
                          TextStyle(fontSize: 18, color: Colors.grey)),
                ],
              ),
            );
          }
          final applications = snapshot.data!.docs;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: applications.length,
            itemBuilder: (context, index) {
              final app =
                  applications[index].data() as Map<String, dynamic>;
              final appId = applications[index].id;
              final isApproved = app['status'] == 'Approved';
              final isReviewed = app['reviewed'] == true;
              return Card(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: Color(0xFFFF6B35),
                            child: Icon(Icons.pets, color: Colors.white),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  app['petName'] ?? 'Unknown',
                                  style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15),
                                ),
                                Text(
                                  'Applied by: ${app["applicantName"] ?? ""}',
                                  style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: isApproved
                                  ? Colors.green
                                  : app['status'] == 'Rejected'
                                      ? Colors.red
                                      : Colors.orange,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              app['status'] ?? 'Pending',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      if (isApproved) ...[
                        const SizedBox(height: 12),
                        const Divider(),
                        const SizedBox(height: 4),
                        isReviewed
                            ? Row(
                                children: [
                                  const Icon(Icons.check_circle,
                                      color: Colors.green, size: 18),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Review submitted — thank you! 🐾',
                                      style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: Colors.green.shade700),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => LeaveReviewPage(
                                          applicationId: appId,
                                          petName: app['petName'] ?? '',
                                          petId: app['petId'] ?? '',
                                        ),
                                      ),
                                    ),
                                    child: Text('View',
                                        style: GoogleFonts.poppins(
                                            color: const Color(0xFFFF6B35))),
                                  ),
                                ],
                              )
                            : SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => LeaveReviewPage(
                                        applicationId: appId,
                                        petName: app['petName'] ?? '',
                                        petId: app['petId'] ?? '',
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(Icons.star,
                                      color: Colors.white, size: 18),
                                  label: Text(
                                    'Leave a Review & Feedback',
                                    style: GoogleFonts.poppins(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFFF6B35),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                  ),
                                ),
                              ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
class AdoptionApplicationPage extends StatefulWidget {
  final String petName;
  final String petBreed;
  final String petAge;
  final String petGender;
  final String postedBy;
  final String petId;
  const AdoptionApplicationPage({
    super.key,
    required this.petName,
    this.petBreed = '',
    this.petAge = '',
    this.petGender = '',
    this.postedBy = '',
    this.petId = '',
  });
  @override
  State<AdoptionApplicationPage> createState() =>
      _AdoptionApplicationPageState();
}
class _AdoptionApplicationPageState extends State<AdoptionApplicationPage> {
  int _currentStep = 0; // 0 = Application, 1 = Acknowledgement, 2 = Tracking
  // ── Step 1 controllers ──────────────────────────────────
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _ageController = TextEditingController();
  final _contactController = TextEditingController();
  final _addressController = TextEditingController();
  final _reasonController = TextEditingController();
  String _homeType = 'House';
  String _otherPets = 'None';
  // ── Step 2 state ────────────────────────────────────────
  bool _agreedToTerms = false;
  bool _agreedToAcknowledgement = false;
  final _signatureController = TextEditingController();
  final String _dateSigned =
      '${DateTime.now().month}/${DateTime.now().day}/${DateTime.now().year}';
  bool _isSubmitting = false;
  String? applicationId;
  DateTime? _submittedAt;
  static const Color _orange = Color(0xFFE8642A);
  static const Color _orangeLight = Color(0xFFFDF0E8);
  // ── Helpers ─────────────────────────────────────────────
  bool get _step1Valid =>
      _firstNameController.text.trim().isNotEmpty &&
      _lastNameController.text.trim().isNotEmpty &&
      _ageController.text.trim().isNotEmpty &&
      _contactController.text.trim().isNotEmpty &&
      _addressController.text.trim().isNotEmpty;
  bool get _step2Valid =>
      _agreedToTerms &&
      _agreedToAcknowledgement &&
      _signatureController.text.trim().isNotEmpty;
  String get _formattedDate {
    final now = _submittedAt ?? DateTime.now();
    final months = [
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    return '${months[now.month - 1]} ${now.day}, ${now.year}';
  }
  String get _formattedTime {
    final now = _submittedAt ?? DateTime.now();
    final h = now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
    final m = now.minute.toString().padLeft(2, '0');
    final ampm = now.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $ampm';
  }
  String get _timeAgo {
    if (_submittedAt == null) return 'just now';
    final diff = DateTime.now().difference(_submittedAt!);
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) {
      final m = diff.inMinutes;
      return '$m minute${m == 1 ? '' : 's'} ago';
    }
    if (diff.inHours < 24) {
      final h = diff.inHours;
      return '$h hour${h == 1 ? '' : 's'} ago';
    }
    if (diff.inDays < 7) {
      final d = diff.inDays;
      return '$d day${d == 1 ? '' : 's'} ago';
    }
    return _formattedDate;
  }
  // ── Submit ───────────────────────────────────────────────
  Future<void> _submitApplication() async {
    if (!_step2Valid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete all acknowledgement fields.'),
        ),
      );
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final now = DateTime.now();
      final docRef =
          await FirebaseFirestore.instance.collection('applications').add({
        'applicantId': uid,
        'applicantName':
            '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}',
        'firstName': _firstNameController.text.trim(),
        'lastName': _lastNameController.text.trim(),
        'age': _ageController.text.trim(),
        'phone': _contactController.text.trim(),
        'address': _addressController.text.trim(),
        'homeType': _homeType,
        'otherPets': _otherPets,
        'reason': _reasonController.text.trim(),
        'petName': widget.petName,
        'petBreed': widget.petBreed,
        'petAge': widget.petAge,
        'petGender': widget.petGender,
        'postedBy': widget.postedBy,
        'eSignature': _signatureController.text.trim(),
        'dateSigned': _dateSigned,
        'agreedToTerms': _agreedToTerms,
        'agreedToAcknowledgement': _agreedToAcknowledgement,
        'status': 'Pending',
        'submittedAt': Timestamp.fromDate(now),
      });
      setState(() {
        _isSubmitting = false;
        applicationId = docRef.id;
        _submittedAt = now;
        _currentStep = 2;
      });
    } catch (e) {
      setState(() => _isSubmitting = false);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }
  // ── UI ───────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0EA),
      body: Column(
        children: [
          _buildHeader(),
          _buildStepper(),
          _buildTabRow(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }
  // ── HEADER ───────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      color: _orange,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8,
        left: 16,
        right: 16,
        bottom: 16,
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Center(
                child: Text('←', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Adoption Request',
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
  // ── STEP INDICATOR ───────────────────────────────────────
  Widget _buildStepper() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          _stepCircle(1, _currentStep >= 0),
          _stepLine(_currentStep >= 1),
          _stepCircle(2, _currentStep >= 1),
          _stepLine(_currentStep >= 2),
          _stepCircle(3, _currentStep >= 2),
        ],
      ),
    );
  }
  Widget _stepCircle(int number, bool active) {
    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? _orange : Colors.white,
            border: Border.all(
              color: active ? _orange : Colors.grey.shade300,
              width: 2,
            ),
          ),
          child: Center(
            child: Text(
              '$number',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: active ? Colors.white : Colors.grey.shade400,
              ),
            ),
          ),
        ),
      ],
    );
  }
  Widget _stepLine(bool active) {
    return Expanded(
      child: Container(
        height: 2,
        color: active ? _orange : Colors.grey.shade200,
      ),
    );
  }
  // ── TAB ROW ──────────────────────────────────────────────
  Widget _buildTabRow() {
    final tabs = ['Application', 'Acknowledgement', 'Tracking'];
    return Container(
      color: Colors.white,
      child: Row(
        children: List.generate(tabs.length, (i) {
          final isActive = _currentStep == i;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                // Only allow going back to previous steps
                if (i < _currentStep) setState(() => _currentStep = i);
              },
              child: Container(
                padding: const EdgeInsets.only(bottom: 10, top: 4),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isActive ? _orange : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Text(
                  tabs[i],
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight:
                        isActive ? FontWeight.w700 : FontWeight.w400,
                    color: isActive ? _orange : Colors.grey.shade400,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
  // ── BODY ROUTER ──────────────────────────────────────────
  Widget _buildBody() {
    switch (_currentStep) {
      case 0:
        return _buildApplicationStep();
      case 1:
        return _buildAcknowledgementStep();
      case 2:
        return _buildTrackingStep();
      default:
        return _buildApplicationStep();
    }
  }
  // ── STEP 1: APPLICATION ──────────────────────────────────
  Widget _buildApplicationStep() {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Pet card
                _petCard(),
                const SizedBox(height: 12),
                // Adopter info
                _sectionCard(
                  title: 'Adopter information',
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _field(
                                'First name', _firstNameController,
                                hint: 'Name'),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _field(
                                'Last name', _lastNameController,
                                hint: 'Last Name'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _field('Age', _ageController,
                          hint: 'Age',
                          keyboardType: TextInputType.number),
                      const SizedBox(height: 12),
                      _field('Contact number', _contactController,
                          hint: '09XX XXX XXXX',
                          keyboardType: TextInputType.phone),
                      const SizedBox(height: 12),
                      _field('Complete address', _addressController,
                          hint: 'City, Province'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Living situation
                _sectionCard(
                  title: 'Living situation',
                  child: Column(
                    children: [
                      _dropdown(
                        label: 'Type of home',
                        // ignore: deprecated_member_use
                        value: _homeType,
                        items: [
                          'House',
                          'Apartment',
                          'Condo',
                          'Farm',
                          'Others',
                        ],
                        onChanged: (v) =>
                            setState(() => _homeType = v!),
                      ),
                      const SizedBox(height: 12),
                      _dropdown(
                        label: 'Other pets at home?',
                        // ignore: deprecated_member_use
                        value: _otherPets,
                        items: [
                          'None',
                          'Dogs',
                          'Cats',
                          'Both dogs and cats',
                          'Other pets',
                        ],
                        onChanged: (v) =>
                            setState(() => _otherPets = v!),
                      ),
                      const SizedBox(height: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Reason for adopting',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _reasonController,
                            maxLines: 4,
                            decoration: InputDecoration(
                              hintText:
                                  'Tell us why you want to adopt this pet...',
                              hintStyle: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: Colors.grey.shade400),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                    color: Colors.grey.shade200),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                    color: Colors.grey.shade200),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    const BorderSide(color: _orange),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
        _bottomButton(
          label: 'Next',
          onPressed: _step1Valid
              ? () => setState(() => _currentStep = 1)
              : null,
        ),
      ],
    );
  }
  // ── STEP 2: ACKNOWLEDGEMENT ──────────────────────────────
  Widget _buildAcknowledgementStep() {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Terms & conditions
                _sectionCard(
                  title: 'Adoption terms & conditions',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 110,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: Colors.grey.shade200),
                        ),
                        child: SingleChildScrollView(
                          child: Text(
                            'By submitting this adoption request, I understand and agree that: '
                            '(1) The pet will be adopted for the purpose of providing a loving and permanent home. '
                            '(2) I will not sell, trade, or transfer ownership of the adopted pet without prior written consent. '
                            '(3) I consent to a home visit or follow-up check by shelter staff within 30 days of adoption. '
                            '(4) The shelter reserves the right to reclaim the pet if evidence of neglect or abuse is found. '
                            '(5) I will provide proper veterinary care, nutrition, and a safe environment for the pet.',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: Colors.grey.shade700,
                              height: 1.6,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Checkbox(
                            // ignore: deprecated_member_use
                            value: _agreedToTerms,
                            activeColor: _orange,
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(4)),
                            onChanged: (v) => setState(
                                () => _agreedToTerms = v!),
                          ),
                          Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.only(top: 12),
                              child: Text(
                                'I have read and agree to the adoption terms and conditions.',
                                style: GoogleFonts.poppins(
                                    fontSize: 13),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Acknowledgement form
                _sectionCard(
                  title: 'Acknowledgement form',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Responsible ownership pledge
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE1F5EE),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Responsible ownership pledge',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: const Color(0xFF0F6E56),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'I, the undersigned, acknowledge full responsibility for the welfare of the pet I am adopting. I commit to ensuring the pet\'s physical and emotional well-being for the duration of its life.',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: const Color(0xFF085041),
                                height: 1.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      // No abandonment clause
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDF0E8),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              'No abandonment clause',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: const Color(0xFF8B4513),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'I understand that abandoning the adopted pet is a violation of animal welfare laws in the Philippines (RA 8485 & RA 9482) and I agree not to abandon the pet under any circumstances.',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: const Color(0xFF7A4020),
                                height: 1.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Checkbox(
                            // ignore: deprecated_member_use
                            value: _agreedToAcknowledgement,
                            activeColor: _orange,
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(4)),
                            onChanged: (v) => setState(
                                () => _agreedToAcknowledgement = v!),
                          ),
                          Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.only(top: 12),
                              child: Text(
                                'I acknowledge and accept full responsibility as stated above.',
                                style: GoogleFonts.poppins(
                                    fontSize: 13),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Signature
                _field(
                  'Full name (e-signature)',
                  _signatureController,
                  hint:
                      '${_firstNameController.text} ${_lastNameController.text}',
                ),
                const SizedBox(height: 12),
                // Date signed (read-only)
                TextField(
                  readOnly: true,
                  controller: TextEditingController(
                      text: _dateSigned),
                  decoration: InputDecoration(
                    labelText: 'Date signed',
                    labelStyle: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey.shade600),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          BorderSide(color: Colors.grey.shade200),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          BorderSide(color: Colors.grey.shade200),
                    ),
                  ),
                  style: GoogleFonts.poppins(fontSize: 14),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
        // Two buttons
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: (_step2Valid && !_isSubmitting)
                      ? _submitApplication
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    disabledBackgroundColor:
                        Colors.grey.shade300,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isSubmitting
                      ? const CircularProgressIndicator(
                          color: Colors.white)
                      : Text(
                          'Submit adoption request',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: () =>
                      setState(() => _currentStep = 0),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                        color: Colors.grey.shade300),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    'Back to application',
                    style: GoogleFonts.poppins(
                      color: Colors.grey.shade700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
  // ── STEP 3: TRACKING ─────────────────────────────────────
  Widget _buildTrackingStep() {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Pet submitted card
                Container(
                  decoration: BoxDecoration(
                    color: _orangeLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: _orange,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: Text('🐾', style: TextStyle(fontSize: 24)),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.petName,
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                              color: const Color(0xFF222222),
                            ),
                          ),
                          Text(
                            'Request submitted · $_timeAgo',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Request status timeline
                _sectionCard(
                  title: 'Request status',
                  child: Column(
                    children: [
                      _statusItem(
                        number: null,
                        isActive: true,
                        label: 'Application submitted',
                        sub:
                            '$_formattedDate · $_formattedTime',
                        showLine: true,
                        lineActive: true,
                      ),
                      _statusItem(
                        number: null,
                        isActive: true,
                        label: 'Under review',
                        sub:
                            'Shelter staff is reviewing your request',
                        showLine: true,
                        lineActive: false,
                      ),
                      _statusItem(
                        number: 3,
                        isActive: false,
                        label: 'Approved / Rejected',
                        sub: 'Awaiting decision',
                        showLine: true,
                        lineActive: false,
                      ),
                      _statusItem(
                        number: 4,
                        isActive: false,
                        label: 'Completed',
                        sub: 'Adoption finalized',
                        showLine: false,
                        lineActive: false,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // What happens next
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: Colors.grey.shade200),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'What happens next?',
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: _orange,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'The owner or shelter staff will review your application and acknowledgement form. You will receive a notification once your request is approved or rejected. If approved, they will coordinate with you for the pet handover.',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: Colors.grey.shade700,
                          height: 1.65,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
        _bottomButton(
          label: 'Back',
          onPressed: () => Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
                builder: (_) => const UserDashboard()),
            (route) => false,
          ),
          outlined: true,
        ),
      ],
    );
  }
  // ── STATUS TIMELINE ITEM ─────────────────────────────────
  Widget _statusItem({
    required int? number,
    required bool isActive,
    required String label,
    required String sub,
    required bool showLine,
    required bool lineActive,
  }) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive ? _orange : Colors.white,
                border: Border.all(
                  color: isActive
                      ? _orange
                      : Colors.grey.shade300,
                  width: 2,
                ),
              ),
              child: Center(
                child: number != null
                    ? Text(
                        '$number',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isActive
                              ? Colors.white
                              : Colors.grey.shade400,
                        ),
                      )
                    : Icon(
                        Icons.check,
                        size: 16,
                        color: isActive
                            ? Colors.white
                            : Colors.grey.shade300,
                      ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: isActive
                          ? Colors.black87
                          : Colors.grey.shade400,
                    ),
                  ),
                  Text(
                    sub,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: isActive
                          ? Colors.grey.shade600
                          : Colors.grey.shade400,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (showLine)
          Row(
            children: [
              const SizedBox(width: 14),
              Container(
                width: 2,
                height: 32,
                color: lineActive
                    ? _orange
                    : Colors.grey.shade200,
              ),
            ],
          ),
      ],
    );
  }
  // ── SHARED WIDGETS ───────────────────────────────────────
  Widget _petCard() {
    return Container(
      decoration: BoxDecoration(
        color: _orangeLight,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: _orange,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: Text('🐾', style: TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.petName,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: const Color(0xFF222222),
                  ),
                ),
                Text(
                  [
                    if (widget.petBreed.isNotEmpty) widget.petBreed,
                    if (widget.petAge.isNotEmpty) widget.petAge,
                    if (widget.petGender.isNotEmpty) widget.petGender,
                    if (widget.postedBy.isNotEmpty)
                      'Posted by ${widget.postedBy}',
                  ].join(' · '),
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  Widget _sectionCard(
      {required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: _orange,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
  Widget _field(
    String label,
    TextEditingController controller, {
    String hint = '',
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.poppins(
                fontSize: 13, color: Colors.grey.shade400),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:
                  BorderSide(color: Colors.grey.shade200),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:
                  BorderSide(color: Colors.grey.shade200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _orange),
            ),
          ),
          style: GoogleFonts.poppins(fontSize: 14),
        ),
      ],
    );
  }
  Widget _dropdown({
    required String label,
    required String value,
    required List<String> items,
    required void Function(String?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:
                  BorderSide(color: Colors.grey.shade200),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:
                  BorderSide(color: Colors.grey.shade200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _orange),
            ),
          ),
          style: GoogleFonts.poppins(
              fontSize: 14, color: Colors.black87),
          items: items
              .map((e) =>
                  DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
  Widget _bottomButton({
    required String label,
    required VoidCallback? onPressed,
    bool outlined = false,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: outlined
            ? OutlinedButton(
                onPressed: onPressed,
                style: OutlinedButton.styleFrom(
                  side:
                      BorderSide(color: Colors.grey.shade300),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  label,
                  style: GoogleFonts.poppins(
                    color: Colors.grey.shade700,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            : ElevatedButton(
                onPressed: onPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE8642A),
                  disabledBackgroundColor:
                      Colors.grey.shade300,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  label,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
      ),
    );
  }
}
///////////////////////////////////////////////////////////////
/// LEAVE REVIEW PAGE
///////////////////////////////////////////////////////////////
class LeaveReviewPage extends StatefulWidget {
  final String applicationId;
  final String petName;
  final String petId;
  const LeaveReviewPage({
    super.key,
    required this.applicationId,
    required this.petName,
    required this.petId,
  });
  @override
  State<LeaveReviewPage> createState() => _LeaveReviewPageState();
}
class _LeaveReviewPageState extends State<LeaveReviewPage> {
  int _rating = 0;
  final _feedbackController = TextEditingController();
  bool _isSubmitting = false;
  bool _alreadyReviewed = false;
  @override
  void initState() {
    super.initState();
    _checkIfReviewed();
  }
  Future<void> _checkIfReviewed() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final existing = await FirebaseFirestore.instance
        .collection('reviews')
        .where('applicationId', isEqualTo: widget.applicationId)
        .where('adopterId', isEqualTo: uid)
        .get();
    if (existing.docs.isNotEmpty && mounted) {
      final data = existing.docs.first.data();
      setState(() {
        _alreadyReviewed = true;
        _rating = data['rating'] ?? 0;
        _feedbackController.text = data['feedback'] ?? '';
      });
    }
  }
  Future<void> _submitReview() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a star rating.')),
      );
      return;
    }
    if (_feedbackController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please write your feedback.')),
      );
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      final userName = userDoc.data()?['name'] ?? 'Anonymous';
      await FirebaseFirestore.instance.collection('reviews').add({
        'applicationId': widget.applicationId,
        'petId': widget.petId,
        'petName': widget.petName,
        'adopterId': uid,
        'adopterName': userName,
        'rating': _rating,
        'feedback': _feedbackController.text.trim(),
        'createdAt': Timestamp.now(),
      });
      // Mark application as reviewed
      await FirebaseFirestore.instance
          .collection('applications')
          .doc(widget.applicationId)
          .update({'reviewed': true});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Thank you for your feedback! 🐾'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error submitting review: \$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
  Widget _buildStar(int index) {
    return GestureDetector(
      onTap: _alreadyReviewed ? null : () => setState(() => _rating = index),
      child: Icon(
        index <= _rating ? Icons.star : Icons.star_border,
        color: const Color(0xFFFF6B35),
        size: 40,
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B35),
        title: Text(
          _alreadyReviewed ? '⭐ Your Review' : '⭐ Leave a Review',
          style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Pet card header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEDE5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Icon(Icons.pets, size: 48, color: Color(0xFFFF6B35)),
                  const SizedBox(height: 8),
                  Text(
                    widget.petName,
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFFF6B35),
                    ),
                  ),
                  Text(
                    _alreadyReviewed
                        ? 'You already submitted a review'
                        : 'Share your adoption experience!',
                    style: GoogleFonts.poppins(
                        fontSize: 13, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Star rating
            Text(
              'Overall Experience',
              style: GoogleFonts.poppins(
                  fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (i) => _buildStar(i + 1)),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                _rating == 0
                    ? 'Tap to rate'
                    : _rating == 1
                        ? '😞 Poor'
                        : _rating == 2
                            ? '😐 Fair'
                            : _rating == 3
                                ? '🙂 Good'
                                : _rating == 4
                                    ? '😊 Great'
                                    : '🤩 Excellent!',
                style: GoogleFonts.poppins(
                    color: Colors.grey.shade600, fontSize: 14),
              ),
            ),
            const SizedBox(height: 24),
            // Written feedback
            Text(
              'Your Feedback',
              style: GoogleFonts.poppins(
                  fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _feedbackController,
              readOnly: _alreadyReviewed,
              maxLines: 5,
              maxLength: 500,
              decoration: InputDecoration(
                hintText:
                    'Tell us about your adoption experience, how the process went, and how your new pet is doing...',
                hintStyle: GoogleFonts.poppins(
                    fontSize: 13, color: Colors.grey.shade400),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15)),
                filled: true,
                fillColor: _alreadyReviewed
                    ? Colors.grey.shade100
                    : Colors.white,
              ),
            ),
            const SizedBox(height: 20),
            if (!_alreadyReviewed)
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _submitReview,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.send, color: Colors.white),
                  label: Text(
                    _isSubmitting ? 'Submitting...' : 'Submit Review',
                    style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF6B35),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15)),
                  ),
                ),
              ),
            if (_alreadyReviewed)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.shade300),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.green),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Review submitted. Thank you for your feedback!',
                        style: GoogleFonts.poppins(
                            color: Colors.green.shade700, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
///////////////////////////////////////////////////////////////
/// MANAGE PETS PAGE (Shelter Staff)
///////////////////////////////////////////////////////////////
class ManagePetsPage extends StatelessWidget {
  const ManagePetsPage({super.key});
  Future<void> _deletePet(
      BuildContext context, String petId, String petName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('🗑️ Delete Pet?'),
        content: Text('Are you sure you want to remove $petName?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await FirebaseFirestore.instance
          .collection('pets')
          .doc(petId)
          .delete();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('$petName removed.'),
              backgroundColor: Colors.red),
        );
      }
    }
  }
  Color _statusColor(String? status) {
    switch (status) {
      case 'Adopted':
        return Colors.blue;
      case 'Pending':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B35),
        title: Text('🐾 Manage Pets',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('pets')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text('No pets added yet.',
                  style:
                      TextStyle(fontSize: 18, color: Colors.grey)),
            );
          }
          final pets = snapshot.data!.docs;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: pets.length,
            itemBuilder: (context, index) {
              final pet =
                  pets[index].data() as Map<String, dynamic>;
              final petId = pets[index].id;
              final status = pet['status'] ?? 'Available';
              return Card(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: petImage(pet['imageUrl']),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(pet['name'] ?? 'Unknown',
                                style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16)),
                            Text(
                                '${pet['species'] ?? ''} • ${pet['breed'] ?? ''}',
                                style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey)),
                            Text('Age: ${pet['age'] ?? 'Unknown'}',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey)),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: _statusColor(status)
                                    .withValues(alpha: 0.12),
                                borderRadius:
                                    BorderRadius.circular(20),
                              ),
                              child: Text(status,
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: _statusColor(status))),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit,
                                color: Color(0xFFFF6B35)),
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => EditPetPage(
                                    petId: petId, petData: pet),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete,
                                color: Colors.red),
                            onPressed: () => _deletePet(context,
                                petId, pet['name'] ?? 'this pet'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFFFF6B35),
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const AddPetPage())),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
///////////////////////////////////////////////////////////////
/// ADD PET PAGE (Fixed - with real photo upload)
///////////////////////////////////////////////////////////////
class AddPetPage extends StatefulWidget {
  const AddPetPage({super.key});
  @override
  State<AddPetPage> createState() => _AddPetPageState();
}
class _AddPetPageState extends State<AddPetPage> {
  // Text controllers
  final nameController = TextEditingController();
  final breedController = TextEditingController();
  final ageController = TextEditingController();
  final descriptionController = TextEditingController();
  final contactController = TextEditingController();
  final latController = TextEditingController();
  final lngController = TextEditingController();
  // Dropdowns
  String selectedSpecies = 'Dogs';
  String selectedGender = 'Male';
  String selectedHealth = 'Healthy';
  // Photo
  File? _imageFile;
  Uint8List? _imageBytes; // for web
  bool isLoading = false;
  @override
  void initState() {
    super.initState();
    // Pre-fill contact with current user email
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      contactController.text = user.email ?? '';
    }
  }
  // ── Pick photo ───────────────────────────────────────────
  Future<void> _pickPhoto() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (picked == null) return;
      if (kIsWeb) {
        final bytes = await picked.readAsBytes();
        setState(() => _imageBytes = bytes);
      } else {
        setState(() => _imageFile = File(picked.path));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick image: $e')),
        );
      }
    }
  }
  void _removePhoto() {
    setState(() {
      _imageFile = null;
      _imageBytes = null;
    });
  }
  bool get _hasPhoto =>
      _imageFile != null || _imageBytes != null;
  // ── Encode photo as base64 (no Storage needed) ───────────
  Future<String?> _uploadPhoto() async {
    if (!_hasPhoto) return null;
    try {
      Uint8List? bytes;
      if (kIsWeb && _imageBytes != null) {
        bytes = _imageBytes!;
      } else if (_imageFile != null) {
        bytes = await _imageFile!.readAsBytes();
      }
      if (bytes == null) return null;
      final base64Str = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      return base64Str;
    } catch (e) {
      debugPrint('Photo encode error: $e');
      return null;
    }
  }
  // ── Submit ───────────────────────────────────────────────
  Future<void> addPet() async {
    // Validation
    if (nameController.text.trim().isEmpty ||
        breedController.text.trim().isEmpty ||
        ageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in Pet Name, Breed, and Age.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    setState(() => isLoading = true);
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      // Try uploading photo — if it fails, continue without it
      String? imageUrl;
      if (_hasPhoto) {
        imageUrl = await _uploadPhoto();
        if (imageUrl == null && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Photo upload failed — posting without photo.'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
      // Save to Firestore
      await FirebaseFirestore.instance.collection('pets').add({
        'name': nameController.text.trim(),
        'breed': breedController.text.trim(),
        'age': ageController.text.trim(),
        'species': selectedSpecies,
        'gender': selectedGender,
        'healthStatus': selectedHealth,
        'description': descriptionController.text.trim(),
        'contact': contactController.text.trim(),
        'imageUrl': imageUrl ?? '',
        'status': 'Available',
        'postedBy': uid,
        'postedByName': (await FirebaseFirestore.instance.collection('users').doc(uid).get()).data()?['name'] ?? '',
        'latitude': double.tryParse(latController.text.trim()),
        'longitude': double.tryParse(lngController.text.trim()),
        'addedAt': Timestamp.now(),
      });
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pet posted successfully! 🐾'),
            backgroundColor: Color(0xFFFF6B35),
          ),
        );
      }
    } catch (e) {
      // Show the ACTUAL error so you can debug
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 6),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }
  // ── UI ───────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B35),
        title: Text(
          'Post a Pet for Adoption',
          style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Basic Info ──
            _buildTextField(nameController, 'Pet Name *', Icons.pets),
            const SizedBox(height: 15),
            _buildDropdown(
              label: 'Species *',
              // ignore: deprecated_member_use
              value: selectedSpecies,
              items: ['Dogs', 'Cats', 'Birds', 'Rabbits', 'Others'],
              onChanged: (v) => setState(() => selectedSpecies = v!),
            ),
            const SizedBox(height: 15),
            _buildTextField(breedController, 'Breed *', Icons.info),
            const SizedBox(height: 15),
            _buildTextField(
                ageController, 'Age (e.g. 2 years) *', Icons.cake),
            const SizedBox(height: 15),
            _buildDropdown(
              label: 'Gender',
              // ignore: deprecated_member_use
              value: selectedGender,
              items: ['Male', 'Female'],
              onChanged: (v) => setState(() => selectedGender = v!),
            ),
            const SizedBox(height: 15),
            _buildDropdown(
              label: 'Health Status',
              // ignore: deprecated_member_use
              value: selectedHealth,
              items: [
                'Healthy',
                'Vaccinated',
                'Needs Follow-up',
                'Under Treatment'
              ],
              onChanged: (v) => setState(() => selectedHealth = v!),
            ),
            const SizedBox(height: 15),
            // ── Location (optional) ──
            Text('Location (optional)',
                style: GoogleFonts.poppins(
                    fontSize: 13, color: Colors.grey.shade600)),
            const SizedBox(height: 4),
            Text('Enter latitude and longitude manually',
                style: GoogleFonts.poppins(
                    fontSize: 11, color: Colors.grey.shade400)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: latController,
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Latitude',
                      prefixIcon: const Icon(Icons.my_location),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: lngController,
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Longitude',
                      prefixIcon: const Icon(Icons.my_location),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            // ── Contact ──
            _buildTextField(
                contactController, 'Contact (phone/email) *', Icons.contact_page),
            const SizedBox(height: 20),
            // ── Pet Photo ──
            Text('Pet Photo',
                style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: _hasPhoto ? null : _pickPhoto,
              child: Container(
                width: double.infinity,
                height: _hasPhoto ? 200 : 150,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: _hasPhoto
                        ? const Color(0xFFFF6B35)
                        : Colors.grey.shade300,
                    width: 2,
                  ),
                ),
                child: _hasPhoto
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: kIsWeb && _imageBytes != null
                            ? Image.memory(_imageBytes!,
                                fit: BoxFit.cover)
                            : Image.file(_imageFile!,
                                fit: BoxFit.cover),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.add_a_photo,
                              size: 40, color: Color(0xFFFF6B35)),
                          const SizedBox(height: 8),
                          Text('Tap to add pet photo',
                              style: GoogleFonts.poppins(
                                  color: Colors.grey.shade600)),
                        ],
                      ),
              ),
            ),
            if (_hasPhoto) ...[
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _removePhoto,
                child: Row(
                  children: [
                    const Icon(Icons.close,
                        color: Colors.red, size: 16),
                    const SizedBox(width: 4),
                    Text('Remove photo',
                        style: GoogleFonts.poppins(
                            color: Colors.red, fontSize: 13)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 15),
            // ── Description ──
            TextField(
              controller: descriptionController,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: 'Description',
                prefixIcon: const Icon(Icons.notes),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15)),
              ),
            ),
            const SizedBox(height: 30),
            // ── Submit Button ──
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: isLoading ? null : addPet,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF6B35),
                  disabledBackgroundColor: Colors.grey.shade300,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                ),
                child: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text('Post Pet for Adoption',
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
///////////////////////////////////////////////////////////////
/// EDIT PET PAGE
///////////////////////////////////////////////////////////////
class EditPetPage extends StatefulWidget {
  final String petId;
  final Map<String, dynamic> petData;
  const EditPetPage({super.key, required this.petId, required this.petData});
  @override
  State<EditPetPage> createState() => _EditPetPageState();
}
class _EditPetPageState extends State<EditPetPage> {
  late TextEditingController nameController;
  late TextEditingController breedController;
  late TextEditingController ageController;
  late TextEditingController descriptionController;
  late TextEditingController contactController;
  late TextEditingController imageController;
  late String selectedSpecies;
  late String selectedGender;
  late String selectedHealth;
  late String selectedStatus;
  bool isLoading = false;
  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.petData['name'] ?? '');
    breedController = TextEditingController(text: widget.petData['breed'] ?? '');
    ageController = TextEditingController(text: widget.petData['age'] ?? '');
    descriptionController = TextEditingController(text: widget.petData['description'] ?? '');
    contactController = TextEditingController(text: widget.petData['contact'] ?? '');
    imageController = TextEditingController(text: widget.petData['imageUrl'] ?? '');
    selectedSpecies = widget.petData['species'] ?? 'Dogs';
    selectedGender = widget.petData['gender'] ?? 'Male';
    selectedHealth = widget.petData['healthStatus'] ?? 'Healthy';
    selectedStatus = widget.petData['status'] ?? 'Available';
  }
  Future<void> updatePet() async {
    if (nameController.text.trim().isEmpty || breedController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all required fields!'),
            backgroundColor: Colors.red),
      );
      return;
    }
    setState(() => isLoading = true);
    try {
      await FirebaseFirestore.instance
          .collection('pets')
          .doc(widget.petId)
          .update({
        'name': nameController.text.trim(),
        'breed': breedController.text.trim(),
        'age': ageController.text.trim(),
        'species': selectedSpecies,
        'gender': selectedGender,
        'healthStatus': selectedHealth,
        'description': descriptionController.text.trim(),
        'contact': contactController.text.trim(),
        'imageUrl': imageController.text.trim(),
        'status': selectedStatus,
      });
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pet updated successfully! 🐾'),
            backgroundColor: Color(0xFFFF6B35),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B35),
        title: Text('Edit Pet',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTextField(nameController, 'Pet Name *', Icons.pets),
            const SizedBox(height: 15),
            _buildDropdown(
              label: 'Species *',
              // ignore: deprecated_member_use
              value: selectedSpecies,
              items: ['Dogs', 'Cats', 'Birds', 'Rabbits', 'Others'],
              onChanged: (v) => setState(() => selectedSpecies = v!),
            ),
            const SizedBox(height: 15),
            _buildTextField(breedController, 'Breed *', Icons.info),
            const SizedBox(height: 15),
            _buildTextField(ageController, 'Age (e.g. 2 years)', Icons.cake),
            const SizedBox(height: 15),
            _buildDropdown(
              label: 'Gender',
              // ignore: deprecated_member_use
              value: selectedGender,
              items: ['Male', 'Female'],
              onChanged: (v) => setState(() => selectedGender = v!),
            ),
            const SizedBox(height: 15),
            _buildDropdown(
              label: 'Health Status',
              // ignore: deprecated_member_use
              value: selectedHealth,
              items: ['Healthy', 'Vaccinated', 'Needs Follow-up', 'Under Treatment'],
              onChanged: (v) => setState(() => selectedHealth = v!),
            ),
            const SizedBox(height: 15),
            _buildDropdown(
              label: 'Adoption Status',
              // ignore: deprecated_member_use
              value: selectedStatus,
              items: ['Available', 'Pending', 'Adopted'],
              onChanged: (v) => setState(() => selectedStatus = v!),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: descriptionController,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: 'Description',
                prefixIcon: const Icon(Icons.notes),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15)),
              ),
            ),
            const SizedBox(height: 15),
            _buildTextField(contactController, 'Contact (phone/email)', Icons.contact_page),
            const SizedBox(height: 15),
            _buildTextField(imageController, 'Image URL (optional)', Icons.image),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: isLoading ? null : updatePet,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF6B35),
                  disabledBackgroundColor: Colors.grey.shade300,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                ),
                child: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text('Save Changes',
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
///////////////////////////////////////////////////////////////
/// MANAGE APPLICATIONS PAGE
///////////////////////////////////////////////////////////////
class ManageApplicationsPage extends StatefulWidget {
  const ManageApplicationsPage({super.key});
  @override
  State<ManageApplicationsPage> createState() =>
      _ManageApplicationsPageState();
}
class _ManageApplicationsPageState extends State<ManageApplicationsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
  Future<void> _updateStatus(
      BuildContext context, String appId, String status) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm Action'),
        content: Text('Are you sure you want to $status this application?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF6B35)),
            onPressed: () => Navigator.pop(context, true),
            child: Text(status,
                style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await FirebaseFirestore.instance
          .collection('applications')
          .doc(appId)
          .update({'status': status});
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Application $status successfully!'),
            backgroundColor: status == 'Approved' ? Colors.green : Colors.red,
          ),
        );
      }
      if (status == 'Approved') {
        final app = await FirebaseFirestore.instance
            .collection('applications')
            .doc(appId)
            .get();
        final petName = app['petName'];
        final petQuery = await FirebaseFirestore.instance
            .collection('pets')
            .where('name', isEqualTo: petName)
            .limit(1)
            .get();
        if (petQuery.docs.isNotEmpty) {
          await petQuery.docs.first.reference.update({'status': 'Adopted'});
        }
      }
    }
  }
  Future<void> _restoreApplication(
      BuildContext context, String appId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Restore Application'),
        content: const Text(
            'This will move the application back to Pending status. Continue?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: Colors.blue),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Restore',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await FirebaseFirestore.instance
          .collection('applications')
          .doc(appId)
          .update({'status': 'Pending'});
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Application restored to Pending.'),
            backgroundColor: Colors.blue,
          ),
        );
      }
    }
  }
  Future<void> _deleteApplication(
      BuildContext context, String appId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Application'),
        content: const Text(
            'This will permanently delete this application. This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await FirebaseFirestore.instance
          .collection('applications')
          .doc(appId)
          .delete();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Application deleted.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  Widget _buildAppCard(
      BuildContext context, Map<String, dynamic> app, String appId) {
    final status = app['status'] ?? 'Pending';
    final isPending = status == 'Pending';
    final isApproved = status == 'Approved';
    // Determine age label
    Timestamp? createdAt = app['createdAt'];
    String timeLabel = '';
    bool isNew = false;
    if (createdAt != null) {
      final diff =
          DateTime.now().difference(createdAt.toDate());
      if (diff.inHours < 24) {
        isNew = true;
        timeLabel = diff.inMinutes < 60
            ? '${diff.inMinutes}m ago'
            : '${diff.inHours}h ago';
      } else if (diff.inDays == 1) {
        timeLabel = 'Yesterday';
      } else {
        timeLabel = '${diff.inDays} days ago';
      }
    }
    return Card(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20)),
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Text(
                        app['applicantName'] ?? 'Unknown',
                        style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold,
                            fontSize: 16),
                      ),
                      const SizedBox(width: 8),
                      if (isNew)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF6B35),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text('NEW',
                              style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: isApproved
                        ? Colors.green
                        : status == 'Rejected'
                            ? Colors.red
                            : Colors.orange,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(status,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 12)),
                ),
              ],
            ),
            if (timeLabel.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(timeLabel,
                  style: GoogleFonts.poppins(
                      fontSize: 11, color: Colors.grey.shade500)),
            ],
            const SizedBox(height: 10),
            Text('🐾 Pet: ${app['petName'] ?? ''}',
                style: GoogleFonts.poppins(fontSize: 13)),
            Text('📞 Phone: ${app['phone'] ?? ''}',
                style: GoogleFonts.poppins(fontSize: 13)),
            Text('🏠 Address: ${app['address'] ?? ''}',
                style: GoogleFonts.poppins(fontSize: 13)),
            Text('💬 Reason: ${app['reason'] ?? ''}',
                style: GoogleFonts.poppins(fontSize: 13)),
            const SizedBox(height: 14),
            // Action buttons
            if (isPending) ...[
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12))),
                      onPressed: () =>
                          _updateStatus(context, appId, 'Approved'),
                      icon: const Icon(Icons.check,
                          color: Colors.white, size: 18),
                      label: Text('Approve',
                          style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12))),
                      onPressed: () =>
                          _updateStatus(context, appId, 'Rejected'),
                      icon: const Icon(Icons.close,
                          color: Colors.white, size: 18),
                      label: Text('Reject',
                          style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12))),
                  onPressed: () =>
                      _deleteApplication(context, appId),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: Text('Delete',
                      style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ],
            if (!isPending) ...[
              Text(
                isApproved
                    ? '✅ This application has been approved.'
                    : '❌ This application has been rejected.',
                style: TextStyle(
                  color: isApproved ? Colors.green : Colors.red,
                  fontStyle: FontStyle.italic,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.blue,
                          side: const BorderSide(color: Colors.blue),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12))),
                      onPressed: () =>
                          _restoreApplication(context, appId),
                      icon: const Icon(Icons.restore, size: 18),
                      label: Text('Restore',
                          style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12))),
                      onPressed: () =>
                          _deleteApplication(context, appId),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: Text('Delete',
                          style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
  Widget _buildList(List<QueryDocumentSnapshot> apps) {
    if (apps.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('📋', style: TextStyle(fontSize: 60)),
            SizedBox(height: 12),
            Text('No applications here.',
                style: TextStyle(fontSize: 16, color: Colors.grey)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: apps.length,
      itemBuilder: (context, index) {
        final app = apps[index].data() as Map<String, dynamic>;
        return _buildAppCard(context, app, apps[index].id);
      },
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B35),
        title: Text('📋 Applications',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.bold)),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: '🆕 New'),
            Tab(text: '🗂️ Old'),
          ],
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('applications')
            .snapshots(), // orderBy removed - sorted in-memory to avoid index error
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('📋', style: TextStyle(fontSize: 60)),
                  SizedBox(height: 12),
                  Text('No applications yet.',
                      style:
                          TextStyle(fontSize: 18, color: Colors.grey)),
                ],
              ),
            );
          }
          // Sort in-memory by createdAt descending (avoids Firestore composite index)
          final all = List<QueryDocumentSnapshot>.from(snapshot.data!.docs);
          all.sort((a, b) {
            final aData = a.data() as Map<String, dynamic>;
            final bData = b.data() as Map<String, dynamic>;
            final aTs = aData['createdAt'] as Timestamp?;
            final bTs = bData['createdAt'] as Timestamp?;
            if (aTs == null && bTs == null) return 0;
            if (aTs == null) return 1;
            if (bTs == null) return -1;
            return bTs.compareTo(aTs); // newest first
          });
          final now = DateTime.now();
          // NEW = submitted within last 24 hours
          final newApps = all.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final ts = data['createdAt'] as Timestamp?;
            if (ts == null) return false;
            return now.difference(ts.toDate()).inHours < 24;
          }).toList();
          // OLD = older than 24 hours
          final oldApps = all.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final ts = data['createdAt'] as Timestamp?;
            if (ts == null) return true;
            return now.difference(ts.toDate()).inHours >= 24;
          }).toList();
          return TabBarView(
            controller: _tabController,
            children: [
              _buildList(newApps),
              _buildList(oldApps),
            ],
          );
        },
      ),
    );
  }
}
///////////////////////////////////////////////////////////////
/// SHARED HELPER WIDGETS
///////////////////////////////////////////////////////////////
Widget _buildTextField(
    TextEditingController controller, String label, IconData icon) {
  return TextField(
    controller: controller,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15)),
    ),
  );
}
Widget _buildDropdown({
  required String label,
  required String value,
  required List<String> items,
  required void Function(String?) onChanged,
}) {
  return DropdownButtonFormField<String>(
    value: value,
    decoration: InputDecoration(
      labelText: label,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15)),
    ),
    items: items
        .map((item) =>
            DropdownMenuItem(value: item, child: Text(item)))
        .toList(),
    onChanged: onChanged,
  );
}
// _buildSubmitButton removed (unused)