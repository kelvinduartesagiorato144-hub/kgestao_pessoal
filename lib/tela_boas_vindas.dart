// tela_boas_vindas.dart
import 'package:flutter/material.dart';

class TelaBoasVindas extends StatelessWidget {
  final String nomeUsuario;
  final VoidCallback onProximo;

  const TelaBoasVindas({
    super.key,
    required this.nomeUsuario,
    required this.onProximo,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Befluum-vindo, $nomeUsuario!'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '🌟 Controle hoje, conquiste amanhã!',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 40),
            ElevatedButton(
              onPressed: onProximo,
              child: Text('Próximo'),
            ),
          ],
        ),
      ),
    );
  }
}
