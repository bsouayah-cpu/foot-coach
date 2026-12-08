import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Visualisation pédagogique animée, entièrement locale.
class ExerciseAnimation extends StatefulWidget {
  const ExerciseAnimation({super.key, required this.theme});
  final String theme;
  @override
  State<ExerciseAnimation> createState() => _ExerciseAnimationState();
}
class _ExerciseAnimationState extends State<ExerciseAnimation> with SingleTickerProviderStateMixin {
  late final AnimationController controller;
  @override
  void initState() {
    super.initState();
    controller = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat();
  }
  @override
  void dispose() { controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Visualisation de la situation', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF146B45))),
    const SizedBox(height: 8),
    ClipRRect(borderRadius: BorderRadius.circular(14), child: AspectRatio(
      aspectRatio: 1.65,
      child: AnimatedBuilder(animation: controller, builder: (context, _) =>
        CustomPaint(painter: _ExercisePainter(progress: controller.value, theme: widget.theme))),
    )),
    const SizedBox(height: 5),
    const Text('Schéma indicatif : adaptez les distances et les déplacements à votre groupe.', style: TextStyle(fontSize: 11, color: Colors.black54)),
  ]);
}
class _ExercisePainter extends CustomPainter {
  const _ExercisePainter({required this.progress, required this.theme});
  final double progress;
  final String theme;
  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(bounds, Paint()..color = const Color(0xFF287A4C));
    final line = Paint()..color = Colors.white.withOpacity(.8)..style = PaintingStyle.stroke..strokeWidth = 1.5;
    canvas.drawRect(bounds.deflate(9), line);
    canvas.drawLine(Offset(size.width/2, 9), Offset(size.width/2, size.height-9), line);
    canvas.drawCircle(Offset(size.width/2, size.height/2), size.height*.16, line);
    final pressing = theme.toLowerCase().contains('pressing') || theme.toLowerCase().contains('pression');
    final blue = [const Offset(.16,.5), const Offset(.34,.25), const Offset(.34,.75), const Offset(.52,.5)];
    final red = [const Offset(.68,.28), const Offset(.72,.72), const Offset(.86,.5)];
    final start = pressing ? const Offset(.72,.5) : const Offset(.16,.5);
    final end = theme.toLowerCase().contains('finition') ? const Offset(.91,.5) : const Offset(.52,.5);
    final ball = Offset.lerp(start, end, Curves.easeInOut.transform(progress))!;
    void drawPlayer(Offset n, Color color, String number) {
      final p = Offset(n.dx*size.width,n.dy*size.height);
      canvas.drawCircle(p,10,Paint()..color=color);
      canvas.drawCircle(p,10,Paint()..color=Colors.white..style=PaintingStyle.stroke..strokeWidth=1);
      final tp=TextPainter(text:TextSpan(text:number,style:const TextStyle(color:Colors.white,fontSize:9,fontWeight:FontWeight.bold)),textDirection:TextDirection.ltr)..layout();
      tp.paint(canvas,p-Offset(tp.width/2,tp.height/2));
    }
    for(var i=0;i<blue.length;i++){
      final n=blue[i];
      drawPlayer(i==3 && !pressing ? Offset(n.dx,n.dy+.07*math.sin(progress*math.pi*2)) : n, const Color(0xFF2479D2), (i+1).toString());
    }
    for(var i=0;i<red.length;i++){
      final n=red[i];
      drawPlayer(pressing && i==2 ? Offset(n.dx-.07*progress,n.dy) : n, const Color(0xFFD83E43), (i+1).toString());
    }
    final bp=Offset(ball.dx*size.width,ball.dy*size.height);
    canvas.drawCircle(bp,6,Paint()..color=Colors.white);
    canvas.drawCircle(bp,6,Paint()..color=Colors.black..style=PaintingStyle.stroke..strokeWidth=1);
  }
  @override
  bool shouldRepaint(covariant _ExercisePainter old)=>old.progress!=progress || old.theme!=theme;
}
