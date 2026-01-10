import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:frontend_stage/core/configuration.dart';
import 'package:frontend_stage/features/home/home_page.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences_android/shared_preferences_android.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // Controllers
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // Form key
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  // Loading state
  bool _isLoading = false;

  // HTTP client that allows self-signed certificates
  late final http.Client _httpClient;

  @override
  void initState() {
    super.initState();
    _httpClient = _createHttpClient();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _httpClient.close();
    super.dispose();
  }

  // Create HTTP client that accepts self-signed certificates (for development only)
  http.Client _createHttpClient() {
    final ioClient = HttpClient()
      ..badCertificateCallback = (X509Certificate cert, String host, int port) {
        // WARNING: This accepts ALL certificates - only use in development!
        print('Accepting certificate for $host:$port');
        return true;
      };
    return IOClient(ioClient);
  }

  Future<void> loginAPI(String email, String password) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final baseUrl = Configuration.getBaseUrl();
      final uri = Uri.parse('$baseUrl/cm/authentication/v99/login/');

      print('Attempting login to: $uri');

      final response = await _httpClient
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'login': email, 'password': password}),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              throw Exception(
                'Connection timeout - check if server is running',
              );
            },
          );

      print('Response status: ${response.statusCode}');

      // Handle redirects manually if server responds with 307
      if (response.statusCode == 307 || response.statusCode == 308) {
        final location = response.headers['location'];
        if (location != null) {
          // Convert location to absolute URI if it's relative
          Uri redirectUri;
          if (location.startsWith('http')) {
            redirectUri = Uri.parse(location);
          } else {
            redirectUri = uri.resolve(location);
          }

          print('Following redirect to: $redirectUri');

          final redirectResponse = await _httpClient
              .post(
                redirectUri,
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({'login': email, 'password': password}),
              )
              .timeout(
                const Duration(seconds: 10),
                onTimeout: () {
                  throw Exception('Connection timeout during redirect');
                },
              );

          print('Redirect response status: ${redirectResponse.statusCode}');

          if (redirectResponse.statusCode == 200) {
            final decoded = jsonDecode(redirectResponse.body);
            print('Login success after redirect: ${decoded['success']}');

            // Check if token exists before printing
            if (decoded['data'] != null && decoded['data']['token'] != null) {
              print('JWT Token: ${decoded['data']['token']}');
              //save token into SharedPreferences so i can use it in all placesz
              final SharedPreferences prefs =
                  await SharedPreferences.getInstance();
              await prefs.setString(
                'Token',
                decoded['data']['token'].toString().trim(),
              );
              final String? action = prefs.getString('Token');
              print(action);
              //move to home Screen
            }
            // Navigate to home screen

            if (mounted && context.mounted) {
              await Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const HomePage()),
              );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Login successful!'),
                  backgroundColor: Colors.green,
                ),
              );
            }
          } else {
            print('Redirect login failed: ${redirectResponse.statusCode}');
            print('Response body: ${redirectResponse.body}');

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Login failed: ${redirectResponse.statusCode}'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        } else {
          print('Redirect location not found in headers');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Server redirect error'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } else if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        print('Login success: ${decoded['success']}');

        // Check if token exists before printing
        if (decoded['data'] != null && decoded['data']['token'] != null) {
          print('JWT Token: ${decoded['data']['token']}');
          //save token into SharedPreferences so i can use it in all placesz
          final SharedPreferences prefs = await SharedPreferences.getInstance();
          await prefs.setString(
            'Token',
            decoded['data']['token'].toString().trim(),
          );
          final String? action = prefs.getString('Token');
          print(action);
          //move to home Screen
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Login successful!'),
              backgroundColor: Colors.green,
            ),
          );
          await Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const HomePage()),
          );

          // TODO: Navigate to next screen or save token
          // Example: Navigator.pushReplacementNamed(context, '/dashboard');
        }
      } else {
        print('Login failed: ${response.statusCode}');
        print('Response body: ${response.body}');

        // Try to parse error message from response
        String errorMessage = 'Login failed: ${response.statusCode}';
        try {
          final decoded = jsonDecode(response.body);
          if (decoded['message'] != null) {
            errorMessage = decoded['message'];
          }
        } catch (_) {
          // Ignore JSON parsing errors
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    } on SocketException catch (e) {
      print('Network error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Network error: Cannot reach server. Check your connection.',
            ),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 4),
          ),
        );
      }
    } on HttpException catch (e) {
      print('HTTP error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('HTTP error: ${e.message}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } on FormatException catch (e) {
      print('Invalid response format: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid server response format'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      print('Error during login: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _login() {
    if (_formKey.currentState!.validate()) {
      final email = _emailController.text.trim();
      final password = _passwordController.text;
      loginAPI(email, password);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Center(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 60),
                  SvgPicture.asset('assets/logo.svg', width: 120, height: 120),
                  const SizedBox(height: 32),
                  const Text(
                    "Welcome back",
                    style: TextStyle(
                      fontSize: 26,
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "Sign in to continue to your dashboard",
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 32),

                  // Email
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.email),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Email is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Password
                  TextFormField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.lock),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Password is required';
                      }
                      if (value.length < 6) {
                        return 'Password must be at least 6 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),

                  // Login button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF001F3F), // Navy blue
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _isLoading ? null : _login,
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text('Login', style: TextStyle(fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 24),

                  const Text(
                    "© 2026 CST Qatar. All rights reserved.",
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
