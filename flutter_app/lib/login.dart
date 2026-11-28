import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

import 'config.dart';
import 'dashboard.dart';
import 'register.dart';
import 'user.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  _LoginState createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<User> save(String email, String password) async {
    var res = await http.post(Uri.parse("$baseUrl/login"),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email, 'password': password}));
    if (res.statusCode == 200) {
      return User.fromMap(jsonDecode(utf8.decode(res.bodyBytes)));
    } else {
      throw Exception(res.statusCode == 401
          ? 'Could not log in with these credentials!'
          : 'Server error (${res.statusCode})');
    }
  }

  Future<void> handleSignIn() async {
    if (_formKey.currentState == null) return;
    if (_formKey.currentState!.validate()) {
      try {
        User u =
            await save(_emailController.text.trim(), _passwordController.text);
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => Dashboard(user: u)),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.toString().startsWith('Exception: ')
                  ? e.toString().substring('Exception: '.length)
                  : 'Server unreachable',
              style: const TextStyle(fontSize: 16.0),
            ),
            duration: const Duration(seconds: 5),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  InputDecoration _decoration() => const InputDecoration(
        errorStyle: TextStyle(fontSize: 16, color: Colors.black),
        border: OutlineInputBorder(),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              children: <Widget>[
                Container(
                  constraints: const BoxConstraints(minHeight: 520),
                  width: 340.0,
                  decoration: BoxDecoration(
                    color: const Color.fromRGBO(190, 230, 195, 1),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                          color: Colors.black54,
                          offset: Offset(0, 6),
                          blurRadius: 6)
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: Column(
                      children: [
                        Text("Login",
                            style: GoogleFonts.oswald(
                              fontWeight: FontWeight.w700,
                              fontSize: 50,
                              color: Colors.black45,
                            )),
                        Align(
                          alignment: Alignment.topLeft,
                          child: Text("Email",
                              style: GoogleFonts.roboto(
                                  fontSize: 30, color: Colors.purple)),
                        ),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          validator: (String? value) {
                            if (value == null || value.isEmpty) {
                              return 'Email is empty';
                            }
                            return null;
                          },
                          style: TextStyle(
                              fontSize: 22, color: Colors.blueGrey.shade700),
                          decoration: _decoration(),
                        ),
                        Container(
                          height: 4,
                          color: const Color.fromRGBO(255, 255, 255, 0.4),
                        ),
                        const SizedBox(height: 30),
                        Align(
                          alignment: Alignment.topLeft,
                          child: Text("Password",
                              style: GoogleFonts.roboto(
                                  fontSize: 30, color: Colors.purple)),
                        ),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: true,
                          validator: (String? value) {
                            if (value == null || value.isEmpty) {
                              return 'Password is empty';
                            }
                            return null;
                          },
                          style: TextStyle(
                              fontSize: 22, color: Colors.blueGrey.shade700),
                          decoration: _decoration(),
                        ),
                        Container(
                          height: 4,
                          color: const Color.fromRGBO(255, 255, 255, 0.4),
                        ),
                        const SizedBox(height: 40),
                        Center(
                          child: InkWell(
                            onTap: () {
                              Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (context) => const Register()));
                            },
                            child: const Text(
                              "Dont have Account ?",
                              style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 90,
                  width: 90,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      textStyle: const TextStyle(fontSize: 20),
                      backgroundColor: const Color.fromRGBO(233, 65, 82, 1),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(50)),
                    ),
                    onPressed: handleSignIn,
                    child: const Icon(Icons.arrow_forward,
                        color: Colors.white, size: 30),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
