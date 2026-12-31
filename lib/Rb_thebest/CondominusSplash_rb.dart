import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/auth/auth_gate.dart';

class CondominusSplash extends StatefulWidget {
  const CondominusSplash({super.key});

  @override
  State<CondominusSplash> createState() => _CondominusSplashState();
}

class _CondominusSplashState extends State<CondominusSplash>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _arcoProgress;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200), // duração do arco
    );

    // Progresso do arco: 0 (pontinha) → 1 (completo)
    _arcoProgress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    // Inicia a animação do arco
    _controller.forward().then((_) {
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const AuthGate()),
          );
        }
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
       backgroundColor: const Color.fromARGB(255, 255, 255, 255),
      body: Center(
        child: SizedBox(
          width: 250,
          height: 250,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Casa central: mostrada instantaneamente
              Image.asset(
                'assets/images/predios4_raiz.png', // imagem nova (Logo antiga remasterizada)
                fit: BoxFit.contain,
                width: 230,
                height: 230,
              ),

              // Arco animado
              AnimatedBuilder(
                animation: _arcoProgress,
                builder: (context, child) {
                  return Transform.translate(
                    offset: const Offset(0, 22), // <<< ajuste aqui (positivo = desce)
                    child: ClipPath(
                      clipper: ArcoClipper(
                        _arcoProgress.value,
                        startFromLeft: false,
                      ),
                      child: Image.asset(
                        'assets/images/arco3_raiz.png', 
                        fit: BoxFit.contain,
                        width: 200,
                        height: 200,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ArcoClipper extends CustomClipper<Path> {
  final double progress;
  final bool startFromLeft; // define de qual lado começa

  ArcoClipper(this.progress, {this.startFromLeft = true});

  @override
  Path getClip(Size size) {
    final path = Path();

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // ângulo inicial: topo é -pi/2, para começar do outro lado usamos +pi/2
    final startAngle = startFromLeft ? -3.1415926 / 2 : 3.1415926 / 2;
    final sweepAngle = 2 * 3.1415926 * progress;

    path.addArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
    );

    return path;
  }

  @override
  bool shouldReclip(covariant ArcoClipper oldClipper) =>
      oldClipper.progress != progress || oldClipper.startFromLeft != startFromLeft;
}
