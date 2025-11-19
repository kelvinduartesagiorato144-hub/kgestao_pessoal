// tela_usuario.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TelaUsuario extends StatefulWidget {
  final VoidCallback onUserSet;

  const TelaUsuario({super.key, required this.onUserSet});

  @override
  _TelaUsuarioState createState() => _TelaUsuarioState();
}

class _TelaUsuarioState extends State<TelaUsuario> {
  final TextEditingController _nomeController = TextEditingController();

  Future<void> _salvarNome() async {
    if (_nomeController.text.trim().isEmpty) return;

    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('nome_usuario', _nomeController.text.trim());
    await prefs.setBool('primeira_vez', false);

    widget.onUserSet();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0000FF), // fundo azul principal
      appBar: AppBar(
        title: const Text(
          'Bem-vindo!',
          style: TextStyle(color: Color(0xFFDCDCDC)),
        ),
        backgroundColor: const Color(0xFF4169E1),
        centerTitle: true,
        elevation: 2,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.person, color: Color(0xFFDCDCDC), size: 80),
            const SizedBox(height: 20),
            const Text(
              'Digite seu nome:',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w500,
                color: Color(0xFFDCDCDC),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nomeController,
              style: const TextStyle(color: Colors.black),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                hintText: 'Nome',
                hintStyle: const TextStyle(color: Colors.grey),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF4169E1), width: 2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4169E1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 3,
                ),
                onPressed: _salvarNome,
                child: const Text(
                  'Iniciar',
                  style: TextStyle(
                    color: Color(0xFFDCDCDC),
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
