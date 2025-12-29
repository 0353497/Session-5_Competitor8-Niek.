import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vier_tore_gym/pages/home_page.dart';
import 'package:vier_tore_gym/services/api_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: Image.asset("assets/Icon.png", width: 40),
        title: Text("Vier de tor gym"),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Text("Welcome!"),
              if (errorMessage != null)
                Text(errorMessage!, style: TextStyle(color: Colors.red)),
              TextField(
                controller: usernameController,
                decoration: InputDecoration(
                  hintText: "username",
                  labelText: "Username",
                ),
              ),

              TextField(
                controller: passwordController,
                decoration: InputDecoration(
                  hintText: "password",
                  labelText: "Password",
                ),
              ),

              ElevatedButton(
                onPressed: () async {
                  try {
                    setState(() {
                      errorMessage = null;
                    });
                    final username = usernameController.value.text.trim();
                    final password = passwordController.value.text.trim();
                    final SharedPreferences prefs =
                        await SharedPreferences.getInstance();
                    final token = await ApiService.login(username, password);
                    await prefs.setString("SessionToken", token);
                    await prefs.setString("username", username);

                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => HomePage()),
                    );
                  } catch (e) {
                    setState(() {
                      errorMessage =
                          "Login failed. Please check your credentials.";
                    });
                  }
                },
                child: Text("Sign in"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
