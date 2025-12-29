import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static String baseUrl = "http://10.0.2.2:8080";
  static Future<String> login(String username, String password) async {
    final json = await http.post(
      Uri.parse("$baseUrl/api/auth/login"),
      body: {"username": username, "password": password},
    );
    print(json);
    final data = await jsonDecode(json.body);
    final String token = data["result"]["token"].toString();
    return token;
  }

  static Future<String> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("SessionToken");

    final json = await http.delete(
      headers: {"Authorization": "Bearer $token"},
      Uri.parse("$baseUrl/api/auth/signout"),
    );
    await prefs.remove("username");
    await prefs.remove("SessionToken");
    final data = jsonDecode(json.body);
    return data.toString();
  }

  static Future<List> getCourses() async {
    final json = await http.get(
      Uri.parse("$baseUrl/api/course?start=2025-01-01&end=2025-12-31"),
    );
    final data = await jsonDecode(json.body);
    return data["result"];
  }

  static Future getCourse(int courseId) async {
    final json = await http.get(Uri.parse("$baseUrl/api/course/$courseId"));
    final data = await jsonDecode(json.body);
    return data["result"];
  }

  static Future<String> bookCourse(int courseId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("SessionToken");
    final json = await http.post(
      Uri.parse("$baseUrl/api/course/$courseId/book"),
      headers: {"Authorization": "Bearer $token"},
    );
    final data = jsonDecode(json.body);
    return data.toString();
  }

  static Future<String> joinWaitingList(int courseId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("SessionToken");
    final json = await http.post(
      Uri.parse("$baseUrl/api/course/$courseId/waiting-list"),
      headers: {"Authorization": "Bearer $token"},
    );
    final data = jsonDecode(json.body);
    return data.toString();
  }

  static Future<String> removeBooking(int courseId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("SessionToken");
    final json = await http.delete(
      Uri.parse("$baseUrl/api/course/$courseId/book"),
      headers: {"Authorization": "Bearer $token"},
    );
    final data = jsonDecode(json.body);
    return data.toString();
  }
}
