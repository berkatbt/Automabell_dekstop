// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import '../providers/auth_provider.dart';
// import 'dashboard_screen.dart';  // <-- TAMBAHKAN IMPORT

// class LoginScreen extends StatefulWidget {
//   const LoginScreen({super.key});

//   @override
//   State<LoginScreen> createState() => _LoginScreenState();
// }

// class _LoginScreenState extends State<LoginScreen> {
//   final TextEditingController _usernameController = TextEditingController();
//   final TextEditingController _passwordController = TextEditingController();
//   bool _obscurePassword = true;
//   bool _isLoading = false;
//   String _errorMessage = '';

//   Future<void> _login() async {
//     final username = _usernameController.text.trim();
//     final password = _passwordController.text.trim();

//     if (username.isEmpty || password.isEmpty) {
//       setState(() {
//         _errorMessage = 'Username dan password harus diisi!';
//       });
//       return;
//     }

//     setState(() {
//       _isLoading = true;
//       _errorMessage = '';
//     });

//     final authProvider = Provider.of<AuthProvider>(context, listen: false);
//     final success = await authProvider.login(username, password);

//     setState(() {
//       _isLoading = false;
//     });

//     if (success) {
//       // ============ NAVIGASI KE DASHBOARD ============
//       Navigator.pushReplacement(
//         context,
//         MaterialPageRoute(
//           builder: (context) => const DashboardScreen(),
//         ),
//       );
//     } else {
//       setState(() {
//         _errorMessage = 'Username atau password salah!';
//       });
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Center(
//         child: Container(
//           padding: const EdgeInsets.all(32.0),
//           constraints: const BoxConstraints(maxWidth: 400),
//           child: Card(
//             elevation: 8,
//             child: Padding(
//               padding: const EdgeInsets.all(32.0),
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   const Icon(
//                     Icons.school,
//                     size: 64,
//                     color: Colors.blue,
//                   ),
//                   const SizedBox(height: 16),
//                   const Text(
//                     'automaBELL',
//                     style: TextStyle(
//                       fontSize: 28,
//                       fontWeight: FontWeight.bold,
//                     ),
//                   ),
//                   const Text(
//                     'Sistem Bel Sekolah Otomatis',
//                     style: TextStyle(
//                       fontSize: 14,
//                       color: Colors.grey,
//                     ),
//                   ),
//                   const SizedBox(height: 32),

//                   TextField(
//                     controller: _usernameController,
//                     decoration: const InputDecoration(
//                       labelText: 'Username',
//                       prefixIcon: Icon(Icons.person),
//                       border: OutlineInputBorder(),
//                     ),
//                     onSubmitted: (_) => _login(),
//                   ),
//                   const SizedBox(height: 16),

//                   TextField(
//                     controller: _passwordController,
//                     obscureText: _obscurePassword,
//                     decoration: InputDecoration(
//                       labelText: 'Password',
//                       prefixIcon: const Icon(Icons.lock),
//                       border: const OutlineInputBorder(),
//                       suffixIcon: IconButton(
//                         icon: Icon(
//                           _obscurePassword
//                               ? Icons.visibility
//                               : Icons.visibility_off,
//                         ),
//                         onPressed: () {
//                           setState(() {
//                             _obscurePassword = !_obscurePassword;
//                           });
//                         },
//                       ),
//                     ),
//                     onSubmitted: (_) => _login(),
//                   ),

//                   if (_errorMessage.isNotEmpty) ...[
//                     const SizedBox(height: 12),
//                     Text(
//                       _errorMessage,
//                       style: const TextStyle(color: Colors.red),
//                     ),
//                   ],

//                   const SizedBox(height: 24),

//                   SizedBox(
//                     width: double.infinity,
//                     height: 50,
//                     child: ElevatedButton(
//                       onPressed: _isLoading ? null : _login,
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: Colors.blue,
//                         foregroundColor: Colors.white,
//                       ),
//                       child: _isLoading
//                           ? const CircularProgressIndicator(
//                               color: Colors.white,
//                             )
//                           : const Text(
//                               'Login',
//                               style: TextStyle(fontSize: 16),
//                             ),
//                     ),
//                   ),

//                   const SizedBox(height: 16),
//                   const Text(
//                     'Default: admin / admin123',
//                     style: TextStyle(
//                       fontSize: 12,
//                       color: Colors.grey,
//                       fontStyle: FontStyle.italic,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }